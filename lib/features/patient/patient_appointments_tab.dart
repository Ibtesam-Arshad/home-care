import 'package:material_ui/material_ui.dart';

import '../../app/app_state.dart';
import '../../app/theme/app_colors.dart';
import '../../shared/models/home_care_models.dart';

enum _AppointmentsSegment { upcoming, past, cancelled }

class PatientAppointmentsTab extends StatefulWidget {
  const PatientAppointmentsTab({
    super.key,
    required this.onFindDoctor,
  });

  final VoidCallback onFindDoctor;

  @override
  State<PatientAppointmentsTab> createState() => _PatientAppointmentsTabState();
}

class _PatientAppointmentsTabState extends State<PatientAppointmentsTab> {
  static const Color _dangerBg = Color(0xFFFAF0EC);
  static const Color _dangerText = Color(0xFF996052);

  _AppointmentsSegment _segment = _AppointmentsSegment.upcoming;

  List<Appointment> _filterForSegment(
      List<Appointment> all,
      _AppointmentsSegment segment,
      ) {
    return all.where((apt) {
      switch (segment) {
        case _AppointmentsSegment.upcoming:
          return apt.status == AppointmentStatus.requested ||
              apt.status == AppointmentStatus.approved ||
              apt.status == AppointmentStatus.confirmed;
        case _AppointmentsSegment.past:
          return apt.status == AppointmentStatus.completed ||
              apt.status == AppointmentStatus.noShow;
        case _AppointmentsSegment.cancelled:
          return apt.status == AppointmentStatus.cancelled ||
              apt.status == AppointmentStatus.expired;
      }
    }).toList();
  }

  String _formatPkr(num amount) => 'PKR ${amount.round()}';

  String _statusLabel(AppointmentStatus status) {
    switch (status) {
      case AppointmentStatus.requested:
        return 'Requested';
      case AppointmentStatus.approved:
        return 'Approved · Ready to pay';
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
        return (bg: AppColors.pendingBg, fg: AppColors.pendingText);
      case AppointmentStatus.approved:
      case AppointmentStatus.confirmed:
      case AppointmentStatus.completed:
        return (bg: AppColors.softTint, fg: AppColors.primary);
      case AppointmentStatus.cancelled:
      case AppointmentStatus.noShow:
      case AppointmentStatus.expired:
        return (bg: _dangerBg, fg: _dangerText);
    }
  }

