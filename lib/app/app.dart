import 'package:material_ui/material_ui.dart';

import '../features/auth/patient_auth_screen.dart';
import '../features/auth/role_selection_screen.dart';
import '../features/auth/splash_screen.dart';
import '../features/auth/welcome_screen.dart';
import '../features/patient/patient_shell.dart';
import 'app_state.dart';
import 'routes.dart';
import 'theme/app_colors.dart';
import 'theme/app_theme.dart';

class HomeCareApp extends StatefulWidget {
  const HomeCareApp({super.key});

  @override
  State<HomeCareApp> createState() => _HomeCareAppState();
}

class _HomeCareAppState extends State<HomeCareApp> {
  final HomeCareState _appState = HomeCareState();

  @override
  void dispose() {
    _appState.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return HomeCareScope(
      notifier: _appState,
      child: MaterialApp(
        title: 'Home Care',
        debugShowCheckedModeBanner: false,
        theme: buildHomeCareTheme(),
        initialRoute: AppRoutes.splash,
        routes: {
          AppRoutes.splash: (_) => const SplashScreen(),
          AppRoutes.welcome: (_) => const WelcomeScreen(),
          AppRoutes.roleSelect: (_) => const RoleSelectionScreen(),
          AppRoutes.patientAuth: (_) => const PatientAuthScreen(),
          AppRoutes.patientShell: (_) => const PatientShell(),
          AppRoutes.doctorAuth: (_) => const _ComingNextScreen(
            title: 'Doctor Access',
            subtitle:
            'Doctor Log In, PMDC signup, and PKR 5,000 fee onboarding are coming up after the Patient Portal.',
          ),
        },
      ),
    );
  }
}

class _ComingNextScreen extends StatelessWidget {
  const _ComingNextScreen({
    required this.title,
    required this.subtitle,
  });

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            subtitle,
            style: textTheme.bodyMedium?.copyWith(color: AppColors.mutedText),
            textAlign: TextAlign.center,
          ),
        ),
      ),
    );
  }
}