abstract final class AppRoutes {
  // Shared onboarding
  static const splash = '/';
  static const welcome = '/welcome';
  static const roleSelect = '/role-select';

  // Patient portal
  static const patientAuth = '/patient/auth';
  static const patientShell = '/patient';
  static const doctorDetail = '/patient/doctor';

  // Doctor onboarding & portal
  static const doctorAuth = '/doctor/auth';
  static const doctorVerificationUpload = '/doctor/verification/upload';
  static const doctorRegistrationFee = '/doctor/verification/fee';
  static const doctorVerificationGate = '/doctor/verification/status';
  static const doctorShell = '/doctor';
}