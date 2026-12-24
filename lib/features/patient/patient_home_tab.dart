import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../app/app_state.dart';
import '../../app/theme/app_colors.dart';
import '../../core/constants/pakistan_cities.dart';
import '../../core/widgets/profile_photo_avatar.dart';
import '../../shared/models/home_care_models.dart';

class PatientHomeTab extends StatefulWidget {
  const PatientHomeTab({
    super.key,
    required this.onOpenSearch,
    required this.onOpenProfile,
    required this.onOpenDoctor,
  });

  final void Function({String? query, String? specialty}) onOpenSearch;
  final VoidCallback onOpenProfile;
  final void Function(DoctorProfile doctor) onOpenDoctor;

  @override
  State<PatientHomeTab> createState() => _PatientHomeTabState();
}

class _PatientHomeTabState extends State<PatientHomeTab> {
  final _searchController = TextEditingController();

  String? _loadedPrefsPatientId;
  Set<String> _readNotificationKeys = <String>{};
  Set<String> _deletedNotificationKeys = <String>{};

  static const List<_SpecialtyItem> _specialties = [
    _SpecialtyItem(
      name: 'Cardiology',
      icon: Icons.favorite_rounded,
      iconColor: Color(0xFFB47E73),
      bgColor: Color(0xFFF7EEEA),
    ),
    _SpecialtyItem(
      name: 'Dermatology',
      icon: Icons.spa_rounded,
      iconColor: Color(0xFFB19C6E),
      bgColor: Color(0xFFF7F3E7),
    ),
    _SpecialtyItem(
      name: 'Neurology',
      icon: Icons.psychology_rounded,
      iconColor: Color(0xFF9D8CB1),
      bgColor: Color(0xFFF1EDF6),
    ),
    _SpecialtyItem(
      name: 'Pediatrics',
      icon: Icons.child_care_rounded,
      iconColor: Color(0xFF7A9CAC),
      bgColor: Color(0xFFEAF1F4),
    ),
    _SpecialtyItem(
      name: 'Dentistry',
      icon: Icons.medical_services_rounded,
      iconColor: Color(0xFF6E9E91),
      bgColor: Color(0xFFEAF3EF),
    ),
    _SpecialtyItem(
      name: 'General Physician',
      icon: Icons.health_and_safety_rounded,
      iconColor: Color(0xFF859C6C),
      bgColor: Color(0xFFEFF3E7),
    ),
  ];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final patientId = HomeCareScope.of(context).currentPatient?.id ?? 'guest';
    _ensurePrefsLoaded(patientId);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  // ---- Read & deleted notification state persisted per patient ----

  String _readPrefsKey(String patientId) =>
      'hc_read_notifications_$patientId';

  String _deletedPrefsKey(String patientId) =>
      'hc_deleted_notifications_$patientId';

  String _notificationKey(String message) => message.trim();

  Future<void> _ensurePrefsLoaded(String patientId) async {
    if (_loadedPrefsPatientId == patientId) return;
    _loadedPrefsPatientId = patientId;

    final prefs = await SharedPreferences.getInstance();
    final savedRead =
        prefs.getStringList(_readPrefsKey(patientId)) ?? const <String>[];
    final savedDeleted =
        prefs.getStringList(_deletedPrefsKey(patientId)) ?? const <String>[];
    if (!mounted || _loadedPrefsPatientId != patientId) return;

    setState(() {
      _readNotificationKeys = savedRead.toSet();
      _deletedNotificationKeys = savedDeleted.toSet();
    });
  }

