import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../app/app_state.dart';
import '../../app/routes.dart';
import '../../app/theme/app_colors.dart';
import '../../core/constants/pakistan_cities.dart';

class PatientAuthScreen extends StatefulWidget {
  const PatientAuthScreen({super.key});

  @override
  State<PatientAuthScreen> createState() => _PatientAuthScreenState();
}

class _PatientAuthScreenState extends State<PatientAuthScreen> {
  final _formKey = GlobalKey<FormState>();

  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _passwordController = TextEditingController();

  final List<TextEditingController> _otpControllers = List.generate(
    6,
        (_) => TextEditingController(),
  );
  final List<FocusNode> _otpFocusNodes = List.generate(
    6,
        (_) => FocusNode(),
  );

  bool _isCreateAccount = false;
  bool _usePasswordLogin = false;
  bool _obscurePassword = true;
  bool _acceptedTerms = false;
  bool _isOtpStep = false;
  bool _isLoading = false;

  String _selectedCity = PakistanCities.defaultCity;
  String? _devOtpCode;
  String? _termsError;
  String? _otpError;
  String? _apiError;

  Timer? _resendTimer;
  int _secondsRemaining = 0;

  @override
  void dispose() {
    _resendTimer?.cancel();
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _passwordController.dispose();
    for (final c in _otpControllers) {
      c.dispose();
    }
    for (final node in _otpFocusNodes) {
      node.dispose();
    }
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
      _usePasswordLogin = false;
      _termsError = null;
      _otpError = null;
      _apiError = null;
    });
  }

  void _fillDemoPatient() {
    setState(() {
      _isCreateAccount = false;
      _phoneController.text = '300 1234567';
      if (_usePasswordLogin) {
        _passwordController.text = 'HomeCare123';
      }
      _apiError = null;
    });
  }

  void _startResendCountdown() {
    _resendTimer?.cancel();
    setState(() => _secondsRemaining = 30);
    _resendTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_secondsRemaining <= 1) {
        timer.cancel();
        setState(() => _secondsRemaining = 0);
      } else {
        setState(() => _secondsRemaining -= 1);
      }
    });
  }

  void _clearOtpInputs() {
    for (final controller in _otpControllers) {
      controller.clear();
    }
    _otpError = null;
  }

  Future<void> _submitForm() async {
    if (_isLoading) return;

    final isValid = _formKey.currentState?.validate() ?? false;
    if (_isCreateAccount && !_acceptedTerms) {
      setState(() {
        _termsError = 'Please accept the Terms & Privacy Policy to continue.';
      });
      return;
    }
    setState(() {
      _termsError = null;
      _apiError = null;
    });
    if (!isValid) return;

    final state = HomeCareScope.read(context);

    // Optional password login calls FastAPI directly
    if (!_isCreateAccount && _usePasswordLogin) {
      setState(() => _isLoading = true);
      try {
        await state.loginPatientWithPassword(
          identifier: _formattedPhone(),
          password: _passwordController.text,
        );
        if (!mounted) return;
        _resendTimer?.cancel();
        Navigator.of(context).pushNamedAndRemoveUntil(
          AppRoutes.patientShell,
              (_) => false,
        );
      } on ApiException catch (e) {
        if (mounted) setState(() => _apiError = e.message);
      } finally {
        if (mounted) setState(() => _isLoading = false);
      }
      return;
    }

    // Request OTP from FastAPI
    setState(() => _isLoading = true);
    try {
      final result = await state.requestPatientOtp(_formattedPhone());
      if (!mounted) return;

      if (!_isCreateAccount && !result.isExistingUser) {
        setState(() {
          _apiError =
          'No patient account found for ${result.phone}. Switch to "Create account" to sign up.';
        });
        return;
      }

      _clearOtpInputs();
      setState(() {
        _devOtpCode = result.devOtp;
        _isOtpStep = true;
      });
      _startResendCountdown();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _otpFocusNodes.first.requestFocus();
      });
    } on ApiException catch (e) {
      if (mounted) setState(() => _apiError = e.message);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _resendOtp() async {
    if (_isLoading) return;
    setState(() {
      _isLoading = true;
      _otpError = null;
    });
    try {
      final result = await HomeCareScope.read(
        context,
      ).requestPatientOtp(_formattedPhone());
      if (!mounted) return;
      _clearOtpInputs();
      setState(() => _devOtpCode = result.devOtp);
      _startResendCountdown();
    } on ApiException catch (e) {
      if (mounted) setState(() => _otpError = e.message);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _handleOtpChange(int index, String value) {
    final digits = _digitsOnly(value);

    if (digits.length > 1) {
      for (int i = 0; i < 6; i++) {
        _otpControllers[i].text = i < digits.length ? digits[i] : '';
      }
      final focusIndex = digits.length >= 6 ? 5 : digits.length;
      _otpFocusNodes[focusIndex].requestFocus();
      setState(() => _otpError = null);
      return;
    }

    if (digits.length == 1) {
      _otpControllers[index].text = digits;
      _otpControllers[index].selection = const TextSelection.collapsed(
        offset: 1,
      );
      if (index < 5) {
        _otpFocusNodes[index + 1].requestFocus();
      } else {
        _otpFocusNodes[index].unfocus();
      }
    } else if (value.isEmpty && index > 0) {
      _otpFocusNodes[index - 1].requestFocus();
    }

    if (_otpError != null) {
      setState(() => _otpError = null);
    }
  }

  void _fillDemoOtp() {
    final code = _devOtpCode ?? '123456';
    for (int i = 0; i < 6; i++) {
      _otpControllers[i].text = i < code.length ? code[i] : '';
    }
    _otpFocusNodes.last.unfocus();
    setState(() => _otpError = null);
  }

  Future<void> _verifyOtp() async {
    if (_isLoading) return;

    final code = _otpControllers.map((c) => c.text.trim()).join();
    if (code.length < 6) {
      setState(() => _otpError = 'Please enter all 6 digits.');
      return;
    }

    setState(() {
      _isLoading = true;
      _otpError = null;
    });

    try {
      final password = _passwordController.text.trim();
      await HomeCareScope.read(context).verifyPatientOtp(
        phone: _formattedPhone(),
        code: code,
        fullName: _isCreateAccount ? _nameController.text.trim() : null,
        email: _isCreateAccount ? _emailController.text.trim() : null,
        city: _isCreateAccount ? _selectedCity : null,
        optionalPassword:
        _isCreateAccount && password.isNotEmpty ? password : null,
      );
      if (!mounted) return;
      _resendTimer?.cancel();
      Navigator.of(context).pushNamedAndRemoveUntil(
        AppRoutes.patientShell,
            (_) => false,
      );
    } on ApiException catch (e) {
      if (mounted) setState(() => _otpError = e.message);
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
                        'Select your city',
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
                        child: results.isEmpty
                            ? Center(
                          child: Text(
                            'No matching cities found.',
                            style: Theme.of(context).textTheme.bodyMedium
                                ?.copyWith(color: AppColors.mutedText),
                          ),
                        )
                            : ListView.separated(
                          itemCount: results.length,
                          separatorBuilder: (_, _) => const Divider(),
                          itemBuilder: (context, index) {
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

  void _showPolicyDialog() {
    showDialog<void>(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: AppColors.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: const Text('Terms & Privacy Policy'),
          content: const Text(
            'Home Care patient policy:\n\n'
                '• Patient registration is always free.\n'
                '• Your email address is used to send appointment reminder emails.\n'
                '• You only pay after a doctor approves your clinic visit request.\n'
                '• Patient cancellations receive a 75% refund; doctor cancellations receive a 100% refund.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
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
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: _isLoading
              ? null
              : () {
            if (_isOtpStep) {
              _resendTimer?.cancel();
              setState(() => _isOtpStep = false);
            } else {
              Navigator.of(context).pop();
            }
          },
        ),
        title: Text(
          _isOtpStep ? 'Verify mobile number' : 'Patient Access',
          style: textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
          child:
          _isOtpStep ? _buildOtpView(textTheme) : _buildFormView(textTheme),
        ),
      ),
    );
  }

  Widget _buildFormView(TextTheme textTheme) {
    return Form(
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
            _isCreateAccount ? 'Create your patient account' : 'Welcome back',
            style: textTheme.headlineMedium,
          ),
          const SizedBox(height: 6),
          Text(
            _isCreateAccount
                ? 'Always free. Add your email so we can send appointment reminders.'
                : 'Enter your Pakistan mobile number to continue with OTP or optional password.',
            style: textTheme.bodyMedium?.copyWith(color: AppColors.mutedText),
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
                hintText: 'e.g. Ayesha Tariq',
                prefixIcon: Icon(Icons.person_outline_rounded),
              ),
              validator: (value) {
                if (!_isCreateAccount) return null;
                if (value == null || value.trim().length < 2) {
                  return 'Please enter your full name.';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),

            Text('Email address', style: textTheme.labelLarge),
            const SizedBox(height: 6),
            TextFormField(
              controller: _emailController,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(
                hintText: 'you@example.com',
                helperText: 'Used to send appointment reminder emails',
                prefixIcon: Icon(Icons.email_outlined),
              ),
              validator: (value) {
                if (!_isCreateAccount) return null;
                final email = value?.trim() ?? '';
                final emailRegex = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
                if (!emailRegex.hasMatch(email)) {
                  return 'Enter a valid email address for appointment reminders.';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),
          ],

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
              final digits = _digitsOnly(value ?? '');
              if (digits.length != 10 || !digits.startsWith('3')) {
                return 'Enter a valid 10-digit mobile number starting with 3.';
              }
              return null;
            },
          ),

          if (_isCreateAccount) ...[
            const SizedBox(height: 16),
            Text('City', style: textTheme.labelLarge),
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

            Text('Password (optional)', style: textTheme.labelLarge),
            const SizedBox(height: 6),
            TextFormField(
              controller: _passwordController,
              obscureText: _obscurePassword,
              decoration: InputDecoration(
                hintText: 'Leave blank to use OTP only',
                helperText: 'Optional — minimum 8 characters if set',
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
                final text = value?.trim() ?? '';
                if (text.isNotEmpty && text.length < 8) {
                  return 'Optional password must be at least 8 characters.';
                }
                return null;
              },
            ),
            const SizedBox(height: 14),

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
                        Text('I agree to the ', style: textTheme.bodySmall),
                        GestureDetector(
                          onTap: _showPolicyDialog,
                          child: Text(
                            'Terms & Privacy Policy',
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
          ] else ...[
            const SizedBox(height: 12),
            if (_usePasswordLogin) ...[
              Text('Password', style: textTheme.labelLarge),
              const SizedBox(height: 6),
              TextFormField(
                controller: _passwordController,
                obscureText: _obscurePassword,
                decoration: InputDecoration(
                  hintText: 'Enter your password',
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
                  if (!_usePasswordLogin) return null;
                  if ((value?.trim().length ?? 0) < 8) {
                    return 'Enter your password (at least 8 characters).';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 8),
            ],
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: () {
                  setState(() {
                    _usePasswordLogin = !_usePasswordLogin;
                    _apiError = null;
                  });
                },
                child: Text(
                  _usePasswordLogin
                      ? 'Use 6-digit OTP instead'
                      : 'Log in with optional password',
                  style: const TextStyle(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ],

          const SizedBox(height: 18),
          ElevatedButton(
            onPressed: _isLoading ? null : _submitForm,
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
                  !_isCreateAccount && _usePasswordLogin
                      ? 'Log in'
                      : 'Send verification code',
                ),
                const SizedBox(width: 8),
                const Icon(Icons.arrow_forward_rounded, size: 18),
              ],
            ),
          ),

          if (!_isCreateAccount) ...[
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: AppColors.softTint,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.border),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.info_outline_rounded,
                    size: 18,
                    color: AppColors.primary,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Seeded patient: +92 300 1234567 (OTP 123456 or HomeCare123)',
                      style: textTheme.bodySmall?.copyWith(color: AppColors.ink),
                    ),
                  ),
                  TextButton(
                    onPressed: _fillDemoPatient,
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
    );
  }

  Widget _buildOtpView(TextTheme textTheme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Enter 6-digit code', style: textTheme.headlineMedium),
        const SizedBox(height: 8),
        Text(
          'We sent a verification code to ${_formattedPhone()}.',
          style: textTheme.bodyMedium?.copyWith(color: AppColors.mutedText),
        ),
        const SizedBox(height: 16),

        if (_devOtpCode != null) ...[
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: AppColors.pendingBg,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.border),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.key_rounded,
                  size: 18,
                  color: AppColors.pendingText,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Dev OTP from server: $_devOtpCode',
                    style: const TextStyle(
                      color: AppColors.pendingText,
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: _fillDemoOtp,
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
          const SizedBox(height: 22),
        ],

        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: List.generate(6, (index) {
            return SizedBox(
              width: 48,
              child: TextField(
                controller: _otpControllers[index],
                focusNode: _otpFocusNodes[index],
                keyboardType: TextInputType.number,
                textAlign: TextAlign.center,
                style: textTheme.headlineSmall,
                decoration: const InputDecoration(
                  contentPadding: EdgeInsets.symmetric(vertical: 14),
                ),
                onChanged: (value) => _handleOtpChange(index, value),
              ),
            );
          }),
        ),

        if (_otpError != null) ...[
          const SizedBox(height: 12),
          Text(
            _otpError!,
            style: const TextStyle(
              color: AppColors.formError,
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],

        const SizedBox(height: 24),
        ElevatedButton(
          onPressed: _isLoading ? null : _verifyOtp,
          child: _isLoading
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
              Text('Verify & continue'),
              SizedBox(width: 8),
              Icon(Icons.check_rounded, size: 18),
            ],
          ),
        ),
        const SizedBox(height: 14),

        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            TextButton(
              onPressed: _isLoading
                  ? null
                  : () {
                _resendTimer?.cancel();
                setState(() => _isOtpStep = false);
              },
              child: const Text(
                'Change number',
                style: TextStyle(color: AppColors.mutedText),
              ),
            ),
            TextButton(
              onPressed:
              (_secondsRemaining == 0 && !_isLoading) ? _resendOtp : null,
              child: Text(
                _secondsRemaining > 0
                    ? 'Resend in ${_secondsRemaining}s'
                    : 'Resend code',
                style: TextStyle(
                  color: _secondsRemaining > 0
                      ? AppColors.mutedText
                      : AppColors.primary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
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