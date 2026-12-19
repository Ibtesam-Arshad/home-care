import 'package:material_ui/material_ui.dart';

import '../../app/app_state.dart';
import '../../app/theme/app_colors.dart';
import '../../core/constants/pakistan_cities.dart';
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
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  String _initials(String name) {
    final parts = name
        .replaceAll(RegExp(r'^Dr\.?\s*', caseSensitive: false), '')
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.isEmpty) return 'HC';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return '${parts.first[0]}${parts[1][0]}'.toUpperCase();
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
                            style: Theme.of(context).textTheme.bodyMedium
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
                              onTap: () => Navigator.of(context).pop(city),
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

  void _openNotificationsSheet(HomeCareState state) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        final textTheme = Theme.of(context).textTheme;
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Text('Notifications', style: textTheme.headlineSmall),
                    const Spacer(),
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                if (state.notifications.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 20),
                    child: Text(
                      'No notifications yet.',
                      style: textTheme.bodyMedium?.copyWith(
                        color: AppColors.mutedText,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  )
                else
                  ...state.notifications.take(5).map(
                        (item) => Container(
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
                              item,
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
    final patient = state.currentPatient;
    final firstName = patient?.firstName ?? 'Patient';
    final city = state.selectedCity;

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
                  children: [
                    IconButton(
                      tooltip: 'Notifications',
                      onPressed: () => _openNotificationsSheet(state),
                      style: IconButton.styleFrom(
                        backgroundColor: AppColors.surface,
                        side: const BorderSide(color: AppColors.border),
                      ),
                      icon: const Icon(
                        Icons.notifications_none_rounded,
                        color: AppColors.ink,
                      ),
                    ),
                    if (state.notifications.isNotEmpty)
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
                const SizedBox(width: 8),
                InkWell(
                  onTap: widget.onOpenProfile,
                  borderRadius: BorderRadius.circular(999),
                  child: Container(
                    width: 40,
                    height: 40,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: AppColors.softTint,
                      shape: BoxShape.circle,
                      border: Border.all(color: AppColors.primary, width: 1.4),
                    ),
                    child: Text(
                      _initials(patient?.name ?? firstName),
                      style: const TextStyle(
                        color: AppColors.primary,
                        fontWeight: FontWeight.w800,
                        fontSize: 13,
                      ),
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
                  onPressed: () => widget.onOpenSearch(),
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
                  initials: _initials(doctor.name),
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
    required this.initials,
    required this.isSaved,
    required this.onToggleSave,
    required this.onViewProfile,
  });

  final DoctorProfile doctor;
  final String initials;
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
                // Doctor portrait initials + bottom-right verified shield badge
                SizedBox(
                  width: 58,
                  height: 58,
                  child: Stack(
                    children: [
                      Container(
                        width: 56,
                        height: 56,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: AppColors.softTint,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Text(
                          initials,
                          style: textTheme.titleMedium?.copyWith(
                            color: AppColors.primary,
                            fontWeight: FontWeight.w800,
                          ),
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