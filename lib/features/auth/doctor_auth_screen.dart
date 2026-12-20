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
  static const List<String> _specialties = [
    'Cardiology',
    'Dermatology',
    'Neurology',
    'Pediatrics',
    'Dentistry',
    'General Physician',
    'Gynecology',
    'Orthopedics',
    'ENT Specialist',
    'Psychiatry',
  ];

  final _formKey = GlobalKey<FormState>();

  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _pmdcController = TextEditingController();
  final _passwordController = TextEditingController();

  bool _isCreateAccount = false;
  bool _obscurePassword = true;
  bool _isLoading = false;

  String _selectedSpecialty = _specialties.first;
  String _selectedCity = PakistanCities.defaultCity;
  String? _apiError;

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

  void _fillDemoDoctor() {
    setState(() {
      _isCreateAccount = false;
      _emailController.text = 'ahmed.raza@homecare.pk';
      _passwordController.text = 'HomeCare123';
      _apiError = null;
    });
  }

  Future<void> _submit() async {
    if (_isLoading) return;
    if (!(_formKey.currentState?.validate() ?? false)) return;

    setState(() {
      _isLoading = true;
      _apiError = null;
    });

    final state = HomeCareScope.read(context);

    try {
      if (_isCreateAccount) {
        await state.registerDoctorLive(
          fullName: _nameController.text.trim(),
          email: _emailController.text.trim(),
          phone: _formattedPhone(),
          pmdcNumber: _pmdcController.text.trim(),
          specialty: _selectedSpecialty,
          city: _selectedCity,
          password: _passwordController.text,
        );
        if (!mounted) return;
        Navigator.of(context).pushNamedAndRemoveUntil(
          AppRoutes.doctorVerificationUpload,
              (_) => false,
        );
      } else {
        final doctor = await state.loginDoctorLive(
          email: _emailController.text.trim(),
          password: _passwordController.text,
        );
        if (!mounted) return;

        final String nextRoute;
        if (doctor.verificationStatus == VerificationStatus.approved) {
          nextRoute = AppRoutes.doctorShell;
        } else if (!doctor.registrationFeePaid) {
          nextRoute = AppRoutes.doctorVerificationUpload;
        } else {
          nextRoute = AppRoutes.doctorVerificationGate;
        }

        Navigator.of(context).pushNamedAndRemoveUntil(
          nextRoute,
              (_) => false,
        );
      }
    } on ApiException catch (e) {
      if (mounted) setState(() => _apiError = e.message);
    } finally {
      if (mounted) setState(() => _isLoading = false);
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
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            final results = PakistanCities.search(query);
            return SafeArea(
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  20,
                  16,
                  20,
                  MediaQuery.of(context).viewInsets.bottom + 16,
                ),
                child: SizedBox(
                  height: 420,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'Select practice city',
                        style: Theme.of(context).textTheme.headlineSmall,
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
                        child: ListView.separated(
                          itemCount: results.length,
                          separatorBuilder: (_, _) => const Divider(),
                          itemBuilder: (context, index) {
                            final city = results[index];
                            final selected = city == _selectedCity;
                            return ListTile(
                              contentPadding: EdgeInsets.zero,
                              title: Text(city),
                              trailing: selected
                                  ? const Icon(
                                Icons.check_circle_rounded,
                                color: AppColors.primary,
                              )
                                  : null,
                              onTap: () => Navigator.of(context).pop(city),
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
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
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
                        child: _DocSegmentButton(
                          label: 'Log in',
                          selected: !_isCreateAccount,
                          onTap: () => setState(() {
                            _isCreateAccount = false;
                            _apiError = null;
                          }),
                        ),
                      ),
                      Expanded(
                        child: _DocSegmentButton(
                          label: 'Register (PMDC)',
                          selected: _isCreateAccount,
                          onTap: () => setState(() {
                            _isCreateAccount = true;
                            _apiError = null;
                          }),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 22),

                Text(
                  _isCreateAccount
                      ? 'Register your PMDC profile'
                      : 'Doctor Portal sign in',
                  style: textTheme.headlineMedium,
                ),
                const SizedBox(height: 6),
                Text(
                  _isCreateAccount
                      ? 'Complete registration, upload your PMDC license & CNIC, and pay the refundable PKR 5,000 verification fee.'
                      : 'Sign in with your registered email and password to manage requests, clinics, and weekly payouts.',
                  style: textTheme.bodyMedium?.copyWith(
                    color: AppColors.mutedText,
                  ),
                ),
                const SizedBox(height: 18),

                if (_apiError != null) ...[
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFAF0EC),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.formError),
                    ),
                    child: Text(
                      _apiError!,
                      style: const TextStyle(
                        color: AppColors.formError,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                ],

                if (_isCreateAccount) ...[
                  Text('Full name', style: textTheme.labelLarge),
                  const SizedBox(height: 6),
                  TextFormField(
                    controller: _nameController,
                    textCapitalization: TextCapitalization.words,
                    decoration: const InputDecoration(
                      hintText: 'Dr. Ayesha Malik',
                      prefixIcon: Icon(Icons.person_outline_rounded),
                    ),
                    validator: (value) {
                      if (!_isCreateAccount) return null;
                      if (value == null || value.trim().length < 3) {
                        return 'Enter your full name.';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 14),

                  Text('PMDC registration number', style: textTheme.labelLarge),
                  const SizedBox(height: 6),
                  TextFormField(
                    controller: _pmdcController,
                    textCapitalization: TextCapitalization.characters,
                    decoration: const InputDecoration(
                      hintText: 'PMDC-54120-P',
                      prefixIcon: Icon(Icons.verified_user_outlined),
                    ),
                    validator: (value) {
                      if (!_isCreateAccount) return null;
                      if (value == null || value.trim().length < 5) {
                        return 'Enter a valid PMDC registration number.';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 14),

                  Text('Primary specialty', style: textTheme.labelLarge),
                  const SizedBox(height: 6),
                  DropdownButtonFormField<String>(
                    initialValue: _selectedSpecialty,
                    decoration: const InputDecoration(
                      prefixIcon: Icon(Icons.medical_services_outlined),
                    ),
                    items: _specialties
                        .map(
                          (s) => DropdownMenuItem(value: s, child: Text(s)),
                    )
                        .toList(),
                    onChanged: (value) {
                      if (value != null) {
                        setState(() => _selectedSpecialty = value);
                      }
                    },
                  ),
                  const SizedBox(height: 14),

                  Text('Mobile number', style: textTheme.labelLarge),
                  const SizedBox(height: 6),
                  TextFormField(
                    controller: _phoneController,
                    keyboardType: TextInputType.phone,
                    decoration: const InputDecoration(
                      hintText: '300 4112233',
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
                        return 'Enter a valid 10-digit Pakistan mobile number.';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 14),

                  Text('Practice city', style: textTheme.labelLarge),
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
                  const SizedBox(height: 14),
                ],

                Text('Email address', style: textTheme.labelLarge),
                const SizedBox(height: 6),
                TextFormField(
                  controller: _emailController,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(
                    hintText: 'ahmed.raza@homecare.pk',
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
                const SizedBox(height: 14),

                Text('Password', style: textTheme.labelLarge),
                const SizedBox(height: 6),
                TextFormField(
                  controller: _passwordController,
                  obscureText: _obscurePassword,
                  decoration: InputDecoration(
                    hintText: 'Minimum 8 characters',
                    prefixIcon: const Icon(Icons.lock_outline_rounded),
                    suffixIcon: IconButton(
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
                    if ((value?.length ?? 0) < 8) {
                      return 'Password must be at least 8 characters.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 20),

                ElevatedButton(
                  onPressed: _isLoading ? null : _submit,
                  child: _isLoading
                      ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.2,
                      color: Colors.white,
                    ),
                  )
                      : Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        _isCreateAccount
                            ? 'Continue to PMDC upload'
                            : 'Sign in to Doctor Portal',
                      ),
                      const SizedBox(width: 8),
                      const Icon(Icons.arrow_forward_rounded, size: 18),
                    ],
                  ),
                ),

                if (!_isCreateAccount) ...[
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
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
                          Icons.verified_outlined,
                          size: 18,
                          color: AppColors.primary,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Seeded doctor: ahmed.raza@homecare.pk / HomeCare123',
                            style: textTheme.bodySmall?.copyWith(
                              color: AppColors.ink,
                            ),
                          ),
                        ),
                        TextButton(
                          onPressed: _fillDemoDoctor,
                          child: const Text(
                            'Fill',
                            style: TextStyle(
                              color: AppColors.primary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DocSegmentButton extends StatelessWidget {
  const _DocSegmentButton({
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