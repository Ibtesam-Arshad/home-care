import 'package:material_ui/material_ui.dart';

import '../../app/app_state.dart';
import '../../app/theme/app_colors.dart';
import '../../shared/models/home_care_models.dart';

enum _DoctorAptSegment { requests, upcoming, past, cancelled }

class DoctorAppointmentsTab extends StatefulWidget {
  const DoctorAppointmentsTab({super.key});

  @override
  State<DoctorAppointmentsTab> createState() => _DoctorAppointmentsTabState();
}

class _DoctorAppointmentsTabState extends State<DoctorAppointmentsTab> {
  static const Color _dangerBg = Color(0xFFFAF0EC);
  static const Color _dangerText = Color(0xFF996052);

  _DoctorAptSegment _segment = _DoctorAptSegment.requests;

  List<Appointment> _filter(
      List<Appointment> all,
      _DoctorAptSegment segment,
      ) {
    return all.where((apt) {
      switch (segment) {
        case _DoctorAptSegment.requests:
          return apt.status == AppointmentStatus.requested;
        case _DoctorAptSegment.upcoming:
          return apt.status == AppointmentStatus.approved ||
              apt.status == AppointmentStatus.confirmed;
        case _DoctorAptSegment.past:
          return apt.status == AppointmentStatus.completed ||
              apt.status == AppointmentStatus.noShow;
        case _DoctorAptSegment.cancelled:
          return apt.status == AppointmentStatus.cancelled ||
              apt.status == AppointmentStatus.expired;
      }
    }).toList();
  }

  String _statusLabel(AppointmentStatus status) {
    switch (status) {
      case AppointmentStatus.requested:
        return 'Pending approval';
      case AppointmentStatus.approved:
        return 'Approved · Unpaid';
      case AppointmentStatus.confirmed:
        return 'Confirmed · Paid';
      case AppointmentStatus.completed:
        return 'Completed';
      case AppointmentStatus.cancelled:
        return 'Cancelled';
      case AppointmentStatus.noShow:
        return 'No-show';
      case AppointmentStatus.expired:
        return 'Expired (24h)';
    }
  }

  ({Color bg, Color fg}) _statusColors(AppointmentStatus status) {
    switch (status) {
      case AppointmentStatus.requested:
      case AppointmentStatus.approved:
        return (bg: AppColors.pendingBg, fg: AppColors.pendingText);
      case AppointmentStatus.confirmed:
      case AppointmentStatus.completed:
        return (bg: AppColors.softTint, fg: AppColors.primary);
      case AppointmentStatus.cancelled:
      case AppointmentStatus.noShow:
      case AppointmentStatus.expired:
        return (bg: _dangerBg, fg: _dangerText);
    }
  }

