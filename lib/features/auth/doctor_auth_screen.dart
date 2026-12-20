import 'package:material_ui/material_ui.dart';

import '../../app/app_state.dart';
import '../../app/routes.dart';
import '../../app/theme/app_colors.dart';
import '../../core/constants/pakistan_cities.dart';
import '../../shared/models/home_care_models.dart';

class DoctorAuthScreen extends StatefulWidget {
  const DoctorAuthScreen({super.key});

  @override
  State<DoctorAuthScreen> createState() => _DoctorAuthScreenState();
}

class _DoctorAuthScreenState extends State<DoctorAuthScreen> {
  final _formKey = GlobalKey<FormState>();

  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _pmdcController = TextEditingController();
  final _passwordController = TextEditingController();

  static const List<String> _specialties = [
    'Cardiology',
    'Dermatology',
    'Neurology',
    'Pediatrics',
    'Dentistry',
    'General Physician',
  ];

  bool _isCreateAccount = false;
  bool _obscurePassword = true;
  bool _acceptedTerms = false;

  String _selectedSpecialty = _specialties.first;
  String _selectedCity = PakistanCities.defaultCity;
  String? _termsError;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _pmdcController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  String _digitsOnly(String raw) => raw.replaceAll(RegExp(r'\D'), '');

  String _formattedPhone() {
    final digits = _digitsOnly(_phoneController.text);
    if (digits.length == 10) {
      return '+92 ${digits.substring(0, 3)} ${digits.substring(3)}';
    }
    return '+92 ${_phoneController.text.trim()}';
  }

  void _switchMode(bool createAccount) {
    setState(() {
      _isCreateAccount = createAccount;
      _termsError = null;
    });
  }

  void _fillDemoDoctorLogin() {
    setState(() {
      _isCreateAccount = false;
      _emailController.text = 'ahmed.raza@homecare.pk';
      _passwordController.text = 'HomeCare123';
    });
  }

  void _submit() {
    final isValid = _formKey.currentState?.validate() ?? false;
    if (_isCreateAccount && !_acceptedTerms) {
      setState(() {
        _termsError =
        'Please accept the Terms, Privacy Policy & PKR 5,000 fee terms to continue.';
      });
      return;
    }
    setState(() => _termsError = null);
    if (!isValid) return;

    final state = HomeCareScope.read(context);
    final email = _emailController.text.trim().toLowerCase();

    if (!_isCreateAccount) {
      // Match an existing seeded doctor by email, or default to Dr. Ahmed Raza for demo login
      final matched = state.doctors.where(
            (d) => d.email.toLowerCase() == email,
      );
      final signedInDoctor = matched.isNotEmpty
          ? matched.first
          : state.doctors.first;

      state.signInDoctor(signedInDoctor);

      final nextRoute =
      signedInDoctor.verificationStatus == VerificationStatus.approved
          ? AppRoutes.doctorShell
          : AppRoutes.doctorVerificationGate;

      Navigator.of(context).pushNamedAndRemoveUntil(
        nextRoute,
            (_) => false,
      );
      return;
    }

    // Create account -> start PMDC Verification Upload flow
    final enteredName = _nameController.text.trim();
    final formattedName = enteredName.toLowerCase().startsWith('dr.')
        ? enteredName
        : 'Dr. $enteredName';

    final newDoctor = DoctorProfile(
      id: 'doc_${DateTime.now().millisecondsSinceEpoch}',
      name: formattedName,
      email: email,
      phone: _formattedPhone(),
      pmdcNumber: _pmdcController.text.trim().toUpperCase(),
      specialty: _selectedSpecialty,
      title: 'Consultant $_selectedSpecialty',
      qualification: 'MBBS',
      experienceYears: 5,
      rating: 5.0,
      reviewCount: 0,
      city: _selectedCity,
      baseFeePkr: 2000,
      availabilityLabel: 'Schedule pending verification',
      verificationStatus: VerificationStatus.pendingReview,
      registrationFeePaid: false,
      registrationFeeRefunded: false,
      acceptingBookings: false,
      clinics: const [],
    );

    state.signInDoctor(newDoctor);

    Navigator.of(context).pushNamed(AppRoutes.doctorVerificationUpload);
  }

