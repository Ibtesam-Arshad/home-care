import 'package:material_ui/material_ui.dart';

import '../../app/app_state.dart';
import '../../app/routes.dart';
import '../../app/theme/app_colors.dart';
import '../../shared/models/home_care_models.dart';

class DoctorVerificationGateScreen extends StatefulWidget {
  const DoctorVerificationGateScreen({super.key});

  @override
  State<DoctorVerificationGateScreen> createState() =>
      _DoctorVerificationGateScreenState();
}

class _DoctorVerificationGateScreenState
    extends State<DoctorVerificationGateScreen> {
  static const Color _dangerBg = Color(0xFFFAF0EC);
  static const Color _dangerText = Color(0xFF996052);

  VerificationStatus _status = VerificationStatus.pendingReview;

  void _setDemoStatus(VerificationStatus nextStatus) {
    final state = HomeCareScope.read(context);
    final current = state.currentDoctor;

    setState(() => _status = nextStatus);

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
          verificationStatus: nextStatus,
          rejectionReason: nextStatus == VerificationStatus.rejected
              ? 'PMDC license certificate image was blurry. Please upload a clearer scan.'
              : null,
          registrationFeePaid: true,
          registrationFeeRefunded: nextStatus == VerificationStatus.rejected,
          acceptingBookings: nextStatus == VerificationStatus.approved,
          clinics: current.clinics,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final doctor = HomeCareScope.of(context).currentDoctor;

    final (badgeBg, badgeFg, badgeText, icon, heading, subtitle) =
    switch (_status) {
      VerificationStatus.pendingReview => (
      AppColors.pendingBg,
      AppColors.pendingText,
      'Pending Review',
      Icons.hourglass_top_rounded,
      'Verification in progress',
      'Our team is reviewing your PMDC license and CNIC. Your profile stays hidden from patients until approved.',
      ),
      VerificationStatus.rejected => (
      _dangerBg,
      _dangerText,
      'Rejected · Refund Eligible',
      Icons.error_outline_rounded,
      'Verification needs updates',
      'PMDC license certificate image was blurry. Please resubmit a clearer scan. Your PKR 5,000 fee is refundable on rejection.',
      ),
      VerificationStatus.approved => (
      AppColors.softTint,
      AppColors.primary,
      'Approved · Live',
      Icons.verified_rounded,
      'You are PMDC Verified!',
      'Welcome to Home Care. Your doctor portal is now unlocked so you can add hospital schedules and start accepting patient visits.',
      ),
    };

    return Scaffold(
      backgroundColor: AppColors.canvas,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: const Text('Verification Status'),
        actions: [
          TextButton(
            onPressed: () {
              final state = HomeCareScope.read(context);
              Navigator.of(context).pushNamedAndRemoveUntil(
                AppRoutes.welcome,
                    (_) => false,
              );
              state.signOutDoctor();
            },
            child: const Text(
              'Log out',
              style: TextStyle(color: AppColors.mutedText),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Demo state switcher (Pending / Rejected / Approved)
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: AppColors.softTint,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Padding(
                      padding: EdgeInsets.only(left: 8, bottom: 6, top: 2),
                      child: Text(
                        'Demo preview: switch verification state',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: AppColors.mutedText,
                        ),
                      ),
                    ),
                    Row(
                      children: [
                        Expanded(
                          child: _StateSwitchBtn(
                            label: 'Pending',
                            selected:
                            _status == VerificationStatus.pendingReview,
                            onTap: () => _setDemoStatus(
                              VerificationStatus.pendingReview,
                            ),
                          ),
                        ),
                        Expanded(
                          child: _StateSwitchBtn(
                            label: 'Rejected',
                            selected: _status == VerificationStatus.rejected,
                            onTap: () =>
                                _setDemoStatus(VerificationStatus.rejected),
                          ),
                        ),
                        Expanded(
                          child: _StateSwitchBtn(
                            label: 'Approved',
                            selected: _status == VerificationStatus.approved,
                            onTap: () =>
                                _setDemoStatus(VerificationStatus.approved),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // Status hero icon + badge
              Center(
                child: Container(
                  width: 72,
                  height: 72,
                  decoration: BoxDecoration(
                    color: badgeBg,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(icon, color: badgeFg, size: 36),
                ),
              ),
              const SizedBox(height: 14),
              Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: badgeBg,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    badgeText,
                    style: TextStyle(
                      color: badgeFg,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Text(
                heading,
                style: textTheme.headlineMedium,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                subtitle,
                style: textTheme.bodyMedium?.copyWith(
                  color: AppColors.mutedText,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 22),

              // Submission summary card
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Application summary', style: textTheme.titleSmall),
                      const SizedBox(height: 10),
                      _SummaryRow(
                        label: 'Doctor',
                        value: doctor?.name ?? 'Dr. New Applicant',
                      ),
                      _SummaryRow(
                        label: 'PMDC #',
                        value: doctor?.pmdcNumber ?? '-',
                      ),
                      _SummaryRow(
                        label: 'Documents',
                        value: 'PMDC License, CNIC (Front & Back)',
                      ),
                      _SummaryRow(
                        label: 'PKR 5,000 Fee',
                        value: _status == VerificationStatus.rejected
                            ? 'Paid · Refund initiated'
                            : 'Paid (one-time)',
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),

              if (_status == VerificationStatus.rejected)
                ElevatedButton(
                  onPressed: () {
                    Navigator.of(context).pushNamed(
                      AppRoutes.doctorVerificationUpload,
                    );
                  },
                  child: const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text('Resubmit Documents'),
                      SizedBox(width: 8),
                      Icon(Icons.upload_file_rounded, size: 18),
                    ],
                  ),
                )
              else if (_status == VerificationStatus.approved)
                ElevatedButton(
                  onPressed: () {
                    Navigator.of(context).pushNamedAndRemoveUntil(
                      AppRoutes.doctorShell,
                          (_) => false,
                    );
                  },
                  child: const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text('Enter Doctor Portal'),
                      SizedBox(width: 8),
                      Icon(Icons.arrow_forward_rounded, size: 18),
                    ],
                  ),
                )
              else
                OutlinedButton(
                  onPressed: () {
                    Navigator.of(context).pushNamed(
                      AppRoutes.doctorVerificationUpload,
                    );
                  },
                  child: const Text('View / Update Uploaded Documents'),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StateSwitchBtn extends StatelessWidget {
  const _StateSwitchBtn({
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
        padding: const EdgeInsets.symmetric(vertical: 8),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? AppColors.primary : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: selected ? Colors.white : AppColors.ink,
          ),
        ),
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({
    required this.label,
    required this.value,
  });

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 112,
            child: Text(
              label,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}