  Future<void> _persistPrefs(String patientId) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(
      _readPrefsKey(patientId),
      _readNotificationKeys.toList(),
    );
    await prefs.setStringList(
      _deletedPrefsKey(patientId),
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
      String patientId, {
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
    _persistPrefs(patientId);
  }

  void _markAllNotificationsRead(
      List<String> notifications,
      String patientId,
      ) {
    if (!mounted) return;
    setState(() {
      for (final item in notifications) {
        _readNotificationKeys.add(_notificationKey(item));
      }
    });
    _persistPrefs(patientId);
  }

  void _deleteNotification(String message, String patientId) {
    if (!mounted) return;
    final key = _notificationKey(message);
    setState(() {
      _deletedNotificationKeys.add(key);
      _readNotificationKeys.remove(key);
    });
    _persistPrefs(patientId);
  }

  void _clearAllNotifications(
      List<String> notifications,
      String patientId,
      ) {
    if (!mounted) return;
    setState(() {
      for (final item in notifications) {
        final key = _notificationKey(item);
        _deletedNotificationKeys.add(key);
        _readNotificationKeys.remove(key);
      }
    });
    _persistPrefs(patientId);
  }

  // ---- All Specialties list (built-in + any extra from backend doctors) ----

  List<_SpecialtyItem> _allSpecialties(List<DoctorProfile> doctors) {
    final known = _specialties.map((s) => s.name.toLowerCase()).toSet();
    final extras = <String>{};
    for (final doctor in doctors) {
      final spec = doctor.specialty.trim();
      if (spec.isNotEmpty && !known.contains(spec.toLowerCase())) {
        extras.add(spec);
      }
    }
    final sortedExtras = extras.toList()..sort();
    return [
      ..._specialties,
      ...sortedExtras.map(
            (name) => _SpecialtyItem(
          name: name,
          icon: Icons.local_hospital_rounded,
          iconColor: AppColors.primary,
          bgColor: AppColors.softTint,
        ),
      ),
    ];
  }

  Future<void> _openAllSpecialtiesSheet(HomeCareState state) async {
    String query = '';
    final allItems = _allSpecialties(state.doctors);

    final picked = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (modalContext, setModalState) {
            final q = query.trim().toLowerCase();
            final filtered = allItems
                .where((s) => q.isEmpty || s.name.toLowerCase().contains(q))
                .toList();

            return SafeArea(
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  20,
                  16,
                  20,
                  MediaQuery.of(modalContext).viewInsets.bottom + 16,
                ),
                child: SizedBox(
                  height: 440,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Text(
                            'All Specialties (${allItems.length})',
                            style: Theme.of(modalContext)
                                .textTheme
                                .headlineSmall,
                          ),
                          const Spacer(),
                          IconButton(
                            onPressed: () => Navigator.of(sheetContext).pop(),
                            icon: const Icon(Icons.close_rounded),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        decoration: const InputDecoration(
                          hintText: 'Search specialties...',
                          prefixIcon: Icon(Icons.search_rounded),
                        ),
                        onChanged: (value) {
                          setModalState(() => query = value);
                        },
                      ),
                      const SizedBox(height: 12),
                      Expanded(
                        child: filtered.isEmpty
                            ? Center(
                          child: Text(
                            'No matching specialties found.',
                            style: Theme.of(modalContext)
                                .textTheme
                                .bodyMedium
                                ?.copyWith(color: AppColors.mutedText),
                          ),
                        )
                            : ListView.separated(
                          itemCount: filtered.length,
                          separatorBuilder: (_, _) => const Divider(),
                          itemBuilder: (_, index) {
                            final item = filtered[index];
                            final count = state.doctors
                                .where(
                                  (d) =>
                              d.specialty.toLowerCase() ==
                                  item.name.toLowerCase(),
                            )
                                .length;
                            final countLabel = count == 0
                                ? 'No doctors available yet'
                                : count == 1
                                ? '1 verified doctor'
                                : '$count verified doctors';

                            return ListTile(
                              contentPadding: EdgeInsets.zero,
                              leading: Container(
                                width: 42,
                                height: 42,
                                decoration: BoxDecoration(
                                  color: item.bgColor,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Icon(
                                  item.icon,
                                  color: item.iconColor,
                                  size: 22,
                                ),
                              ),
                              title: Text(
                                item.name,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.ink,
                                ),
                              ),
                              subtitle: Text(
                                countLabel,
                                style: Theme.of(modalContext)
                                    .textTheme
                                    .bodySmall,
                              ),
                              trailing: const Icon(
                                Icons.chevron_right_rounded,
                                color: AppColors.mutedText,
                              ),
                              onTap: () => Navigator.of(sheetContext)
                                  .pop(item.name),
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
      widget.onOpenSearch(specialty: picked);
    }
  }

  Future<void> _openCityPicker(HomeCareState state) async {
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
                            style: Theme.of(context)
                                .textTheme
                                .bodyMedium
                                ?.copyWith(color: AppColors.mutedText),
                          ),
                        )
                            : ListView.separated(
                          itemCount: results.length,
                          separatorBuilder: (_, _) => const Divider(),
                          itemBuilder: (context, index) {
                            final city = results[index];
                            final isSelected = city == state.selectedCity;
                            return ListTile(
                              contentPadding: EdgeInsets.zero,
                              title: Text(city),
                              trailing: isSelected
                                  ? const Icon(
                                Icons.check_circle_rounded,
                                color: AppColors.primary,
                              )
                                  : null,
                              onTap: () =>
                                  Navigator.of(context).pop(city),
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
      HomeCareScope.read(context).setSelectedCity(picked);
    }
  }

  Future<void> _openNotificationDetail(
      BuildContext parentContext,
      String message,
      String patientId,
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
      _setNotificationRead(message, patientId, read: false);
    } else if (action == 'delete') {
      _deleteNotification(message, patientId);
    }
  }

  void _openNotificationsSheet(HomeCareState state, String patientId) {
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
            _visibleNotifications(state.notifications);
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
                              'Notifications',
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
                                    patientId,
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
                                    patientId,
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
                              final item = visibleNotifications[index];
                              final isRead = _isNotificationRead(item);

                              return Material(
                                color: isRead
                                    ? AppColors.surface
                                    : AppColors.softTint,
                                borderRadius: BorderRadius.circular(12),
                                child: InkWell(
                                  borderRadius: BorderRadius.circular(12),
                                  onTap: () async {
                                    _setNotificationRead(
                                      item,
                                      patientId,
                                      read: true,
                                    );
                                    setModalState(() {});
                                    await _openNotificationDetail(
                                      sheetContext,
                                      item,
                                      patientId,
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
                                            item,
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
                                            _deleteNotification(
                                              item,
                                              patientId,
                                            );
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
    final patient = state.currentPatient;
    final patientId = patient?.id ?? 'guest';
    final firstName = patient?.firstName ?? 'Patient';
    final city = state.selectedCity;

    final visibleNotifications = _visibleNotifications(state.notifications);
    final unreadCount = visibleNotifications
        .where((n) => !_isNotificationRead(n))
        .length;

    // Show doctors in selected city first, then other cities
    final sortedDoctors = [...state.doctors]
      ..sort((a, b) {
        final aMatch = a.city.toLowerCase() == city.toLowerCase() ? 0 : 1;
        final bMatch = b.city.toLowerCase() == city.toLowerCase() ? 0 : 1;
        if (aMatch != bMatch) return aMatch.compareTo(bMatch);
        return b.rating.compareTo(a.rating);
      });

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Top bar: brand + notifications bell + profile avatar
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
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    IconButton(
                      tooltip: 'Notifications',
                      onPressed: () =>
                          _openNotificationsSheet(state, patientId),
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
                const SizedBox(width: 8),
                InkWell(
                  onTap: widget.onOpenProfile,
                  borderRadius: BorderRadius.circular(999),
                  child: Container(
                    padding: const EdgeInsets.all(1.5),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: AppColors.primary, width: 1.4),
                    ),
                    child: ProfilePhotoAvatar(
                      name: patient?.name ?? firstName,
                      photoUrl: patient?.photoUrl,
                      radius: 19,
                      editable: false,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),

            // Greeting + live searchable 40-city selector
            Text(
              'Hello, $firstName.',
              style: textTheme.headlineLarge?.copyWith(fontSize: 26),
            ),
            const SizedBox(height: 6),
            InkWell(
              onTap: () => _openCityPicker(state),
              borderRadius: BorderRadius.circular(10),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.location_on_rounded,
                      size: 16,
                      color: AppColors.primary,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      'YOUR LOCATION: ',
                      style: textTheme.labelMedium?.copyWith(
                        letterSpacing: 0.4,
                      ),
                    ),
                    Flexible(
                      child: Text(
                        '$city, Pakistan',
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.labelLarge?.copyWith(
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                    const SizedBox(width: 2),
                    const Icon(
                      Icons.keyboard_arrow_down_rounded,
                      size: 18,
                      color: AppColors.primary,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),

            // Search bar + filter button
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _searchController,
                    textInputAction: TextInputAction.search,
                    decoration: const InputDecoration(
                      hintText: 'Search doctor, specialty, or hospital...',
                      prefixIcon: Icon(Icons.search_rounded),
                    ),
                    onSubmitted: (value) {
                      widget.onOpenSearch(query: value.trim());
                    },
                  ),
                ),
                const SizedBox(width: 10),
                SizedBox(
                  height: 50,
                  width: 50,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      padding: EdgeInsets.zero,
                    ),
                    onPressed: () {
                      widget.onOpenSearch(query: _searchController.text.trim());
                    },
                    child: const Icon(Icons.tune_rounded, size: 22),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),

            // Hero banner with overlapping "Expert care, verified." card
            SizedBox(
              height: 176,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Container(
                    width: double.infinity,
                    height: 152,
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(18),
                      gradient: const LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [AppColors.primary, AppColors.ink],
                      ),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.16),
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: const Text(
                                  'IN-PERSON CLINIC VISITS',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 0.5,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 10),
                              Text(
                                'Pay only after your\ndoctor approves.',
                                style: textTheme.headlineSmall?.copyWith(
                                  color: Colors.white,
                                  height: 1.22,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          width: 56,
                          height: 56,
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.15),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.verified_user_rounded,
                            color: Colors.white,
                            size: 28,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Positioned(
                    left: 14,
                    right: 14,
                    bottom: 0,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: AppColors.border),
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.ink.withValues(alpha: 0.08),
                            blurRadius: 12,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.verified_rounded,
                            color: AppColors.primary,
                            size: 18,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text.rich(
                              TextSpan(
                                text: 'Expert care, verified. ',
                                style: textTheme.labelLarge?.copyWith(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                ),
                                children: [
                                  TextSpan(
                                    text: 'Your peace of mind comes first.',
                                    style: textTheme.bodySmall?.copyWith(
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 22),

            // 6 Specialty tiles (3x2 grid, minimum 12sp labels)
            Row(
              children: [
                Text('Browse by specialty', style: textTheme.headlineSmall),
                const Spacer(),
                TextButton(
                  onPressed: () => _openAllSpecialtiesSheet(state),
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
            const SizedBox(height: 8),
            GridView.builder(
              itemCount: _specialties.length,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                crossAxisSpacing: 10,
                mainAxisSpacing: 10,
                mainAxisExtent: 102,
              ),
              itemBuilder: (context, index) {
                final item = _specialties[index];
                return Material(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(14),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: () => widget.onOpenSearch(specialty: item.name),
                    child: Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color: item.bgColor,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Icon(
                              item.icon,
                              color: item.iconColor,
                              size: 22,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            item.name,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: AppColors.ink,
                              height: 1.15,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: 22),

            // Featured doctors section
            Row(
              children: [
                Text('Featured doctors', style: textTheme.headlineSmall),
                const Spacer(),
                TextButton(
                  onPressed: () => widget.onOpenSearch(),
                  child: const Text(
                    'View all',
                    style: TextStyle(
                      color: AppColors.primary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),

            ...sortedDoctors.take(4).map((doctor) {
              final isSaved = state.isDoctorSaved(doctor.id);
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _FeaturedDoctorCard(
                  doctor: doctor,
                  isSaved: isSaved,
                  onToggleSave: () =>
                      HomeCareScope.read(context).toggleSavedDoctor(doctor.id),
                  onViewProfile: () => widget.onOpenDoctor(doctor),
                ),
              );
            }),

            // Prototype disclaimer
            const SizedBox(height: 6),
            Text(
              'Demo preview: PMDC-verified doctors shown above use sample schedules and PKR fees.',
              textAlign: TextAlign.center,
              style: textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}

class _SpecialtyItem {
  const _SpecialtyItem({
    required this.name,
    required this.icon,
    required this.iconColor,
    required this.bgColor,
  });

  final String name;
  final IconData icon;
  final Color iconColor;
  final Color bgColor;
}

class _FeaturedDoctorCard extends StatelessWidget {
  const _FeaturedDoctorCard({
    required this.doctor,
    required this.isSaved,
    required this.onToggleSave,
    required this.onViewProfile,
  });

  final DoctorProfile doctor;
  final bool isSaved;
  final VoidCallback onToggleSave;
  final VoidCallback onViewProfile;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Doctor portrait + bottom-right verified shield badge
                SizedBox(
                  width: 58,
                  height: 58,
                  child: Stack(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(1),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: AppColors.border),
                        ),
                        child: ProfilePhotoAvatar(
                          name: doctor.name,
                          photoUrl: doctor.photoUrl,
                          radius: 27,
                          editable: false,
                        ),
                      ),
                      Positioned(
                        right: 0,
                        bottom: 0,
                        child: Container(
                          width: 20,
                          height: 20,
                          decoration: BoxDecoration(
                            color: AppColors.primary,
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 1.5),
                          ),
                          child: const Icon(
                            Icons.verified_user_rounded,
                            color: Colors.white,
                            size: 11,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        doctor.name,
                        style: textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${doctor.specialty} · ${doctor.qualification}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.bodySmall,
                      ),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 10,
                        runSpacing: 4,
                        children: [
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.star_rounded,
                                size: 15,
                                color: Color(0xFFC5A668),
                              ),
                              const SizedBox(width: 3),
                              Text(
                                '${doctor.rating} (${doctor.reviewCount})',
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.ink,
                                ),
                              ),
                            ],
                          ),
                          Text(
                            '${doctor.experienceYears} yrs exp · ${doctor.city}',
                            style: textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: isSaved ? 'Remove from saved' : 'Save doctor',
                  onPressed: onToggleSave,
                  icon: Icon(
                    isSaved
                        ? Icons.favorite_rounded
                        : Icons.favorite_border_rounded,
                    color: isSaved ? AppColors.formError : AppColors.mutedText,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            const Divider(),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'PKR ${doctor.baseFeePkr}',
                        style: textTheme.titleMedium?.copyWith(
                          color: AppColors.primary,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        doctor.availabilityLabel,
                        style: textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    minimumSize: const Size(0, 40),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
                    ),
                  ),
                  onPressed: onViewProfile,
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text('View profile'),
                      SizedBox(width: 6),
                      Icon(Icons.arrow_forward_rounded, size: 16),
                    ],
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