  Future<void> _confirmDoctorCancel(
      Appointment apt,
      String patientName,
      ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: AppColors.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: Text(
            apt.status == AppointmentStatus.requested
                ? 'Decline appointment request?'
                : 'Cancel patient visit?',
          ),
          content: Text(
            apt.paid
                ? 'Cancelling $patientName\'s paid visit issues a 100% refund (PKR ${apt.feePkr}) to the patient.'
                : 'No payment has been collected from $patientName yet, so cancelling removes this request with zero charge.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text(
                'Keep',
                style: TextStyle(color: AppColors.mutedText),
              ),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: _dangerText,
                minimumSize: const Size(0, 40),
              ),
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: Text(
                apt.status == AppointmentStatus.requested
                    ? 'Decline'
                    : 'Cancel visit',
              ),
            ),
          ],
        );
      },
    );

    if (confirmed == true && mounted) {
      HomeCareScope.read(context).cancelAppointment(
        apt.id,
        by: CancelledBy.doctor,
      );
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            apt.paid
                ? 'Visit cancelled. 100% refund (PKR ${apt.feePkr}) issued to $patientName.'
                : 'Request for $patientName cancelled.',
          ),
        ),
      );
    }
  }

  void _openVisitDetailsSheet(Appointment apt, String patientName) {
    final badge = _statusColors(apt.status);
    final commission = (apt.feePkr * Appointment.platformCommissionRate).round();
    final net = apt.doctorNetPayoutPkr.round();

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) {
        final textTheme = Theme.of(sheetContext).textTheme;
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Text('Visit Details', style: textTheme.headlineSmall),
                    const Spacer(),
                    IconButton(
                      onPressed: () => Navigator.of(sheetContext).pop(),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Align(
                  alignment: Alignment.centerLeft,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: badge.bg,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      _statusLabel(apt.status),
                      style: TextStyle(
                        color: badge.fg,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                _DetailRow(label: 'Patient', value: patientName),
                _DetailRow(
                  label: 'Hospital',
                  value: '${apt.hospitalName}\n${apt.address}, ${apt.city}',
                ),
                _DetailRow(
                  label: 'Schedule',
                  value: '${apt.dateIso} · ${apt.timeSlotPkt} PKT',
                ),
                _DetailRow(label: 'Gross Fee', value: 'PKR ${apt.feePkr}'),
                _DetailRow(
                  label: 'Platform Fee (5%)',
                  value: '-PKR $commission',
                ),
                _DetailRow(
                  label: 'Your Net Payout',
                  value: 'PKR $net',
                ),
                if (apt.visitReason != null)
                  _DetailRow(label: 'Visit Reason', value: apt.visitReason!),
                const SizedBox(height: 12),
                OutlinedButton(
                  onPressed: () => Navigator.of(sheetContext).pop(),
                  child: const Text('Close'),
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
    final doctorAll = state.appointmentsForDoctor(doctor.id);

    final reqList = _filter(doctorAll, _DoctorAptSegment.requests);
    final upList = _filter(doctorAll, _DoctorAptSegment.upcoming);
    final pastList = _filter(doctorAll, _DoctorAptSegment.past);
    final cancelList = _filter(doctorAll, _DoctorAptSegment.cancelled);

    final items = switch (_segment) {
      _DoctorAptSegment.requests => reqList,
      _DoctorAptSegment.upcoming => upList,
      _DoctorAptSegment.past => pastList,
      _DoctorAptSegment.cancelled => cancelList,
    };

    return SafeArea(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('Appointments', style: textTheme.headlineMedium),
                const SizedBox(height: 4),
                Text(
                  'Review requests within 24h, track visits, and update outcomes.',
                  style: textTheme.bodySmall,
                ),
                const SizedBox(height: 12),

                // 4-column segmented bar (never clips on mobile)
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
                        child: _SegPill(
                          label: 'Requests',
                          count: reqList.length,
                          selected: _segment == _DoctorAptSegment.requests,
                          onTap: () => setState(
                                () => _segment = _DoctorAptSegment.requests,
                          ),
                        ),
                      ),
                      Expanded(
                        child: _SegPill(
                          label: 'Upcoming',
                          count: upList.length,
                          selected: _segment == _DoctorAptSegment.upcoming,
                          onTap: () => setState(
                                () => _segment = _DoctorAptSegment.upcoming,
                          ),
                        ),
                      ),
                      Expanded(
                        child: _SegPill(
                          label: 'Past',
                          count: pastList.length,
                          selected: _segment == _DoctorAptSegment.past,
                          onTap: () => setState(
                                () => _segment = _DoctorAptSegment.past,
                          ),
                        ),
                      ),
                      Expanded(
                        child: _SegPill(
                          label: 'Cancelled',
                          count: cancelList.length,
                          selected: _segment == _DoctorAptSegment.cancelled,
                          onTap: () => setState(
                                () => _segment = _DoctorAptSegment.cancelled,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          Expanded(
            child: items.isEmpty
                ? Center(
              child: Padding(
                padding: const EdgeInsets.all(28),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 58,
                      height: 58,
                      decoration: BoxDecoration(
                        color: AppColors.softTint,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: const Icon(
                        Icons.calendar_today_rounded,
                        color: AppColors.primary,
                        size: 26,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'No appointments here',
                      style: textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Visits matching this status for ${doctor.name} will show up here.',
                      textAlign: TextAlign.center,
                      style: textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            )
                : ListView.separated(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
              itemCount: items.length,
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final apt = items[index];
                final patientName = state.patientNameFor(apt.patientId);
                final badge = _statusColors(apt.status);
                final net = apt.doctorNetPayoutPkr.round();

                return Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 9,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: badge.bg,
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                _statusLabel(apt.status),
                                style: TextStyle(
                                  color: badge.fg,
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
                        const SizedBox(height: 3),
                        Row(
                          children: [
                            const Icon(
                              Icons.local_hospital_outlined,
                              size: 14,
                              color: AppColors.primary,
                            ),
                            const SizedBox(width: 5),
                            Expanded(
                              child: Text(
                                '${apt.hospitalName} · ${apt.city}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: textTheme.bodySmall?.copyWith(
                                  color: AppColors.ink,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 3),
                        Row(
                          children: [
                            const Icon(
                              Icons.schedule_rounded,
                              size: 14,
                              color: AppColors.primary,
                            ),
                            const SizedBox(width: 5),
                            Text(
                              '${apt.dateIso} · ${apt.timeSlotPkt} PKT (Gross PKR ${apt.feePkr})',
                              style: textTheme.bodySmall,
                            ),
                          ],
                        ),
                        if (apt.visitReason != null) ...[
                          const SizedBox(height: 6),
                          Text(
                            'Reason: ${apt.visitReason}',
                            style: textTheme.bodySmall?.copyWith(
                              color: AppColors.ink,
                            ),
                          ),
                        ],
                        const SizedBox(height: 12),
                        const Divider(),
                        const SizedBox(height: 8),

                        if (apt.status == AppointmentStatus.requested)
                          Row(
                            children: [
                              Expanded(
                                child: ElevatedButton(
                                  style: ElevatedButton.styleFrom(
                                    minimumSize: const Size(0, 38),
                                  ),
                                  onPressed: () {
                                    HomeCareScope.read(
                                      context,
                                    ).approveAppointment(apt.id);
                                    ScaffoldMessenger.of(
                                      context,
                                    ).showSnackBar(
                                      SnackBar(
                                        content: Text(
                                          'Approved $patientName\'s visit.',
                                        ),
                                      ),
                                    );
                                  },
                                  child: const Text('Approve'),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: OutlinedButton(
                                  style: OutlinedButton.styleFrom(
                                    minimumSize: const Size(0, 38),
                                  ),
                                  onPressed: () => _confirmDoctorCancel(
                                    apt,
                                    patientName,
                                  ),
                                  child: const Text('Decline'),
                                ),
                              ),
                            ],
                          )
                        else if (apt.status ==
                            AppointmentStatus.approved ||
                            apt.status == AppointmentStatus.confirmed)
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              ElevatedButton(
                                style: ElevatedButton.styleFrom(
                                  minimumSize: const Size(0, 38),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                  ),
                                ),
                                onPressed: () => HomeCareScope.read(
                                  context,
                                ).completeAppointment(apt.id),
                                child: const Text('Mark Completed'),
                              ),
                              OutlinedButton(
                                style: OutlinedButton.styleFrom(
                                  minimumSize: const Size(0, 38),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                  ),
                                ),
                                onPressed: () => HomeCareScope.read(
                                  context,
                                ).markNoShow(apt.id),
                                child: const Text('No-show'),
                              ),
                              OutlinedButton(
                                style: OutlinedButton.styleFrom(
                                  minimumSize: const Size(0, 38),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                  ),
                                ),
                                onPressed: () => _openVisitDetailsSheet(
                                  apt,
                                  patientName,
                                ),
                                child: const Text('Details'),
                              ),
                              TextButton(
                                style: TextButton.styleFrom(
                                  minimumSize: const Size(0, 38),
                                  foregroundColor: _dangerText,
                                ),
                                onPressed: () => _confirmDoctorCancel(
                                  apt,
                                  patientName,
                                ),
                                child: const Text(
                                  'Cancel (100% refund)',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          )
                        else
                          Align(
                            alignment: Alignment.centerLeft,
                            child: OutlinedButton(
                              style: OutlinedButton.styleFrom(
                                minimumSize: const Size(0, 38),
                              ),
                              onPressed: () => _openVisitDetailsSheet(
                                apt,
                                patientName,
                              ),
                              child: const Text('View Details'),
                            ),
                          ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _SegPill extends StatelessWidget {
  const _SegPill({
    required this.label,
    required this.count,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final int count;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 2),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? AppColors.primary : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: selected ? Colors.white : AppColors.ink,
                fontSize: 11,
                fontWeight: FontWeight.w700,
              ),
            ),
            Text(
              '$count',
              style: TextStyle(
                color: selected ? Colors.white70 : AppColors.mutedText,
                fontSize: 11,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.label,
    required this.value,
  });

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 118,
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