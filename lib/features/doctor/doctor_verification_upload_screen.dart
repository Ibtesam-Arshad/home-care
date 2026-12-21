import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:image_picker/image_picker.dart';

import '../../app/app_state.dart';
import '../../app/routes.dart';
import '../../app/theme/app_colors.dart';
import '../../shared/models/home_care_models.dart';

enum _PickSource { camera, gallery, file }

class DoctorVerificationUploadScreen extends StatefulWidget {
  const DoctorVerificationUploadScreen({super.key});

  @override
  State<DoctorVerificationUploadScreen> createState() =>
      _DoctorVerificationUploadScreenState();
}

class _DoctorVerificationUploadScreenState
    extends State<DoctorVerificationUploadScreen> {
  static const int _maxFileBytes = 5 * 1024 * 1024; // 5 MB
  static const Set<String> _allowedExtensions = {
    '.pdf',
    '.jpg',
    '.jpeg',
    '.png',
  };

  final ImagePicker _imagePicker = ImagePicker();
  final Map<String, Uint8List> _previewBytes = {};

  // 0 = Document Upload, 1 = One-Time PKR 5,000 Registration Fee
  int _step = 0;

  String? _pmdcDocName;
  String? _cnicFrontName;
  String? _cnicBackName;
  String? _degreeDocName;

  String? _uploadingType;
  bool _isSubmittingFee = false;
  String? _errorText;

  int _selectedPaymentMethod = 0;
  static const List<(String, IconData)> _paymentMethods = [
    ('Debit / Credit Card', Icons.credit_card_rounded),
    ('JazzCash', Icons.account_balance_wallet_outlined),
    ('Easypaisa', Icons.phone_android_rounded),
    ('Bank Transfer', Icons.account_balance_outlined),
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _syncExistingUploadStatus();
    });
  }

  Future<void> _syncExistingUploadStatus() async {
    final state = HomeCareScope.read(context);
    if (!state.isAuthenticatedLive) return;

    try {
      final status = await state.refreshVerificationStatusLive();
      if (!mounted || status == null) return;

      setState(() {
        if (!status.missingRequiredDocs.contains('pmdc_license')) {
          _pmdcDocName ??= 'PMDC License (uploaded on server)';
        }
        if (!status.missingRequiredDocs.contains('cnic_front')) {
          _cnicFrontName ??= 'CNIC Front (uploaded on server)';
        }
        if (!status.missingRequiredDocs.contains('cnic_back')) {
          _cnicBackName ??= 'CNIC Back (uploaded on server)';
        }
      });
    } catch (_) {
      // Keep local form state if status check fails silently
    }
  }

  bool get _requiredDocsReady =>
      _pmdcDocName != null && _cnicFrontName != null && _cnicBackName != null;

  String _extensionOf(String fileName) {
    final dot = fileName.lastIndexOf('.');
    if (dot == -1 || dot == fileName.length - 1) return '';
    return fileName.substring(dot).toLowerCase();
  }

  String _formatSize(int bytes) {
    if (bytes >= 1024 * 1024) {
      return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
    }
    return '${(bytes / 1024).round()} KB';
  }

  Future<void> _chooseAndUploadDoc(String docType, String title) async {
    if (_uploadingType != null || _isSubmittingFee) return;

    final source = await showModalBottomSheet<_PickSource>(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        final textTheme = Theme.of(context).textTheme;
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('Upload $title', style: textTheme.headlineSmall),
                const SizedBox(height: 4),
                Text(
                  'Choose a clear photo or PDF document (max 5 MB).',
                  style: textTheme.bodySmall,
                ),
                const SizedBox(height: 14),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const CircleAvatar(
                    backgroundColor: AppColors.softTint,
                    child: Icon(
                      Icons.camera_alt_outlined,
                      color: AppColors.primary,
                    ),
                  ),
                  title: const Text('Take photo with camera'),
                  subtitle: const Text('Best for CNIC or printed certificate'),
                  onTap: () => Navigator.of(context).pop(_PickSource.camera),
                ),
                const Divider(),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const CircleAvatar(
                    backgroundColor: AppColors.softTint,
                    child: Icon(
                      Icons.photo_library_outlined,
                      color: AppColors.primary,
                    ),
                  ),
                  title: const Text('Choose image from gallery'),
                  subtitle: const Text('JPG or PNG from your phone'),
                  onTap: () => Navigator.of(context).pop(_PickSource.gallery),
                ),
                const Divider(),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const CircleAvatar(
                    backgroundColor: AppColors.softTint,
                    child: Icon(
                      Icons.picture_as_pdf_outlined,
                      color: AppColors.primary,
                    ),
                  ),
                  title: const Text('Browse PDF or image file'),
                  subtitle: const Text('Pick from Downloads or Drive'),
                  onTap: () => Navigator.of(context).pop(_PickSource.file),
                ),
              ],
            ),
          ),
        );
      },
    );

    if (source == null || !mounted) return;
    await _pickAndUpload(docType, source);
  }

  Future<void> _pickAndUpload(String docType, _PickSource source) async {
    String? fileName;
    Uint8List? bytes;

    try {
      if (source == _PickSource.camera || source == _PickSource.gallery) {
        final XFile? image = await _imagePicker.pickImage(
          source: source == _PickSource.camera
              ? ImageSource.camera
              : ImageSource.gallery,
          imageQuality: 85,
          maxWidth: 2000,
        );
        if (image == null) return;

        bytes = await image.readAsBytes();
        fileName = image.name.trim().isNotEmpty
            ? image.name.trim()
            : '${docType}_${DateTime.now().millisecondsSinceEpoch}.jpg';

        if (!_allowedExtensions.contains(_extensionOf(fileName))) {
          fileName = '$fileName.jpg';
        }
      } else {
        final PlatformFile? picked = await FilePicker.pickFile(
          type: FileType.custom,
          allowedExtensions: const ['pdf', 'jpg', 'jpeg', 'png'],
        );
        if (picked == null) return;

        bytes = await picked.readAsBytes();
        fileName = picked.name;
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorText = 'Could not read the selected file. Please try again.';
      });
      return;
    }

    if (!mounted) return;

    final ext = _extensionOf(fileName);
    if (!_allowedExtensions.contains(ext)) {
      setState(() {
        _errorText = 'Only PDF, JPG, JPEG, or PNG files are allowed.';
      });
      return;
    }

    if (bytes.isEmpty) {
      setState(() => _errorText = 'The selected file is empty.');
      return;
    }

    if (bytes.length > _maxFileBytes) {
      setState(() {
        _errorText =
        'File is ${_formatSize(bytes!.length)}. Please choose a file under 5 MB.';
      });
      return;
    }

    setState(() {
      _uploadingType = docType;
      _errorText = null;
    });

    try {
      await HomeCareScope.read(context).uploadVerificationDocumentLive(
        docType: docType,
        fileName: fileName,
        bytes: bytes,
      );
      if (!mounted) return;

      final displayLabel = '$fileName (${_formatSize(bytes.length)}) · Uploaded';
      setState(() {
        if (ext != '.pdf') {
          _previewBytes[docType] = bytes!;
        } else {
          _previewBytes.remove(docType);
        }

        switch (docType) {
          case 'pmdc_license':
            _pmdcDocName = displayLabel;
            break;
          case 'cnic_front':
            _cnicFrontName = displayLabel;
            break;
          case 'cnic_back':
            _cnicBackName = displayLabel;
            break;
          case 'degree_certificate':
            _degreeDocName = displayLabel;
            break;
        }
      });
    } on ApiException catch (e) {
      if (mounted) setState(() => _errorText = e.message);
    } finally {
      if (mounted) setState(() => _uploadingType = null);
    }
  }

  void _openImagePreview(String title, Uint8List bytes) {
    showDialog<void>(
      context: context,
      builder: (context) {
        return Dialog(
          backgroundColor: AppColors.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        title,
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(fontWeight: FontWeight.w700),
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxHeight: 420),
                    child: InteractiveViewer(
                      child: Image.memory(bytes, fit: BoxFit.contain),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _removeDocLocal(String docType) {
    setState(() {
      _previewBytes.remove(docType);
      switch (docType) {
        case 'pmdc_license':
          _pmdcDocName = null;
          break;
        case 'cnic_front':
          _cnicFrontName = null;
          break;
        case 'cnic_back':
          _cnicBackName = null;
          break;
        case 'degree_certificate':
          _degreeDocName = null;
          break;
      }
    });
  }

  void _continueToFee() {
    if (!_requiredDocsReady) {
      setState(() {
        _errorText =
        'Please upload your PMDC license and both sides of your CNIC to continue.';
      });
      return;
    }

    final doctor = HomeCareScope.read(context).currentDoctor;
    if (doctor != null &&
        doctor.registrationFeePaid &&
        !doctor.registrationFeeRefunded &&
        doctor.verificationStatus != VerificationStatus.rejected) {
      Navigator.of(context).pushNamedAndRemoveUntil(
        AppRoutes.doctorVerificationGate,
            (_) => false,
      );
      return;
    }

    setState(() {
      _errorText = null;
      _step = 1;
    });
  }

  Future<void> _completeFeeAndSubmit() async {
    if (_isSubmittingFee) return;

    setState(() {
      _isSubmittingFee = true;
      _errorText = null;
    });

    try {
      final method = _paymentMethods[_selectedPaymentMethod].$1;
      await HomeCareScope.read(context).payRegistrationFeeLive(method);
      if (!mounted) return;

      Navigator.of(context).pushNamedAndRemoveUntil(
        AppRoutes.doctorVerificationGate,
            (_) => false,
      );
    } on ApiException catch (e) {
      if (mounted) setState(() => _errorText = e.message);
    } finally {
      if (mounted) setState(() => _isSubmittingFee = false);
    }
  }

  void _signOut() {
    final state = HomeCareScope.read(context);
    Navigator.of(context).pushNamedAndRemoveUntil(
      AppRoutes.welcome,
          (_) => false,
    );
    state.signOutDoctor();
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final doctor = HomeCareScope.of(context).currentDoctor;
    final canPop = Navigator.of(context).canPop();

    return Scaffold(
      backgroundColor: AppColors.canvas,
      appBar: AppBar(
        titleSpacing: canPop || _step == 1 ? 0 : 20,
        leading: (_step == 1 || canPop)
            ? IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: _isSubmittingFee
              ? null
              : () {
            if (_step == 1) {
              setState(() {
                _step = 0;
                _errorText = null;
              });
            } else {
              Navigator.of(context).pop();
            }
          },
        )
            : null,
        title: Text(
          _step == 0 ? 'PMDC Verification' : 'Registration Fee',
          style: textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
        ),
        actions: [
          TextButton(
            onPressed: _isSubmittingFee ? null : _signOut,
            child: const Text(
              'Log out',
              style: TextStyle(
                color: AppColors.mutedText,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: _StepProgressBar(
                      label: '1. Upload Documents',
                      active: _step == 0,
                      completed: _step > 0,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _StepProgressBar(
                      label: '2. PKR 5,000 Fee',
                      active: _step == 1,
                      completed: false,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              if (_step == 0)
                _buildUploadStep(textTheme, doctor)
              else
                _buildFeeStep(textTheme, doctor),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildUploadStep(TextTheme textTheme, DoctorProfile? doctor) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Verify your credentials', style: textTheme.headlineMedium),
        const SizedBox(height: 6),
        Text(
          doctor != null
              ? 'PMDC #${doctor.pmdcNumber} · Take a photo or pick a PDF/image (max 5 MB each). Your profile stays hidden until approved.'
              : 'Take a photo or pick a PDF/image (max 5 MB each). Your profile stays hidden until approved.',
          style: textTheme.bodyMedium?.copyWith(color: AppColors.mutedText),
        ),
        const SizedBox(height: 18),

        _DocUploadCard(
          title: 'PMDC License Certificate',
          subtitle: 'Required · Camera, Gallery, or PDF (max 5 MB)',
          fileName: _pmdcDocName,
          previewBytes: _previewBytes['pmdc_license'],
          requiredDoc: true,
          isUploading: _uploadingType == 'pmdc_license',
          onUpload: () =>
              _chooseAndUploadDoc('pmdc_license', 'PMDC License Certificate'),
          onRemove: () => _removeDocLocal('pmdc_license'),
          onPreview: _previewBytes['pmdc_license'] == null
              ? null
              : () => _openImagePreview(
            'PMDC License Certificate',
            _previewBytes['pmdc_license']!,
          ),
        ),
        const SizedBox(height: 12),

        _DocUploadCard(
          title: 'CNIC (Front Side)',
          subtitle: 'Required · Must match your registered name',
          fileName: _cnicFrontName,
          previewBytes: _previewBytes['cnic_front'],
          requiredDoc: true,
          isUploading: _uploadingType == 'cnic_front',
          onUpload: () => _chooseAndUploadDoc('cnic_front', 'CNIC (Front Side)'),
          onRemove: () => _removeDocLocal('cnic_front'),
          onPreview: _previewBytes['cnic_front'] == null
              ? null
              : () => _openImagePreview(
            'CNIC (Front Side)',
            _previewBytes['cnic_front']!,
          ),
        ),
        const SizedBox(height: 12),

        _DocUploadCard(
          title: 'CNIC (Back Side)',
          subtitle: 'Required · Clear, readable edges',
          fileName: _cnicBackName,
          previewBytes: _previewBytes['cnic_back'],
          requiredDoc: true,
          isUploading: _uploadingType == 'cnic_back',
          onUpload: () => _chooseAndUploadDoc('cnic_back', 'CNIC (Back Side)'),
          onRemove: () => _removeDocLocal('cnic_back'),
          onPreview: _previewBytes['cnic_back'] == null
              ? null
              : () => _openImagePreview(
            'CNIC (Back Side)',
            _previewBytes['cnic_back']!,
          ),
        ),
        const SizedBox(height: 12),

        _DocUploadCard(
          title: 'Degree / FCPS Certificate',
          subtitle: 'Optional · Helps speed up verification',
          fileName: _degreeDocName,
          previewBytes: _previewBytes['degree_certificate'],
          requiredDoc: false,
          isUploading: _uploadingType == 'degree_certificate',
          onUpload: () => _chooseAndUploadDoc(
            'degree_certificate',
            'Degree / FCPS Certificate',
          ),
          onRemove: () => _removeDocLocal('degree_certificate'),
          onPreview: _previewBytes['degree_certificate'] == null
              ? null
              : () => _openImagePreview(
            'Degree / FCPS Certificate',
            _previewBytes['degree_certificate']!,
          ),
        ),

        if (_errorText != null) ...[
          const SizedBox(height: 12),
          Text(
            _errorText!,
            style: const TextStyle(
              color: AppColors.formError,
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],

        const SizedBox(height: 22),
        ElevatedButton(
          onPressed: _uploadingType != null ? null : _continueToFee,
          child: const Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text('Continue to Registration Fee'),
              SizedBox(width: 8),
              Icon(Icons.arrow_forward_rounded, size: 18),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildFeeStep(TextTheme textTheme, DoctorProfile? doctor) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('One-time registration fee', style: textTheme.headlineMedium),
        const SizedBox(height: 6),
        Text(
          'Complete this one-time payment to submit your PMDC documents for verification review.',
          style: textTheme.bodyMedium?.copyWith(color: AppColors.mutedText),
        ),
        const SizedBox(height: 18),

        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            doctor?.name ?? 'Doctor Account',
                            style: textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'PMDC: ${doctor?.pmdcNumber ?? '-'} · ${doctor?.specialty ?? '-'}',
                            style: textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    Text(
                      'PKR 5,000',
                      style: textTheme.headlineSmall?.copyWith(
                        color: AppColors.primary,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                const Divider(),
                const SizedBox(height: 10),
                const Row(
                  children: [
                    Icon(
                      Icons.verified_user_outlined,
                      size: 16,
                      color: AppColors.primary,
                    ),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Refundable if your PMDC verification is rejected.',
                        style: TextStyle(
                          color: AppColors.primary,
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 18),

        Text('Select payment method', style: textTheme.titleSmall),
        const SizedBox(height: 10),
        ...List.generate(_paymentMethods.length, (index) {
          final (label, icon) = _paymentMethods[index];
          final selected = index == _selectedPaymentMethod;
          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: _isSubmittingFee
                  ? null
                  : () => setState(() => _selectedPaymentMethod = index),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 13,
                ),
                decoration: BoxDecoration(
                  color: selected ? AppColors.softTint : AppColors.surface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: selected ? AppColors.primary : AppColors.border,
                    width: selected ? 1.5 : 1,
                  ),
                ),
                child: Row(
                  children: [
                    Icon(icon, size: 20, color: AppColors.primary),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(label, style: textTheme.labelLarge),
                    ),
                    Icon(
                      selected
                          ? Icons.check_circle_rounded
                          : Icons.radio_button_unchecked_rounded,
                      color: selected ? AppColors.primary : AppColors.mutedText,
                      size: 20,
                    ),
                  ],
                ),
              ),
            ),
          );
        }),

        if (_errorText != null) ...[
          const SizedBox(height: 8),
          Text(
            _errorText!,
            style: const TextStyle(
              color: AppColors.formError,
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],

        const SizedBox(height: 14),
        ElevatedButton(
          onPressed: _isSubmittingFee ? null : _completeFeeAndSubmit,
          child: _isSubmittingFee
              ? const SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(
              strokeWidth: 2.2,
              color: Colors.white,
            ),
          )
              : const Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text('Pay PKR 5,000 & Submit'),
              SizedBox(width: 8),
              Icon(Icons.check_rounded, size: 18),
            ],
          ),
        ),
      ],
    );
  }
}

class _StepProgressBar extends StatelessWidget {
  const _StepProgressBar({
    required this.label,
    required this.active,
    required this.completed,
  });

  final String label;
  final bool active;
  final bool completed;

  @override
  Widget build(BuildContext context) {
    final highlighted = active || completed;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          height: 5,
          decoration: BoxDecoration(
            color: highlighted ? AppColors.primary : AppColors.border,
            borderRadius: BorderRadius.circular(999),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: active ? FontWeight.w700 : FontWeight.w600,
            color: highlighted ? AppColors.primary : AppColors.mutedText,
          ),
        ),
      ],
    );
  }
}

class _DocUploadCard extends StatelessWidget {
  const _DocUploadCard({
    required this.title,
    required this.subtitle,
    required this.fileName,
    required this.previewBytes,
    required this.requiredDoc,
    required this.isUploading,
    required this.onUpload,
    required this.onRemove,
    this.onPreview,
  });

  final String title;
  final String subtitle;
  final String? fileName;
  final Uint8List? previewBytes;
  final bool requiredDoc;
  final bool isUploading;
  final VoidCallback onUpload;
  final VoidCallback onRemove;
  final VoidCallback? onPreview;

  @override
  Widget build(BuildContext context) {
    final uploaded = fileName != null;
    final textTheme = Theme.of(context).textTheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            GestureDetector(
              onTap: onPreview,
              child: Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: uploaded ? AppColors.softTint : AppColors.canvas,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: uploaded ? AppColors.primary : AppColors.border,
                  ),
                ),
                clipBehavior: Clip.antiAlias,
                child: isUploading
                    ? const Padding(
                  padding: EdgeInsets.all(11),
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: AppColors.primary,
                  ),
                )
                    : previewBytes != null
                    ? Image.memory(previewBytes!, fit: BoxFit.cover)
                    : Icon(
                  uploaded
                      ? Icons.check_circle_rounded
                      : Icons.upload_file_rounded,
                  color: uploaded
                      ? AppColors.primary
                      : AppColors.mutedText,
                  size: 22,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          title,
                          style: textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      if (requiredDoc)
                        const Text(
                          ' *',
                          style: TextStyle(
                            color: AppColors.formError,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    isUploading
                        ? 'Uploading to server...'
                        : (uploaded ? fileName! : subtitle),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.bodySmall?.copyWith(
                      color:
                      uploaded ? AppColors.primary : AppColors.mutedText,
                      fontWeight: uploaded ? FontWeight.w600 : FontWeight.w400,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            if (uploaded)
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextButton(
                    style: TextButton.styleFrom(
                      minimumSize: Size.zero,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 6,
                      ),
                    ),
                    onPressed: isUploading ? null : onUpload,
                    child: const Text(
                      'Replace',
                      style: TextStyle(
                        color: AppColors.primary,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Remove',
                    onPressed: isUploading ? null : onRemove,
                    icon: const Icon(
                      Icons.close_rounded,
                      size: 18,
                      color: AppColors.mutedText,
                    ),
                  ),
                ],
              )
            else
              OutlinedButton(
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(0, 36),
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                ),
                onPressed: isUploading ? null : onUpload,
                child: const Text('Upload'),
              ),
          ],
        ),
      ),
    );
  }
}