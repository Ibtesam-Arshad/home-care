import 'package:material_ui/material_ui.dart';

import '../../app/app_state.dart';
import '../../app/theme/app_colors.dart';
import '../../shared/models/home_care_models.dart';

class DoctorDashboardTab extends StatelessWidget {
  const DoctorDashboardTab({
    super.key,
    required this.onOpenAppointments,
    required this.onOpenSchedule,
    required this.onOpenEarnings,
    required this.onOpenProfile,
  });

  final VoidCallback onOpenAppointments;
  final VoidCallback onOpenSchedule;
  final VoidCallback onOpenEarnings;
  final VoidCallback onOpenProfile;

  void _openDoctorNotifications(BuildContext context, HomeCareState state) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) {
        final textTheme = Theme.of(sheetContext).textTheme;
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 22),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Text('Doctor Notifications', style: textTheme.headlineSmall),
                    const Spacer(),
                    IconButton(
                      onPressed: () => Navigator.of(sheetContext).pop(),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                if (state.doctorNotifications.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 20),
                    child: Text(
                      'No notifications yet.',
                      textAlign: TextAlign.center,
                      style: textTheme.bodyMedium?.copyWith(
                        color: AppColors.mutedText,
                      ),
                    ),
                  )
                else
                  ...state.doctorNotifications.take(5).map(
                        (note) => Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.softTint,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(
                            Icons.notifications_active_outlined,
                            size: 18,
                            color: AppColors.primary,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              note,
                              style: textTheme.bodySmall?.copyWith(
                                color: AppColors.ink,
                              ),
                            ),
                          ),
                        ],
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

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final state = HomeCareScope.of(context);
    final doctor = state.currentDoctor ?? state.doctors.first;

    final doctorAppointments = state.appointmentsForDoctor(doctor.id);
    final pendingRequests = doctorAppointments
        .where((a) => a.status == AppointmentStatus.requested)
        .toList();
    final upcomingVisits = doctorAppointments
        .where(
          (a) =>
      a.status == AppointmentStatus.approved ||
          a.status == AppointmentStatus.confirmed,
    )
        .toList();
    final payout = state.payoutSummaryForDoctor(doctor.id);

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Top bar: brand mark + notification bell + booking status chip
            Row(
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: AppColors.primary,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Stack(
                    alignment: Alignment.center,
                    children: [
                      Icon(Icons.home_rounded, color: Colors.white, size: 20),
                      Positioned(
                        bottom: 7,
                        child: Icon(
                          Icons.add_rounded,
                          color: AppColors.primary,
                          size: 10,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Text.rich(
                  TextSpan(
                    text: 'homecare',
                    style: textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.4,
                    ),
                    children: const [
                      TextSpan(
                        text: '.',
                        style: TextStyle(color: AppColors.accent),
                      ),
                    ],
                  ),
                ),
                const Spacer(),
                InkWell(
                  borderRadius: BorderRadius.circular(999),
                  onTap: onOpenProfile,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: doctor.acceptingBookings
                          ? AppColors.softTint
                          : AppColors.pendingBg,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 7,
                          height: 7,
                          decoration: BoxDecoration(
                            color: doctor.acceptingBookings
                                ? AppColors.primary
                                : AppColors.pendingText,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          doctor.acceptingBookings ? 'Accepting' : 'Paused',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: doctor.acceptingBookings
                                ? AppColors.primary
                                : AppColors.pendingText,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Stack(
                  children: [
                    IconButton(
                      tooltip: 'Notifications',
                      onPressed: () => _openDoctorNotifications(context, state),
                      style: IconButton.styleFrom(
                        backgroundColor: AppColors.surface,
                        side: const BorderSide(color: AppColors.border),
                      ),
                      icon: const Icon(
                        Icons.notifications_none_rounded,
                        color: AppColors.ink,
                      ),
                    ),
                    if (state.doctorNotifications.isNotEmpty)
                      Positioned(
                        right: 10,
                        top: 10,
                        child: Container(
                          width: 8,
                          height: 8,
                          decoration: const BoxDecoration(
                            color: AppColors.accent,
                            shape: BoxShape.circle,
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Doctor greeting + verified PMDC badge
            Row(
              children: [
                Flexible(
                  child: Text(
                    doctor.name,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.headlineMedium,
                  ),
                ),
                const SizedBox(width: 6),
                const Icon(
                  Icons.verified_rounded,
                  color: AppColors.primary,
                  size: 20,
                ),
              ],
            ),
            const SizedBox(height: 3),
            Text(
              '${doctor.specialty} · ${doctor.pmdcNumber} · ${doctor.city}',
              style: textTheme.bodySmall,
            ),
            const SizedBox(height: 16),

            // KPI strip
            Row(
              children: [
                Expanded(
                  child: _KpiCard(
                    label: 'Pending',
                    value: '${pendingRequests.length}',
                    sublabel: 'To review',
                    onTap: onOpenAppointments,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _KpiCard(
                    label: 'Upcoming',
                    value: '${upcomingVisits.length}',
                    sublabel: 'Clinic visits',
                    onTap: onOpenAppointments,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _KpiCard(
                    label: 'Net Payout',
                    value: 'PKR ${payout.netPayoutPkr.round()}',
                    sublabel: 'After 5% fee',
                    highlight: true,
                    onTap: onOpenEarnings,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),

            // Urgent pending requests queue
            Row(
              children: [
                Text('Pending requests', style: textTheme.headlineSmall),
                const Spacer(),
                TextButton(
                  onPressed: onOpenAppointments,
                  child: const Text(
                    'See all',
                    style: TextStyle(
                      color: AppColors.primary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),

            if (pendingRequests.isEmpty)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Text(
                    'All caught up! No pending appointment requests right now.',
                    style: textTheme.bodyMedium?.copyWith(
                      color: AppColors.mutedText,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
              )
            else
              ...pendingRequests.take(3).map((apt) {
                final patientName = state.patientNameFor(apt.patientId);
                final net = apt.doctorNetPayoutPkr.round();

                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Card(
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.pendingBg,
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: const Text(
                                  'Needs approval · 24h',
                                  style: TextStyle(
                                    color: AppColors.pendingText,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              const Spacer(),
                              Text(
                                'PKR $net net',
                                style: const TextStyle(
                                  color: AppColors.primary,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Text(
                            patientName,
                            style: textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${apt.hospitalName} · ${apt.dateIso} · ${apt.timeSlotPkt} PKT',
                            style: textTheme.bodySmall?.copyWith(
                              color: AppColors.ink,
                            ),
                          ),
                          if (apt.visitReason != null) ...[
                            const SizedBox(height: 6),
                            Text(
                              'Reason: ${apt.visitReason}',
                              style: textTheme.bodySmall,
                            ),
                          ],
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Expanded(
                                child: ElevatedButton(
                                  style: ElevatedButton.styleFrom(
                                    minimumSize: const Size(0, 40),
                                  ),
                                  onPressed: () {
                                    HomeCareScope.read(
                                      context,
                                    ).approveAppointment(apt.id);
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(
                                          'Approved $patientName\'s visit. Patient can now pay to confirm.',
                                        ),
                                      ),
                                    );
                                  },
                                  child: const Text('Approve'),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: OutlinedButton(
                                  style: OutlinedButton.styleFrom(
                                    minimumSize: const Size(0, 40),
                                  ),
                                  onPressed: () {
                                    HomeCareScope.read(
                                      context,
                                    ).cancelAppointment(
                                      apt.id,
                                      by: CancelledBy.doctor,
                                    );
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(
                                          'Declined $patientName\'s request.',
                                        ),
                                      ),
                                    );
                                  },
                                  child: const Text('Decline'),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }),

            // Next upcoming visits snapshot
            if (upcomingVisits.isNotEmpty) ...[
              const SizedBox(height: 12),
              Row(
                children: [
                  Text('Upcoming clinic visits', style: textTheme.headlineSmall),
                  const Spacer(),
                  TextButton(
                    onPressed: onOpenAppointments,
                    child: const Text(
                      'Manage',
                      style: TextStyle(
                        color: AppColors.primary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              ...upcomingVisits.take(2).map((apt) {
                final patientName = state.patientNameFor(apt.patientId);
                final isPaid = apt.status == AppointmentStatus.confirmed;

                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Card(
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Row(
                        children: [
                          Container(
                            width: 42,
                            height: 42,
                            decoration: BoxDecoration(
                              color: AppColors.softTint,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Icon(
                              Icons.calendar_today_rounded,
                              color: AppColors.primary,
                              size: 20,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  patientName,
                                  style: textTheme.titleSmall?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '${apt.hospitalName} · ${apt.dateIso} · ${apt.timeSlotPkt} PKT',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: textTheme.bodySmall,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: isPaid
                                  ? AppColors.softTint
                                  : AppColors.pendingBg,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              isPaid ? 'Paid' : 'Awaiting pay',
                              style: TextStyle(
                                color: isPaid
                                    ? AppColors.primary
                                    : AppColors.pendingText,
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }),
            ],

            const SizedBox(height: 14),
            Text('Quick shortcuts', style: textTheme.titleSmall),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: onOpenSchedule,
                    icon: const Icon(Icons.local_hospital_outlined, size: 18),
                    label: const Text('Hospitals'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: onOpenEarnings,
                    icon: const Icon(
                      Icons.account_balance_wallet_outlined,
                      size: 18,
                    ),
                    label: const Text('Payouts'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _KpiCard extends StatelessWidget {
  const _KpiCard({
    required this.label,
    required this.value,
    required this.sublabel,
    required this.onTap,
    this.highlight = false,
  });

  final String label;
  final String value;
  final String sublabel;
  final VoidCallback onTap;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: highlight ? AppColors.softTint : AppColors.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: highlight ? AppColors.primary : AppColors.border,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: textTheme.bodySmall),
            const SizedBox(height: 4),
            Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: textTheme.titleMedium?.copyWith(
                color: highlight ? AppColors.primary : AppColors.ink,
                fontWeight: FontWeight.w800,
              ),
            ),
            Text(
              sublabel,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}