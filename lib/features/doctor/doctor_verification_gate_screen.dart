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

  bool _isRefreshing = false;
  String? _statusMessage;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _refreshStatus(silent: true);
    });
  }

  Future<void> _refreshStatus({bool silent = false}) async {
    if (_isRefreshing) return;

    setState(() {
      _isRefreshing = true;
      if (!silent) _statusMessage = null;
    });

    try {
      final result = await HomeCareScope.read(
        context,
      ).refreshVerificationStatusLive();
      if (!mounted || result == null) return;

      if (!silent) {
        setState(() {
          switch (result.status) {
            case VerificationStatus.approved:
              _statusMessage =
              'Approved! Your PMDC profile is now live to patients.';
              break;
            case VerificationStatus.rejected:
              _statusMessage =
              'Verification was rejected. Review the reason below to resubmit.';
              break;
            case VerificationStatus.pendingReview:
              _statusMessage =
              'Still pending admin review. Check back shortly.';
              break;
          }
        });
      }
    } on ApiException catch (e) {
      if (mounted && !silent) {
        setState(() => _statusMessage = e.message);
      }
    } finally {
      if (mounted) setState(() => _isRefreshing = false);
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
    final status =
        doctor?.verificationStatus ?? VerificationStatus.pendingReview;
    final canPop = Navigator.of(context).canPop();

    final ({
    Color bg,
    Color fg,
    IconData icon,
    String badge,
    String title,
    String description,
    }) config = switch (status) {
      VerificationStatus.approved => (
      bg: AppColors.softTint,
      fg: AppColors.primary,
      icon: Icons.verified_rounded,
      badge: 'PMDC Verified · Live',
      title: 'Your profile is approved!',
      description:
      'Patients across Pakistan can now find you in search, view your hospital clinics, and request appointments.',
      ),
      VerificationStatus.rejected => (
      bg: _dangerBg,
      fg: _dangerText,
      icon: Icons.error_outline_rounded,
      badge: 'Action Required · Rejected',
      title: 'Verification needs updates',
      description: doctor?.rejectionReason ??
          'Your PMDC documents could not be verified. Please re-upload clear scans to resubmit.',
      ),
      VerificationStatus.pendingReview => (
      bg: AppColors.pendingBg,
      fg: AppColors.pendingText,
      icon: Icons.hourglass_top_rounded,
      badge: 'Pending Admin Review',
      title: 'Credentials under review',
      description:
      'Our verification team is reviewing your PMDC license and CNIC. Your profile stays hidden from patient search until approved.',
      ),
    };

    return Scaffold(
      backgroundColor: AppColors.canvas,
      appBar: AppBar(
        titleSpacing: canPop ? 0 : 20,
        title: Text(
          'Verification Status',
          style: textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
        ),
        actions: [
          IconButton(
            tooltip: 'Refresh status',
            onPressed: _isRefreshing ? null : () => _refreshStatus(),
            icon: _isRefreshing
                ? const SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
                : const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Main 3-state status card
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 56,
                        height: 56,
                        decoration: BoxDecoration(
                          color: config.bg,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Icon(config.icon, color: config.fg, size: 30),
                      ),
                      const SizedBox(height: 14),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: config.bg,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          config.badge,
                          style: TextStyle(
                            color: config.fg,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(config.title, style: textTheme.headlineMedium),
                      const SizedBox(height: 8),
                      Text(
                        config.description,
                        style: textTheme.bodyMedium?.copyWith(
                          color: AppColors.mutedText,
                          height: 1.45,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),

              // Doctor credentials & PKR 5,000 fee summary
              if (doctor != null)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Submitted Details', style: textTheme.titleSmall),
                        const SizedBox(height: 12),
                        _SummaryRow(label: 'Doctor', value: doctor.name),
                        _SummaryRow(
                          label: 'PMDC Number',
                          value: doctor.pmdcNumber,
                        ),
                        _SummaryRow(
                          label: 'Specialty',
                          value: '${doctor.specialty} · ${doctor.city}',
                        ),
                        _SummaryRow(
                          label: 'Registration Fee',
                          value: doctor.registrationFeeRefunded
                              ? 'PKR 5,000 · Refund initiated'
                              : doctor.registrationFeePaid
                              ? 'PKR 5,000 · Paid (refundable if rejected)'
                              : 'Unpaid',
                        ),
                      ],
                    ),
                  ),
                ),

              if (_statusMessage != null) ...[
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.softTint,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Text(
                    _statusMessage!,
                    style: textTheme.bodySmall?.copyWith(
                      color: AppColors.ink,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],

              const SizedBox(height: 22),

              // Primary CTA per verification state
              if (status == VerificationStatus.approved) ...[
                ElevatedButton.icon(
                  onPressed: () {
                    Navigator.of(context).pushNamedAndRemoveUntil(
                      AppRoutes.doctorShell,
                          (_) => false,
                    );
                  },
                  icon: const Icon(Icons.dashboard_rounded, size: 18),
                  label: const Text('Open Doctor Portal'),
                ),
              ] else if (status == VerificationStatus.rejected) ...[
                ElevatedButton.icon(
                  onPressed: () {
                    Navigator.of(context).pushNamed(
                      AppRoutes.doctorVerificationUpload,
                    );
                  },
                  icon: const Icon(Icons.upload_file_rounded, size: 18),
                  label: const Text('Re-upload Documents & Resubmit'),
                ),
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  onPressed: _isRefreshing ? null : () => _refreshStatus(),
                  icon: const Icon(Icons.refresh_rounded, size: 18),
                  label: const Text('Check Verification Status'),
                ),
              ] else ...[
                ElevatedButton.icon(
                  onPressed: _isRefreshing ? null : () => _refreshStatus(),
                  icon: const Icon(Icons.refresh_rounded, size: 18),
                  label: Text(
                    _isRefreshing ? 'Checking...' : 'Check Verification Status',
                  ),
                ),
              ],

              const SizedBox(height: 12),
              TextButton.icon(
                onPressed: _signOut,
                icon: const Icon(
                  Icons.logout_rounded,
                  size: 18,
                  color: _dangerText,
                ),
                label: const Text(
                  'Log Out',
                  style: TextStyle(
                    color: _dangerText,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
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
            width: 124,
            child: Text(label, style: Theme.of(context).textTheme.bodySmall),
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