  Future<void> _openSpecialtyPicker() async {
    final picked = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Select your specialty',
                  style: Theme.of(sheetContext).textTheme.headlineSmall,
                ),
                const SizedBox(height: 10),
                ..._specialties.map((specialty) {
                  final isSelected = specialty == _selectedSpecialty;
                  return ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(specialty),
                    trailing: isSelected
                        ? const Icon(
                      Icons.check_circle_rounded,
                      color: AppColors.primary,
                    )
                        : null,
                    onTap: () => Navigator.of(sheetContext).pop(specialty),
                  );
                }),
              ],
            ),
          ),
        );
      },
    );

    if (picked != null && mounted) {
      setState(() => _selectedSpecialty = picked);
    }
  }

  Future<void> _openCityPicker() async {
    String query = '';

    final picked = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (modalContext, setModalState) {
            final results = PakistanCities.search(query);
            return SafeArea(
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  20,
                  16,
                  20,
                  MediaQuery.of(modalContext).viewInsets.bottom + 16,
                ),
                child: SizedBox(
                  height: 420,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'Select primary practice city',
                        style: Theme.of(modalContext).textTheme.headlineSmall,
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        autofocus: true,
                        decoration: const InputDecoration(
                          hintText: 'Search 40 cities across Pakistan...',
                          prefixIcon: Icon(Icons.search_rounded),
                        ),
                        onChanged: (value) {
                          setModalState(() => query = value);
                        },
                      ),
                      const SizedBox(height: 12),
                      Expanded(
                        child: results.isEmpty
                            ? Center(
                          child: Text(
                            'No matching cities found.',
                            style: Theme.of(modalContext)
                                .textTheme
                                .bodyMedium
                                ?.copyWith(color: AppColors.mutedText),
                          ),
                        )
                            : ListView.separated(
                          itemCount: results.length,
                          separatorBuilder: (_, _) => const Divider(),
                          itemBuilder: (_, index) {
                            final city = results[index];
                            final isSelected = city == _selectedCity;
                            return ListTile(
                              contentPadding: EdgeInsets.zero,
                              title: Text(city),
                              trailing: isSelected
                                  ? const Icon(
                                Icons.check_circle_rounded,
                                color: AppColors.primary,
                              )
                                  : null,
                              onTap: () =>
                                  Navigator.of(sheetContext).pop(city),
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );

    if (picked != null && mounted) {
      setState(() => _selectedCity = picked);
    }
  }

  Future<void> _openForgotPasswordDialog() async {
    final sentEmail = await showDialog<String>(
      context: context,
      builder: (_) => _ForgotPasswordDialog(
        initialEmail: _emailController.text.trim(),
      ),
    );

    if (sentEmail != null && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Password reset link sent to $sentEmail (demo mode).',
          ),
        ),
      );
    }
  }

  void _showDoctorTermsDialog() {
    showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: AppColors.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: const Text('Doctor Terms & Fee Policy'),
          content: const Text(
            'Placeholder policy for Home Care prototype:\n\n'
                '• Doctors pay a one-time PKR 5,000 registration fee, fully refundable if PMDC verification is rejected.\n'
                '• Profiles stay hidden from patients until PMDC verification is approved.\n'
                '• Home Care charges a 5% platform commission per completed booking with automatic weekly bank payouts.\n'
                '• Pending patient requests auto-expire after 24 hours with no charge.\n'
                '• Doctor cancellations refund 100% to the patient.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text(
                'Close',
                style: TextStyle(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      backgroundColor: AppColors.canvas,
      appBar: AppBar(
        titleSpacing: 0,
        title: Text(
          'Doctor Access',
          style: textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
          child: Form(
            key: _formKey,
            autovalidateMode: AutovalidateMode.onUserInteraction,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Segmented toggle: Log in / Create account
                Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: AppColors.softTint,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: _SegmentButton(
                          label: 'Log in',
                          selected: !_isCreateAccount,
                          onTap: () => _switchMode(false),
                        ),
                      ),
                      Expanded(
                        child: _SegmentButton(
                          label: 'Create account',
                          selected: _isCreateAccount,
                          onTap: () => _switchMode(true),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 22),

                Text(
                  _isCreateAccount
                      ? 'Register your PMDC profile'
                      : 'Welcome back, Doctor',
                  style: textTheme.headlineMedium,
                ),
                const SizedBox(height: 6),
                Text(
                  _isCreateAccount
                      ? 'Complete your PMDC verification to manage hospital schedules and accept clinic appointments.'
                      : 'Sign in with your verified email and password to manage appointments and payouts.',
                  style: textTheme.bodyMedium?.copyWith(
                    color: AppColors.mutedText,
                  ),
                ),
                const SizedBox(height: 18),

                // Demo quick-fill helper on Log in
                if (!_isCreateAccount) ...[
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.softTint,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.verified_user_outlined,
                          size: 18,
                          color: AppColors.primary,
                        ),
                        const SizedBox(width: 10),
                        const Expanded(
                          child: Text(
                            'Demo verified doctor: Dr. Ahmed Raza',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: AppColors.ink,
                            ),
                          ),
                        ),
                        TextButton(
                          onPressed: _fillDemoDoctorLogin,
                          child: const Text(
                            'Auto-fill',
                            style: TextStyle(
                              color: AppColors.primary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                ],

                if (_isCreateAccount) ...[
                  Text('Full name', style: textTheme.labelLarge),
                  const SizedBox(height: 6),
                  TextFormField(
                    controller: _nameController,
                    textCapitalization: TextCapitalization.words,
                    autofillHints: const [AutofillHints.name],
                    decoration: const InputDecoration(
                      hintText: 'e.g. Dr. Ayesha Malik',
                      prefixIcon: Icon(Icons.person_outline_rounded),
                    ),
                    validator: (value) {
                      if (!_isCreateAccount) return null;
                      if (value == null || value.trim().length < 3) {
                        return 'Please enter your full name.';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),
                ],

                Text('Email address', style: textTheme.labelLarge),
                const SizedBox(height: 6),
                TextFormField(
                  controller: _emailController,
                  keyboardType: TextInputType.emailAddress,
                  autofillHints: const [AutofillHints.email],
                  decoration: const InputDecoration(
                    hintText: 'doctor@hospital.pk',
                    prefixIcon: Icon(Icons.email_outlined),
                  ),
                  validator: (value) {
                    final email = value?.trim() ?? '';
                    final emailRegex = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
                    if (!emailRegex.hasMatch(email)) {
                      return 'Enter a valid email address.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),

                if (_isCreateAccount) ...[
                  Text('Mobile number', style: textTheme.labelLarge),
                  const SizedBox(height: 6),
                  TextFormField(
                    controller: _phoneController,
                    keyboardType: TextInputType.phone,
                    decoration: const InputDecoration(
                      hintText: '300 1234567',
                      prefixText: '+92 ',
                      prefixStyle: TextStyle(
                        color: AppColors.ink,
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                      ),
                      prefixIcon: Icon(Icons.phone_outlined),
                    ),
                    validator: (value) {
                      if (!_isCreateAccount) return null;
                      final digits = _digitsOnly(value ?? '');
                      if (digits.length != 10 || !digits.startsWith('3')) {
                        return 'Enter a valid 10-digit mobile number starting with 3.';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),

                  Text('PMDC registration number', style: textTheme.labelLarge),
                  const SizedBox(height: 6),
                  TextFormField(
                    controller: _pmdcController,
                    textCapitalization: TextCapitalization.characters,
                    decoration: const InputDecoration(
                      hintText: 'e.g. PMDC-54120-P',
                      helperText: 'Verified manually before your profile goes live',
                      prefixIcon: Icon(Icons.badge_outlined),
                    ),
                    validator: (value) {
                      if (!_isCreateAccount) return null;
                      if ((value?.trim().length ?? 0) < 5) {
                        return 'Enter your valid PMDC registration number.';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),

                  Text('Primary specialty', style: textTheme.labelLarge),
                  const SizedBox(height: 6),
                  InkWell(
                    onTap: _openSpecialtyPicker,
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 14,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.medical_services_outlined,
                            color: AppColors.primary,
                            size: 20,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              _selectedSpecialty,
                              style: textTheme.bodyLarge,
                            ),
                          ),
                          const Icon(
                            Icons.keyboard_arrow_down_rounded,
                            color: AppColors.mutedText,
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  Text('Primary practice city', style: textTheme.labelLarge),
                  const SizedBox(height: 6),
                  InkWell(
                    onTap: _openCityPicker,
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 14,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.location_on_outlined,
                            color: AppColors.primary,
                            size: 20,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              '$_selectedCity, Pakistan',
                              style: textTheme.bodyLarge,
                            ),
                          ),
                          const Icon(
                            Icons.keyboard_arrow_down_rounded,
                            color: AppColors.mutedText,
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                ],

                Text('Password', style: textTheme.labelLarge),
                const SizedBox(height: 6),
                TextFormField(
                  controller: _passwordController,
                  obscureText: _obscurePassword,
                  autofillHints: _isCreateAccount
                      ? const [AutofillHints.newPassword]
                      : const [AutofillHints.password],
                  decoration: InputDecoration(
                    hintText: 'Minimum 8 characters',
                    prefixIcon: const Icon(Icons.lock_outline_rounded),
                    suffixIcon: IconButton(
                      tooltip: _obscurePassword
                          ? 'Show password'
                          : 'Hide password',
                      onPressed: () {
                        setState(() => _obscurePassword = !_obscurePassword);
                      },
                      icon: Icon(
                        _obscurePassword
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                      ),
                    ),
                  ),
                  validator: (value) {
                    if ((value?.trim().length ?? 0) < 8) {
                      return 'Password must be at least 8 characters.';
                    }
                    return null;
                  },
                ),

                if (!_isCreateAccount) ...[
                  const SizedBox(height: 6),
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(
                      onPressed: _openForgotPasswordDialog,
                      child: const Text(
                        'Forgot password?',
                        style: TextStyle(
                          color: AppColors.primary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ] else ...[
                  const SizedBox(height: 16),

                  // One-time PKR 5,000 fee callout with refundability note
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppColors.pendingBg,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: const Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.account_balance_wallet_outlined,
                          size: 20,
                          color: AppColors.pendingText,
                        ),
                        SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'One-time PKR 5,000 registration fee',
                                style: TextStyle(
                                  color: AppColors.pendingText,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              SizedBox(height: 4),
                              Text(
                                'Collected after uploading your PMDC documents. Fully refundable if your PMDC verification is rejected.',
                                style: TextStyle(
                                  color: AppColors.ink,
                                  fontSize: 12,
                                  height: 1.35,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Consent checkbox
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Checkbox(
                        value: _acceptedTerms,
                        onChanged: (checked) {
                          setState(() {
                            _acceptedTerms = checked ?? false;
                            if (_acceptedTerms) _termsError = null;
                          });
                        },
                      ),
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.only(top: 10),
                          child: Wrap(
                            children: [
                              Text(
                                'I agree to the one-time PKR 5,000 fee (refundable if PMDC verification is rejected) and ',
                                style: textTheme.bodySmall?.copyWith(
                                  color: AppColors.ink,
                                ),
                              ),
                              GestureDetector(
                                onTap: _showDoctorTermsDialog,
                                child: Text(
                                  'Doctor Terms & Privacy Policy',
                                  style: textTheme.bodySmall?.copyWith(
                                    color: AppColors.primary,
                                    fontWeight: FontWeight.w700,
                                    decoration: TextDecoration.underline,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (_termsError != null)
                    Padding(
                      padding: const EdgeInsets.only(left: 12, top: 2),
                      child: Text(
                        _termsError!,
                        style: const TextStyle(
                          color: AppColors.formError,
                          fontSize: 12,
                        ),
                      ),
                    ),
                ],

                const SizedBox(height: 20),
                ElevatedButton(
                  onPressed: _submit,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        _isCreateAccount
                            ? 'Continue to PMDC Verification'
                            : 'Log in to Doctor Portal',
                      ),
                      const SizedBox(width: 8),
                      const Icon(Icons.arrow_forward_rounded, size: 18),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ForgotPasswordDialog extends StatefulWidget {
  const _ForgotPasswordDialog({required this.initialEmail});

  final String initialEmail;

  @override
  State<_ForgotPasswordDialog> createState() => _ForgotPasswordDialogState();
}

class _ForgotPasswordDialogState extends State<_ForgotPasswordDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _emailController;

  @override
  void initState() {
    super.initState();
    _emailController = TextEditingController(text: widget.initialEmail);
  }

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
      ),
      title: const Text('Reset Doctor Password'),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Enter your registered doctor email address and we will send password reset instructions.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _emailController,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(
                hintText: 'doctor@hospital.pk',
                prefixIcon: Icon(Icons.email_outlined),
              ),
              validator: (value) {
                final email = value?.trim() ?? '';
                final regex = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
                if (!regex.hasMatch(email)) {
                  return 'Enter a valid email address.';
                }
                return null;
              },
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text(
            'Cancel',
            style: TextStyle(color: AppColors.mutedText),
          ),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(minimumSize: const Size(0, 42)),
          onPressed: () {
            if (!(_formKey.currentState?.validate() ?? false)) return;
            Navigator.of(context).pop(_emailController.text.trim());
          },
          child: const Text('Send reset link'),
        ),
      ],
    );
  }
}

class _SegmentButton extends StatelessWidget {
  const _SegmentButton({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(vertical: 11),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? AppColors.primary : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected ? Colors.white : AppColors.ink,
            fontWeight: FontWeight.w700,
            fontSize: 14,
          ),
        ),
      ),
    );
  }
}