  Future<void> _openPayNowSheet(Appointment appointment) async {
    final methods = [
      ('Debit / Credit Card', Icons.credit_card_rounded),
      ('JazzCash', Icons.account_balance_wallet_outlined),
      ('Easypaisa', Icons.phone_android_rounded),
      ('Bank Transfer', Icons.account_balance_outlined),
    ];
    int selectedIndex = 0;

    final confirmed = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        final textTheme = Theme.of(context).textTheme;
        return StatefulBuilder(
          builder: (context, setModalState) {
            return SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 22),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Text('Complete Payment · Demo', style: textTheme.headlineSmall),
                        const Spacer(),
                        IconButton(
                          onPressed: () => Navigator.of(context).pop(false),
                          icon: const Icon(Icons.close_rounded),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '${appointment.doctorName} ·${appointment.hospitalName}',
                      style: textTheme.bodyMedium?.copyWith(
                        color: AppColors.mutedText,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppColors.softTint,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('Consultation fee', style: textTheme.bodySmall),
                                const SizedBox(height: 2),
                                Text(
                                  '${appointment.dateIso} ·${appointment.timeSlotPkt} PKT',
                                  style: textTheme.labelLarge,
                                ),
                              ],
                            ),
                          ),
                          Text(
                            _formatPkr(appointment.feePkr),
                            style: textTheme.headlineSmall?.copyWith(
                              color: AppColors.primary,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text('Select payment method', style: textTheme.titleSmall),
                    const SizedBox(height: 8),
                    ...List.generate(methods.length, (index) {
                      final (label, icon) = methods[index];
                      final selected = index == selectedIndex;
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(12),
                          onTap: () => setModalState(() => selectedIndex = index),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 11,
                            ),
                            decoration: BoxDecoration(
                              color: selected
                                  ? AppColors.softTint
                                  : AppColors.surface,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: selected
                                    ? AppColors.primary
                                    : AppColors.border,
                                width: selected ? 1.5 : 1,
                              ),
                            ),
                            child: Row(
                              children: [
                                Icon(icon, size: 20, color: AppColors.primary),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    label,
                                    style: textTheme.labelLarge,
                                  ),
                                ),
                                Icon(
                                  selected
                                      ? Icons.check_circle_rounded
                                      : Icons.radio_button_unchecked_rounded,
                                  size: 20,
                                  color: selected
                                      ? AppColors.primary
                                      : AppColors.mutedText,
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    }),
                    const SizedBox(height: 6),
                    Text(
                      'Refund policy: Patient cancellations refund 75% (25% retained by admin). Doctor cancellations refund 100%. No-shows are non-refundable.',
                      style: textTheme.bodySmall,
                    ),
                    const SizedBox(height: 16),
                    ElevatedButton(
                      onPressed: () => Navigator.of(context).pop(true),
                      child: Text(
                        'Pay ${_formatPkr(appointment.feePkr)} · Confirm Visit',
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );

    if (confirmed == true && mounted) {
      final state = HomeCareScope.read(context);
      state.payForAppointment(appointment.id);
      final email = state.currentPatient?.email;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            email != null && email.isNotEmpty
                ? 'Payment confirmed! Reminder scheduled for $email.'
                : 'Payment confirmed! Your appointment is now booked.',
          ),
        ),
      );
    }
  }

  Future<void> _openCancelDialog(Appointment appointment) async {
    final refund75 = (appointment.feePkr * Appointment.patientCancelRefundRate)
        .round();
    final admin25 = (appointment.feePkr * Appointment.adminCancelRetentionRate)
        .round();

    final shouldCancel = await showDialog<bool>(
      context: context,
      builder: (context) {
        final textTheme = Theme.of(context).textTheme;
        return AlertDialog(
          backgroundColor: AppColors.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: const Text('Cancel appointment?'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${appointment.doctorName} ·${appointment.hospitalName}',
                style: textTheme.titleSmall,
              ),
              const SizedBox(height: 4),
              Text(
                '${appointment.dateIso} ·${appointment.timeSlotPkt} PKT',
                style: textTheme.bodySmall,
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: appointment.paid ? _dangerBg : AppColors.softTint,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.border),
                ),
                child: Text(
                  appointment.paid
                      ? 'Because this visit is already paid (${_formatPkr(appointment.feePkr)}), cancelling as a patient refunds 75% (PKR $refund75) to you and retains 25% (PKR$admin25) for the administrator.\n\n(Doctor cancellations refund 100%; patient no-shows are non-refundable.)'
                      : 'No payment has been collected yet, so cancelling this request is completely free.',
                  style: textTheme.bodySmall?.copyWith(color: AppColors.ink),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text(
                'Keep visit',
                style: TextStyle(color: AppColors.mutedText),
              ),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: _dangerText,
                minimumSize: const Size(0, 42),
              ),
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('Confirm cancel'),
            ),
          ],
        );
      },
    );

    if (shouldCancel == true && mounted) {
      HomeCareScope.read(context).cancelAppointment(
        appointment.id,
        by: CancelledBy.patient,
      );
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            appointment.paid
                ? 'Appointment cancelled. 75% refund (PKR $refund75) recorded.'
                : 'Appointment request cancelled.',
          ),
        ),
      );
    }
  }

  void _openDetailsSheet(Appointment appointment) {
    final badge = _statusColors(appointment.status);

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        final textTheme = Theme.of(context).textTheme;
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Text('Appointment Details', style: textTheme.headlineSmall),
                    const Spacer(),
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(),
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
                      _statusLabel(appointment.status),
                      style: TextStyle(
                        color: badge.fg,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                _DetailRow(
                  label: 'Doctor',
                  value:
                  '${appointment.doctorName}\n${appointment.doctorTitle}',
                ),
                _DetailRow(
                  label: 'Hospital',
                  value:
                  '${appointment.hospitalName}\n${appointment.address}',
                ),
                _DetailRow(
                  label: 'Schedule',
                  value: '${appointment.dateIso} ·${appointment.timeSlotPkt} PKT',
                ),
                _DetailRow(
                  label: 'Clinic Fee',
                  value: _formatPkr(appointment.feePkr),
                ),
                _DetailRow(
                  label: 'Payment',
                  value: appointment.paid
                      ? 'Paid (${_formatPkr(appointment.feePkr)})'
                      : appointment.status == AppointmentStatus.approved
                      ? 'Approved · Awaiting payment'
                      : 'Not required yet',
                ),
                if (appointment.visitReason != null)
                  _DetailRow(
                    label: 'Visit Reason',
                    value: appointment.visitReason!,
                  ),
                if (appointment.status == AppointmentStatus.cancelled &&
                    appointment.paid) ...[
                  const Divider(height: 20),
                  _DetailRow(
                    label: 'Patient Refund',
                    value: _formatPkr(appointment.patientRefundPkr),
                  ),
                  if (appointment.adminRetainedPkr > 0)
                    _DetailRow(
                      label: 'Admin Retained (25%)',
                      value: _formatPkr(appointment.adminRetainedPkr),
                    ),
                ],
                const SizedBox(height: 12),
                OutlinedButton(
                  onPressed: () => Navigator.of(context).pop(),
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

    final upcomingList = _filterForSegment(
      state.appointments,
      _AppointmentsSegment.upcoming,
    );
    final pastList = _filterForSegment(
      state.appointments,
      _AppointmentsSegment.past,
    );
    final cancelledList = _filterForSegment(
      state.appointments,
      _AppointmentsSegment.cancelled,
    );

    final activeList = switch (_segment) {
      _AppointmentsSegment.upcoming => upcomingList,
      _AppointmentsSegment.past => pastList,
      _AppointmentsSegment.cancelled => cancelledList,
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
                Text('My Appointments', style: textTheme.headlineMedium),
                const SizedBox(height: 4),
                Text(
                  'Track requests, pay after doctor approval, and manage visits.',
                  style: textTheme.bodySmall,
                ),
                const SizedBox(height: 14),

                // Upcoming · Past · Cancelled segmented bar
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
                        child: _TabPill(
                          label: 'Upcoming (${upcomingList.length})',
                          selected: _segment == _AppointmentsSegment.upcoming,
                          onTap: () => setState(
                                () => _segment = _AppointmentsSegment.upcoming,
                          ),
                        ),
                      ),
                      Expanded(
                        child: _TabPill(
                          label: 'Past (${pastList.length})',
                          selected: _segment == _AppointmentsSegment.past,
                          onTap: () => setState(
                                () => _segment = _AppointmentsSegment.past,
                          ),
                        ),
                      ),
                      Expanded(
                        child: _TabPill(
                          label: 'Cancelled (${cancelledList.length})',
                          selected: _segment == _AppointmentsSegment.cancelled,
                          onTap: () => setState(
                                () => _segment = _AppointmentsSegment.cancelled,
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
            child: activeList.isEmpty
                ? Center(
              child: Padding(
                padding: const EdgeInsets.all(28),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 62,
                      height: 62,
                      decoration: BoxDecoration(
                        color: AppColors.softTint,
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: const Icon(
                        Icons.calendar_today_rounded,
                        color: AppColors.primary,
                        size: 28,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      _segment == _AppointmentsSegment.upcoming
                          ? 'No upcoming appointments'
                          : _segment == _AppointmentsSegment.past
                          ? 'No past visits yet'
                          : 'No cancelled requests',
                      style: textTheme.headlineSmall,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      _segment == _AppointmentsSegment.upcoming
                          ? 'Search PMDC-verified doctors across Pakistan and request an in-person clinic visit.'
                          : 'Completed or cancelled clinic visits will appear here for your records.',
                      style: textTheme.bodyMedium?.copyWith(
                        color: AppColors.mutedText,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    if (_segment == _AppointmentsSegment.upcoming) ...[
                      const SizedBox(height: 18),
                      ElevatedButton(
                        onPressed: widget.onFindDoctor,
                        child: const Text('Find a Doctor'),
                      ),
                    ],
                  ],
                ),
              ),
            )
                : ListView.separated(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
              itemCount: activeList.length,
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final apt = activeList[index];
                final badge = _statusColors(apt.status);
                final canCancel =
                    apt.status == AppointmentStatus.requested ||
                        apt.status == AppointmentStatus.approved ||
                        apt.status == AppointmentStatus.confirmed;
                final canPay = apt.status == AppointmentStatus.approved;

                return Card(
                  child: Padding(
                    padding: const EdgeInsets.all(15),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Top row: status badge + clinic fee
                        Row(
                          children: [
                            Container(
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
                            const Spacer(),
                            Text(
                              _formatPkr(apt.feePkr),
                              style: textTheme.titleSmall?.copyWith(
                                color: AppColors.primary,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),

                        // Doctor & clinic info
                        Text(
                          apt.doctorName,
                          style: textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${apt.doctorTitle} ·${apt.doctorQualification}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.bodySmall,
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            const Icon(
                              Icons.local_hospital_outlined,
                              size: 15,
                              color: AppColors.primary,
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                '${apt.hospitalName},${apt.city}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: textTheme.bodySmall?.copyWith(
                                  color: AppColors.ink,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            const Icon(
                              Icons.schedule_rounded,
                              size: 15,
                              color: AppColors.primary,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              '${apt.dateIso} ·${apt.timeSlotPkt} PKT',
                              style: textTheme.bodySmall?.copyWith(
                                color: AppColors.ink,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),

                        // Contextual payment / expiry / refund banner
                        const SizedBox(height: 10),
                        if (apt.status == AppointmentStatus.requested)
                          _InfoBanner(
                            bg: AppColors.pendingBg,
                            fg: AppColors.pendingText,
                            icon: Icons.hourglass_top_rounded,
                            text:
                            'Payment: Not required yet · Auto-expires in 24h if doctor does not respond.',
                          )
                        else if (apt.status == AppointmentStatus.approved)
                          const _InfoBanner(
                            bg: AppColors.softTint,
                            fg: AppColors.primary,
                            icon: Icons.verified_outlined,
                            text:
                            'Doctor approved! Complete payment below to lock in your clinic slot.',
                          )
                        else if (apt.status ==
                              AppointmentStatus.confirmed)
                            const _InfoBanner(
                              bg: AppColors.softTint,
                              fg: AppColors.primary,
                              icon: Icons.mark_email_read_outlined,
                              text:
                              'Paid & confirmed · Email reminder scheduled before your visit.',
                            )
                          else if (apt.status ==
                                AppointmentStatus.cancelled)
                              _InfoBanner(
                                bg: _dangerBg,
                                fg: _dangerText,
                                icon: Icons.info_outline_rounded,
                                text: apt.paid
                                    ? apt.cancelledBy == CancelledBy.doctor
                                    ? 'Cancelled by doctor · 100% refund (${_formatPkr(apt.patientRefundPkr)}).'
                                    : 'Cancelled by patient · 75% refund (${_formatPkr(apt.patientRefundPkr)}), 25% admin fee.'
                                    : 'Cancelled before payment · No charge taken.',
                              ),

                        if (apt.visitReason != null) ...[
                          const SizedBox(height: 8),
                          Text(
                            'Reason: ${apt.visitReason}',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: textTheme.bodySmall,
                          ),
                        ],

                        const SizedBox(height: 12),
                        const Divider(),
                        const SizedBox(height: 10),

                        // Actions row (Pay Now only on Approved, Cancel on Upcoming, Details always)
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            if (canPay)
                              ElevatedButton(
                                style: ElevatedButton.styleFrom(
                                  minimumSize: const Size(0, 40),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 8,
                                  ),
                                ),
                                onPressed: () => _openPayNowSheet(apt),
                                child: const Text('Pay Now · Demo'),
                              ),
                            OutlinedButton(
                              style: OutlinedButton.styleFrom(
                                minimumSize: const Size(0, 40),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 8,
                                ),
                              ),
                              onPressed: () => _openDetailsSheet(apt),
                              child: const Text('View Details'),
                            ),
                            if (canCancel)
                              TextButton(
                                style: TextButton.styleFrom(
                                  minimumSize: const Size(0, 40),
                                  foregroundColor: _dangerText,
                                ),
                                onPressed: () => _openCancelDialog(apt),
                                child: const Text(
                                  'Cancel Appointment',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                          ],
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

class _TabPill extends StatelessWidget {
  const _TabPill({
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
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? AppColors.primary : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: selected ? Colors.white : AppColors.ink,
            fontSize: 12,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}

class _InfoBanner extends StatelessWidget {
  const _InfoBanner({
    required this.bg,
    required this.fg,
    required this.icon,
    required this.text,
  });

  final Color bg;
  final Color fg;
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 15, color: fg),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                color: fg,
                fontSize: 12,
                fontWeight: FontWeight.w600,
                height: 1.3,
              ),
            ),
          ),
        ],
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