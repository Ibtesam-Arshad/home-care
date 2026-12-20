import 'package:material_ui/material_ui.dart';

import '../../app/app_state.dart';
import '../../app/routes.dart';
import '../../app/theme/app_colors.dart';
import '../../shared/models/home_care_models.dart';

class DoctorVerificationUploadScreen extends StatefulWidget {
  const DoctorVerificationUploadScreen({super.key});

  @override
  State<DoctorVerificationUploadScreen> createState() =>
      _DoctorVerificationUploadScreenState();
}

class _DoctorVerificationUploadScreenState
    extends State<DoctorVerificationUploadScreen> {
  // 0 = Document Upload, 1 = One-Time PKR 5,000 Registration Fee
  int _step = 0;

  String? _pmdcDocName;
  String? _cnicFrontName;
  String? _cnicBackName;
  String? _degreeDocName;
  String? _errorText;

  int _selectedPaymentMethod = 0;
  static const List<(String, IconData)> _paymentMethods = [
    ('Debit / Credit Card', Icons.credit_card_rounded),
    ('JazzCash', Icons.account_balance_wallet_outlined),
    ('Easypaisa', Icons.phone_android_rounded),
    ('Bank Transfer', Icons.account_balance_outlined),
  ];

  bool get _requiredDocsReady =>
      _pmdcDocName != null && _cnicFrontName != null && _cnicBackName != null;

  void _simulatePickDoc(String type) {
    setState(() {
      _errorText = null;
      switch (type) {
        case 'pmdc':
          _pmdcDocName = 'PMDC_License_Certificate.pdf (1.2 MB)';
          break;
        case 'cnic_front':
          _cnicFrontName = 'CNIC_Front.jpg (840 KB)';
          break;
        case 'cnic_back':
          _cnicBackName = 'CNIC_Back.jpg (790 KB)';
          break;
        case 'degree':
          _degreeDocName = 'MBBS_Degree.pdf (1.5 MB)';
          break;
      }
    });
  }

  void _removeDoc(String type) {
    setState(() {
      switch (type) {
        case 'pmdc':
          _pmdcDocName = null;
          break;
        case 'cnic_front':
          _cnicFrontName = null;
          break;
        case 'cnic_back':
          _cnicBackName = null;
          break;
        case 'degree':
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
    setState(() {
      _errorText = null;
      _step = 1;
    });
  }

  void _completeFeeAndSubmit() {
    final state = HomeCareScope.read(context);
    final current = state.currentDoctor;

    if (current != null) {
      state.updateDoctorProfile(
        DoctorProfile(
          id: current.id,
          name: current.name,
          email: current.email,
          phone: current.phone,
          pmdcNumber: current.pmdcNumber,
          specialty: current.specialty,
          title: current.title,
          qualification: current.qualification,
          experienceYears: current.experienceYears,
          rating: current.rating,
          reviewCount: current.reviewCount,
          city: current.city,
          baseFeePkr: current.baseFeePkr,
          availabilityLabel: current.availabilityLabel,
          photoUrl: current.photoUrl,
          verificationStatus: VerificationStatus.pendingReview,
          rejectionReason: null,
          registrationFeePaid: true,
          registrationFeeRefunded: false,
          acceptingBookings: false,
          clinics: current.clinics,
        ),
      );
    }

    Navigator.of(context).pushNamedAndRemoveUntil(
      AppRoutes.doctorVerificationGate,
          (_) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final doctor = HomeCareScope.of(context).currentDoctor;

    return Scaffold(
      backgroundColor: AppColors.canvas,
      appBar: AppBar(
        titleSpacing: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () {
            if (_step == 1) {
              setState(() => _step = 0);
            } else {
              Navigator.of(context).pop();
            }
          },
        ),
        title: Text(
          _step == 0 ? 'PMDC Verification' : 'Registration Fee',
          style: textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // 2-step progress indicator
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
              ? 'PMDC #${doctor.pmdcNumber} · Upload clear photos or PDFs (max 5 MB each). Your profile stays hidden until approved.'
              : 'Upload clear photos or PDFs (max 5 MB each). Your profile stays hidden until approved.',
          style: textTheme.bodyMedium?.copyWith(color: AppColors.mutedText),
        ),
        const SizedBox(height: 18),

        _DocUploadCard(
          title: 'PMDC License Certificate',
          subtitle: 'Required · PDF, JPG, or PNG (max 5 MB)',
          fileName: _pmdcDocName,
          requiredDoc: true,
          onUpload: () => _simulatePickDoc('pmdc'),
          onRemove: () => _removeDoc('pmdc'),
        ),
        const SizedBox(height: 12),

        _DocUploadCard(
          title: 'CNIC (Front Side)',
          subtitle: 'Required · Must match your registered name',
          fileName: _cnicFrontName,
          requiredDoc: true,
          onUpload: () => _simulatePickDoc('cnic_front'),
          onRemove: () => _removeDoc('cnic_front'),
        ),
        const SizedBox(height: 12),

        _DocUploadCard(
          title: 'CNIC (Back Side)',
          subtitle: 'Required · Clear, readable edges',
          fileName: _cnicBackName,
          requiredDoc: true,
          onUpload: () => _simulatePickDoc('cnic_back'),
          onRemove: () => _removeDoc('cnic_back'),
        ),
        const SizedBox(height: 12),

        _DocUploadCard(
          title: 'Degree / FCPS Certificate',
          subtitle: 'Optional · Helps speed up verification',
          fileName: _degreeDocName,
          requiredDoc: false,
          onUpload: () => _simulatePickDoc('degree'),
          onRemove: () => _removeDoc('degree'),
        ),

        if (_errorText != null) ...[
          const SizedBox(height: 12),
          Text(
            _errorText!,
            style: const TextStyle(
              color: AppColors.formError,
              fontSize: 13,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],

        const SizedBox(height: 22),
        ElevatedButton(
          onPressed: _continueToFee,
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

        // Fee summary card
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

        Text('Select payment method (demo)', style: textTheme.titleSmall),
        const SizedBox(height: 10),
        ...List.generate(_paymentMethods.length, (index) {
          final (label, icon) = _paymentMethods[index];
          final selected = index == _selectedPaymentMethod;
          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: () => setState(() => _selectedPaymentMethod = index),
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
                      child: Text(
                        label,
                        style: textTheme.labelLarge,
                      ),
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

        const SizedBox(height: 14),
        ElevatedButton(
          onPressed: _completeFeeAndSubmit,
          child: const Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text('Pay PKR 5,000 & Submit · Demo'),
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
    required this.requiredDoc,
    required this.onUpload,
    required this.onRemove,
  });

  final String title;
  final String subtitle;
  final String? fileName;
  final bool requiredDoc;
  final VoidCallback onUpload;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final uploaded = fileName != null;
    final textTheme = Theme.of(context).textTheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: uploaded ? AppColors.softTint : AppColors.canvas,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: uploaded ? AppColors.primary : AppColors.border,
                ),
              ),
              child: Icon(
                uploaded
                    ? Icons.check_circle_rounded
                    : Icons.upload_file_rounded,
                color: uploaded ? AppColors.primary : AppColors.mutedText,
                size: 22,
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
                    uploaded ? fileName! : subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.bodySmall?.copyWith(
                      color: uploaded
                          ? AppColors.primary
                          : AppColors.mutedText,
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
                    onPressed: onUpload,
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
                    onPressed: onRemove,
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
                onPressed: onUpload,
                child: const Text('Upload'),
              ),
          ],
        ),
      ),
    );
  }
}