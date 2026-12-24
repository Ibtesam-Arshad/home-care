import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../app/app_state.dart';
import '../../app/theme/app_colors.dart';
import '../../shared/models/home_care_models.dart';

class DoctorDashboardTab extends StatefulWidget {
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

  @override
  State<DoctorDashboardTab> createState() => _DoctorDashboardTabState();
}

class _DoctorDashboardTabState extends State<DoctorDashboardTab> {
  String? _loadedPrefsDoctorId;
  Set<String> _readNotificationKeys = <String>{};
  Set<String> _deletedNotificationKeys = <String>{};

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final state = HomeCareScope.of(context);
    final doctorId = state.currentDoctor?.id ??
        (state.doctors.isNotEmpty ? state.doctors.first.id : 'guest');
    _ensurePrefsLoaded(doctorId);
  }

  // ---- Read & deleted notification state persisted per doctor ----

  String _readPrefsKey(String doctorId) =>
      'hc_doctor_read_notifications_$doctorId';

  String _deletedPrefsKey(String doctorId) =>
      'hc_doctor_deleted_notifications_$doctorId';

  String _notificationKey(String message) => message.trim();

  Future<void> _ensurePrefsLoaded(String doctorId) async {
    if (_loadedPrefsDoctorId == doctorId) return;
    _loadedPrefsDoctorId = doctorId;

    final prefs = await SharedPreferences.getInstance();
    final savedRead =
        prefs.getStringList(_readPrefsKey(doctorId)) ?? const <String>[];
    final savedDeleted =
        prefs.getStringList(_deletedPrefsKey(doctorId)) ?? const <String>[];
    if (!mounted || _loadedPrefsDoctorId != doctorId) return;

    setState(() {
      _readNotificationKeys = savedRead.toSet();
      _deletedNotificationKeys = savedDeleted.toSet();
    });
  }

  Future<void> _persistPrefs(String doctorId) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(
      _readPrefsKey(doctorId),
      _readNotificationKeys.toList(),
    );
    await prefs.setStringList(
      _deletedPrefsKey(doctorId),
      _deletedNotificationKeys.toList(),
    );
  }

  List<String> _visibleNotifications(List<String> all) => all
      .where((n) => !_deletedNotificationKeys.contains(_notificationKey(n)))
      .toList();

  bool _isNotificationRead(String message) =>
      _readNotificationKeys.contains(_notificationKey(message));

  void _setNotificationRead(
      String message,
      String doctorId, {
        required bool read,
      }) {
    if (!mounted) return;
    final key = _notificationKey(message);
    setState(() {
      if (read) {
        _readNotificationKeys.add(key);
      } else {
        _readNotificationKeys.remove(key);
      }
    });
    _persistPrefs(doctorId);
  }

  void _markAllNotificationsRead(
      List<String> notifications,
      String doctorId,
      ) {
    if (!mounted) return;
    setState(() {
      for (final item in notifications) {
        _readNotificationKeys.add(_notificationKey(item));
      }
    });
    _persistPrefs(doctorId);
  }

  void _deleteNotification(String message, String doctorId) {
    if (!mounted) return;
    final key = _notificationKey(message);
    setState(() {
      _deletedNotificationKeys.add(key);
      _readNotificationKeys.remove(key);
    });
    _persistPrefs(doctorId);
  }

  void _clearAllNotifications(
      List<String> notifications,
      String doctorId,
      ) {
    if (!mounted) return;
    setState(() {
      for (final item in notifications) {
        final key = _notificationKey(item);
        _deletedNotificationKeys.add(key);
        _readNotificationKeys.remove(key);
      }
    });
    _persistPrefs(doctorId);
  }

  Future<void> _openNotificationDetail(
      BuildContext parentContext,
      String message,
      String doctorId,
      ) async {
    final action = await showDialog<String>(
      context: parentContext,
      builder: (dialogContext) {
        final textTheme = Theme.of(dialogContext).textTheme;
        return AlertDialog(
          backgroundColor: AppColors.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: Row(
            children: [
              const Icon(
                Icons.notifications_none_rounded,
                size: 20,
                color: AppColors.primary,
              ),
              const SizedBox(width: 8),
              const Expanded(child: Text('Notification')),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 3,
                ),
                decoration: BoxDecoration(
                  color: AppColors.softTint,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: AppColors.border),
                ),
                child: const Text(
                  'Read',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primary,
                  ),
                ),
              ),
            ],
          ),
          content: SingleChildScrollView(
            child: Text(
              message,
              style: textTheme.bodyMedium?.copyWith(
                color: AppColors.ink,
                height: 1.45,
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop('delete'),
              child: const Text(
                'Delete',
                style: TextStyle(color: AppColors.formError),
              ),
            ),
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop('unread'),
              child: const Text(
                'Mark as unread',
                style: TextStyle(color: AppColors.mutedText),
              ),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                minimumSize: const Size(0, 40),
              ),
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Close'),
            ),
          ],
        );
      },
    );

    if (action == 'unread') {
      _setNotificationRead(message, doctorId, read: false);
    } else if (action == 'delete') {
      _deleteNotification(message, doctorId);
    }
  }

  void _openDoctorNotifications(HomeCareState state, String doctorId) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (modalContext, setModalState) {
            final textTheme = Theme.of(modalContext).textTheme;
            final visibleNotifications =
            _visibleNotifications(state.doctorNotifications);
            final unreadCount = visibleNotifications
                .where((n) => !_isNotificationRead(n))
                .length;

            return SafeArea(
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxHeight: MediaQuery.of(modalContext).size.height * 0.72,
                ),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              'Doctor Notifications',
                              overflow: TextOverflow.ellipsis,
                              style: textTheme.headlineSmall,
                            ),
                          ),
                          if (unreadCount > 0) ...[
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.softTint,
                                borderRadius: BorderRadius.circular(999),
                                border: Border.all(color: AppColors.border),
                              ),
                              child: Text(
                                '$unreadCount unread',
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.primary,
                                ),
                              ),
                            ),
                          ],
                          const Spacer(),
                          IconButton(
                            onPressed: () => Navigator.of(sheetContext).pop(),
                            icon: const Icon(Icons.close_rounded),
                          ),
                        ],
                      ),
                      if (visibleNotifications.isNotEmpty) ...[
                        Text(
                          'Tap any notification to read full details.',
                          style: textTheme.bodySmall,
                        ),
                        const SizedBox(height: 6),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            if (unreadCount > 0)
                              TextButton(
                                style: TextButton.styleFrom(
                                  minimumSize: Size.zero,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 4,
                                  ),
                                ),
                                onPressed: () {
                                  _markAllNotificationsRead(
                                    visibleNotifications,
                                    doctorId,
                                  );
                                  setModalState(() {});
                                },
                                child: const Text(
                                  'Mark all read',
                                  style: TextStyle(
                                    color: AppColors.primary,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            TextButton(
                              style: TextButton.styleFrom(
                                minimumSize: Size.zero,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 4,
                                ),
                              ),
                              onPressed: () async {
                                final confirmed = await showDialog<bool>(
                                  context: sheetContext,
                                  builder: (confirmContext) => AlertDialog(
                                    backgroundColor: AppColors.surface,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(20),
                                    ),
                                    title: const Text('Clear all notifications?'),
                                    content: const Text(
                                      'This will remove all current notifications from your feed.',
                                    ),
                                    actions: [
                                      TextButton(
                                        onPressed: () =>
                                            Navigator.of(confirmContext)
                                                .pop(false),
                                        child: const Text('Cancel'),
                                      ),
                                      ElevatedButton(
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: AppColors.formError,
                                          minimumSize: const Size(0, 40),
                                        ),
                                        onPressed: () =>
                                            Navigator.of(confirmContext)
                                                .pop(true),
                                        child: const Text('Clear all'),
                                      ),
                                    ],
                                  ),
                                );
                                if (confirmed == true && sheetContext.mounted) {
                                  _clearAllNotifications(
                                    visibleNotifications,
                                    doctorId,
                                  );
                                  setModalState(() {});
                                }
                              },
                              child: const Text(
                                'Clear all',
                                style: TextStyle(
                                  color: AppColors.formError,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                      const SizedBox(height: 8),
                      if (visibleNotifications.isEmpty)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 28),
                          child: Text(
                            'No notifications yet.',
                            textAlign: TextAlign.center,
                            style: textTheme.bodyMedium?.copyWith(
                              color: AppColors.mutedText,
                            ),
                          ),
                        )
                      else
                        Flexible(
                          child: ListView.separated(
                            shrinkWrap: true,
                            itemCount: visibleNotifications.length,
                            separatorBuilder: (_, _) =>
                            const SizedBox(height: 8),
                            itemBuilder: (_, index) {
                              final note = visibleNotifications[index];
                              final isRead = _isNotificationRead(note);

                              return Material(
                                color: isRead
                                    ? AppColors.surface
                                    : AppColors.softTint,
                                borderRadius: BorderRadius.circular(12),
                                child: InkWell(
                                  borderRadius: BorderRadius.circular(12),
                                  onTap: () async {
                                    _setNotificationRead(
                                      note,
                                      doctorId,
                                      read: true,
                                    );
                                    setModalState(() {});
                                    await _openNotificationDetail(
                                      sheetContext,
                                      note,
                                      doctorId,
                                    );
                                    if (sheetContext.mounted) {
                                      setModalState(() {});
                                    }
                                  },
                                  child: Container(
                                    padding: const EdgeInsets.fromLTRB(
                                      12,
                                      10,
                                      6,
                                      10,
                                    ),
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(12),
                                      border: Border.all(
                                        color: isRead
                                            ? AppColors.border
                                            : AppColors.primary
                                            .withValues(alpha: 0.35),
                                      ),
                                    ),
                                    child: Row(
                                      crossAxisAlignment:
                                      CrossAxisAlignment.center,
                                      children: [
                                        Icon(
                                          isRead
                                              ? Icons.notifications_none_rounded
                                              : Icons
                                              .notifications_active_outlined,
                                          size: 18,
                                          color: isRead
                                              ? AppColors.mutedText
                                              : AppColors.primary,
                                        ),
                                        const SizedBox(width: 10),
                                        Expanded(
                                          child: Text(
                                            note,
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis,
                                            style: textTheme.bodySmall?.copyWith(
                                              color: isRead
                                                  ? AppColors.mutedText
                                                  : AppColors.ink,
                                              fontWeight: isRead
                                                  ? FontWeight.w400
                                                  : FontWeight.w600,
                                            ),
                                          ),
                                        ),
                                        if (!isRead)
                                          Container(
                                            margin: const EdgeInsets.only(
                                              left: 6,
                                            ),
                                            width: 8,
                                            height: 8,
                                            decoration: const BoxDecoration(
                                              color: AppColors.accent,
                                              shape: BoxShape.circle,
                                            ),
                                          ),
                                        IconButton(
                                          tooltip: 'Delete notification',
                                          visualDensity: VisualDensity.compact,
                                          onPressed: () {
                                            _deleteNotification(note, doctorId);
                                            setModalState(() {});
                                          },
                                          icon: const Icon(
                                            Icons.delete_outline_rounded,
                                            size: 18,
                                            color: AppColors.mutedText,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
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

    final visibleNotifications =
    _visibleNotifications(state.doctorNotifications);
    final unreadCount = visibleNotifications
        .where((n) => !_isNotificationRead(n))
        .length;

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Top bar: brand mark + booking status chip + notification bell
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
                  onTap: widget.onOpenProfile,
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
                  clipBehavior: Clip.none,
                  children: [
                    IconButton(
                      tooltip: 'Notifications',
                      onPressed: () =>
                          _openDoctorNotifications(state, doctor.id),
                      style: IconButton.styleFrom(
                        backgroundColor: AppColors.surface,
                        side: const BorderSide(color: AppColors.border),
                      ),
                      icon: const Icon(
                        Icons.notifications_none_rounded,
                        color: AppColors.ink,
                      ),
                    ),
                    if (unreadCount > 0)
                      Positioned(
                        right: 2,
                        top: 2,
                        child: IgnorePointer(
                          child: Container(
                            constraints: const BoxConstraints(
                              minWidth: 18,
                              minHeight: 18,
                            ),
                            padding: const EdgeInsets.symmetric(horizontal: 4),
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: AppColors.accent,
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(
                                color: AppColors.surface,
                                width: 1.5,
                              ),
                            ),
                            child: Text(
                              unreadCount > 9 ? '9+' : '$unreadCount',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                                height: 1,
                              ),
                            ),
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
                    onTap: widget.onOpenAppointments,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _KpiCard(
                    label: 'Upcoming',
                    value: '${upcomingVisits.length}',
                    sublabel: 'Clinic visits',
                    onTap: widget.onOpenAppointments,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _KpiCard(
                    label: 'Net Payout',
                    value: 'PKR ${payout.netPayoutPkr.round()}',
                    sublabel: 'After 5% fee',
                    highlight: true,
                    onTap: widget.onOpenEarnings,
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
                  onPressed: widget.onOpenAppointments,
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
                    onPressed: widget.onOpenAppointments,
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
                    onPressed: widget.onOpenSchedule,
                    icon: const Icon(Icons.local_hospital_outlined, size: 18),
                    label: const Text('Hospitals'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: widget.onOpenEarnings,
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