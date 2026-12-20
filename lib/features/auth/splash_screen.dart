import 'package:material_ui/material_ui.dart';

import '../../app/app_state.dart';
import '../../app/routes.dart';
import '../../app/theme/app_colors.dart';
import '../../shared/models/home_care_models.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  bool _hasNavigated = false;

  void _goNext() {
    if (_hasNavigated || !mounted) return;
    _hasNavigated = true;

    final state = HomeCareScope.read(context);
    String targetRoute = AppRoutes.welcome;

    if (state.currentPatient != null) {
      targetRoute = AppRoutes.patientShell;
    } else if (state.currentDoctor != null) {
      final doc = state.currentDoctor!;
      if (doc.verificationStatus == VerificationStatus.approved) {
        targetRoute = AppRoutes.doctorShell;
      } else if (!doc.registrationFeePaid) {
        targetRoute = AppRoutes.doctorVerificationUpload;
      } else {
        targetRoute = AppRoutes.doctorVerificationGate;
      }
    }

    Navigator.of(context).pushReplacementNamed(targetRoute);
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      backgroundColor: AppColors.canvas,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          child: Column(
            children: [
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: _goNext,
                  child: const Text(
                    'Skip',
                    style: TextStyle(
                      color: AppColors.mutedText,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
              const Spacer(),
              SizedBox(
                width: 190,
                height: 190,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Container(
                      width: 190,
                      height: 190,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: AppColors.accent.withValues(alpha: 0.16),
                          width: 1.5,
                        ),
                      ),
                    ),
                    Container(
                      width: 142,
                      height: 142,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: AppColors.softTint,
                        border: Border.all(
                          color: AppColors.accent.withValues(alpha: 0.28),
                          width: 1.5,
                        ),
                      ),
                    ),
                    Container(
                      width: 92,
                      height: 92,
                      decoration: BoxDecoration(
                        color: AppColors.primary,
                        borderRadius: BorderRadius.circular(26),
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.ink.withValues(alpha: 0.16),
                            blurRadius: 20,
                            offset: const Offset(0, 10),
                          ),
                        ],
                      ),
                      child: const Stack(
                        alignment: Alignment.center,
                        children: [
                          Icon(
                            Icons.home_rounded,
                            color: Colors.white,
                            size: 46,
                          ),
                          Positioned(
                            bottom: 22,
                            child: Icon(
                              Icons.add_rounded,
                              color: AppColors.primary,
                              size: 20,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 28),
              Text.rich(
                TextSpan(
                  text: 'homecare',
                  style: textTheme.headlineLarge?.copyWith(
                    letterSpacing: -0.6,
                  ),
                  children: const [
                    TextSpan(
                      text: '.',
                      style: TextStyle(color: AppColors.accent),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Good health. Closer to home.',
                textAlign: TextAlign.center,
                style: textTheme.bodyMedium?.copyWith(
                  color: AppColors.mutedText,
                ),
              ),
              const Spacer(),
              SizedBox(
                width: 180,
                child: TweenAnimationBuilder<double>(
                  tween: Tween<double>(begin: 0, end: 1),
                  duration: const Duration(milliseconds: 2300),
                  onEnd: _goNext,
                  builder: (context, value, _) {
                    return ClipRRect(
                      borderRadius: BorderRadius.circular(999),
                      child: LinearProgressIndicator(
                        value: value,
                        minHeight: 5,
                        backgroundColor: AppColors.border,
                        color: AppColors.primary,
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 14),
              Text(
                'PMDC-verified doctors across Pakistan',
                style: textTheme.bodySmall,
              ),
              const SizedBox(height: 12),
            ],
          ),
        ),
      ),
    );
  }
}