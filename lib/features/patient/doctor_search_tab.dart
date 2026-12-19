import 'package:material_ui/material_ui.dart';

import '../../app/app_state.dart';
import '../../app/theme/app_colors.dart';
import '../../core/constants/pakistan_cities.dart';
import '../../shared/models/home_care_models.dart';

enum _DoctorSort {
  recommended('Recommended'),
  highestRated('Highest rated'),
  lowestFee('Lowest fee'),
  mostExperienced('Most experienced');

  const _DoctorSort(this.label);
  final String label;
}

enum _FeeFilter {
  any('Any fee'),
  upTo2000('Up to PKR 2,000'),
  between2000And3000('PKR 2,001 – 3,000'),
  above3000('Above PKR 3,000');

  const _FeeFilter(this.label);
  final String label;
}

class DoctorSearchTab extends StatefulWidget {
  const DoctorSearchTab({
    super.key,
    required this.onOpenDoctor,
    this.initialQuery,
    this.initialSpecialty,
    this.filterTriggerToken = 0,
  });

  final void Function(DoctorProfile doctor) onOpenDoctor;
  final String? initialQuery;
  final String? initialSpecialty;
  final int filterTriggerToken;

  @override
  State<DoctorSearchTab> createState() => _DoctorSearchTabState();
}

class _DoctorSearchTabState extends State<DoctorSearchTab> {
  final _searchController = TextEditingController();

  String _query = '';
  String? _selectedSpecialty;
  String? _selectedCity;
  String? _selectedHospital;
  _FeeFilter _selectedFee = _FeeFilter.any;
  String? _selectedAvailability; // 'Today' or 'Tomorrow'
  _DoctorSort _sortBy = _DoctorSort.recommended;

  static const List<String> _specialties = [
    'Cardiology',
    'Dermatology',
    'Neurology',
    'Pediatrics',
    'Dentistry',
    'General Physician',
  ];

  @override
  void initState() {
    super.initState();
    _applyIncomingFilters();
  }

  @override
  void didUpdateWidget(covariant DoctorSearchTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.filterTriggerToken != oldWidget.filterTriggerToken) {
      _applyIncomingFilters();
    }
  }

  void _applyIncomingFilters() {
    final incomingQuery = widget.initialQuery?.trim() ?? '';
    _searchController.text = incomingQuery;
    _query = incomingQuery;
    _selectedSpecialty = widget.initialSpecialty;
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  bool get _hasActiveFilters =>
      _query.isNotEmpty ||
          _selectedSpecialty != null ||
          _selectedCity != null ||
          _selectedHospital != null ||
          _selectedFee != _FeeFilter.any ||
          _selectedAvailability != null;

  void _clearAllFilters() {
    setState(() {
      _searchController.clear();
      _query = '';
      _selectedSpecialty = null;
      _selectedCity = null;
      _selectedHospital = null;
      _selectedFee = _FeeFilter.any;
      _selectedAvailability = null;
    });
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

  List<DoctorProfile> _filterAndSort(List<DoctorProfile> allDoctors) {
    final q = _query.trim().toLowerCase();

    final filtered = allDoctors.where((doctor) {
      if (q.isNotEmpty) {
        final clinicMatch = doctor.clinics.any(
              (c) =>
          c.name.toLowerCase().contains(q) ||
              c.city.toLowerCase().contains(q),
        );
        final matchesText =
            doctor.name.toLowerCase().contains(q) ||
                doctor.specialty.toLowerCase().contains(q) ||
                doctor.title.toLowerCase().contains(q) ||
                doctor.qualification.toLowerCase().contains(q) ||
                doctor.city.toLowerCase().contains(q) ||
                clinicMatch;
        if (!matchesText) return false;
      }

      if (_selectedSpecialty != null &&
          doctor.specialty.toLowerCase() != _selectedSpecialty!.toLowerCase()) {
        return false;
      }

      if (_selectedCity != null &&
          doctor.city.toLowerCase() != _selectedCity!.toLowerCase()) {
        return false;
      }

      if (_selectedHospital != null) {
        final hasHospital = doctor.clinics.any(
              (c) => c.name.toLowerCase() == _selectedHospital!.toLowerCase(),
        );
        if (!hasHospital) return false;
      }

      switch (_selectedFee) {
        case _FeeFilter.any:
          break;
        case _FeeFilter.upTo2000:
          if (doctor.baseFeePkr > 2000) return false;
          break;
        case _FeeFilter.between2000And3000:
          if (doctor.baseFeePkr < 2001 || doctor.baseFeePkr > 3000) {
            return false;
          }
          break;
        case _FeeFilter.above3000:
          if (doctor.baseFeePkr <= 3000) return false;
          break;
      }

      if (_selectedAvailability != null) {
        final availLower = doctor.availabilityLabel.toLowerCase();
        if (!availLower.contains(_selectedAvailability!.toLowerCase())) {
          return false;
        }
      }

      return true;
    }).toList();

    switch (_sortBy) {
      case _DoctorSort.recommended:
        filtered.sort((a, b) => b.reviewCount.compareTo(a.reviewCount));
        break;
      case _DoctorSort.highestRated:
        filtered.sort((a, b) => b.rating.compareTo(a.rating));
        break;
      case _DoctorSort.lowestFee:
        filtered.sort((a, b) => a.baseFeePkr.compareTo(b.baseFeePkr));
        break;
      case _DoctorSort.mostExperienced:
        filtered.sort(
              (a, b) => b.experienceYears.compareTo(a.experienceYears),
        );
        break;
    }

    return filtered;
  }

  // ---- Individual Filter Dialogs (5 separate selectors) ----

  Future<void> _openSpecialtyDialog() async {
    final picked = await _showSimpleOptionDialog(
      title: 'Filter by Specialty',
      allLabel: 'All specialties',
      options: _specialties,
      currentValue: _selectedSpecialty,
    );
    if (picked != null && mounted) {
      setState(() => _selectedSpecialty = picked == '_ALL_' ? null : picked);
    }
  }

  Future<void> _openCityDialog() async {
    String cityQuery = '';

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
            final results = PakistanCities.search(cityQuery);
            return SafeArea(
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  20,
                  16,
                  20,
                  MediaQuery.of(context).viewInsets.bottom + 16,
                ),
                child: SizedBox(
                  height: 440,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'Filter by City',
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
                          setModalState(() => cityQuery = value);
                        },
                      ),
                      const SizedBox(height: 8),
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text(
                          'All cities in Pakistan',
                          style: TextStyle(fontWeight: FontWeight.w600),
                        ),
                        trailing: _selectedCity == null
                            ? const Icon(
                          Icons.check_circle_rounded,
                          color: AppColors.primary,
                        )
                            : null,
                        onTap: () => Navigator.of(context).pop('_ALL_'),
                      ),
                      const Divider(),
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
                            final isSelected = city == _selectedCity;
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
      setState(() => _selectedCity = picked == '_ALL_' ? null : picked);
    }
  }

  Future<void> _openHospitalDialog(List<DoctorProfile> doctors) async {
    final hospitals = <String>{
      for (final d in doctors)
        for (final c in d.clinics) c.name,
    }.toList()..sort();

    final picked = await _showSimpleOptionDialog(
      title: 'Filter by Hospital / Clinic',
      allLabel: 'All hospitals',
      options: hospitals,
      currentValue: _selectedHospital,
    );
    if (picked != null && mounted) {
      setState(() => _selectedHospital = picked == '_ALL_' ? null : picked);
    }
  }

  Future<void> _openFeeDialog() async {
    final picked = await showDialog<_FeeFilter>(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: AppColors.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: const Text('Filter by Fee Range'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: _FeeFilter.values.map((option) {
              final selected = option == _selectedFee;
              return ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(option.label),
                trailing: Icon(
                  selected
                      ? Icons.check_circle_rounded
                      : Icons.radio_button_unchecked_rounded,
                  color: selected ? AppColors.primary : AppColors.mutedText,
                ),
                onTap: () => Navigator.of(context).pop(option),
              );
            }).toList(),
          ),
        );
      },
    );

    if (picked != null && mounted) {
      setState(() => _selectedFee = picked);
    }
  }

  Future<void> _openAvailabilityDialog() async {
    final picked = await _showSimpleOptionDialog(
      title: 'Filter by Availability',
      allLabel: 'Anytime',
      options: const ['Today', 'Tomorrow'],
      currentValue: _selectedAvailability,
    );
    if (picked != null && mounted) {
      setState(() => _selectedAvailability = picked == '_ALL_' ? null : picked);
    }
  }

  Future<String?> _showSimpleOptionDialog({
    required String title,
    required String allLabel,
    required List<String> options,
    required String? currentValue,
  }) {
    return showDialog<String>(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: AppColors.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: Text(title),
          content: SizedBox(
            width: double.maxFinite,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(
                      allLabel,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    trailing: Icon(
                      currentValue == null
                          ? Icons.check_circle_rounded
                          : Icons.radio_button_unchecked_rounded,
                      color: currentValue == null
                          ? AppColors.primary
                          : AppColors.mutedText,
                    ),
                    onTap: () => Navigator.of(context).pop('_ALL_'),
                  ),
                  const Divider(),
                  ...options.map((opt) {
                    final selected = opt == currentValue;
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(opt),
                      trailing: Icon(
                        selected
                            ? Icons.check_circle_rounded
                            : Icons.radio_button_unchecked_rounded,
                        color: selected
                            ? AppColors.primary
                            : AppColors.mutedText,
                      ),
                      onTap: () => Navigator.of(context).pop(opt),
                    );
                  }),
                ],
              ),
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
    final results = _filterAndSort(state.doctors);

    return SafeArea(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header + Search input + 5 quick-filter pills
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('Find a Doctor', style: textTheme.headlineMedium),
                const SizedBox(height: 4),
                Text(
                  'Search PMDC-verified specialists across Pakistan',
                  style: textTheme.bodySmall,
                ),
                const SizedBox(height: 12),

                // Live search bar
                TextField(
                  controller: _searchController,
                  decoration: InputDecoration(
                    hintText: 'Doctor name, specialty, or hospital...',
                    prefixIcon: const Icon(Icons.search_rounded),
                    suffixIcon: _query.isNotEmpty
                        ? IconButton(
                      onPressed: () {
                        _searchController.clear();
                        setState(() => _query = '');
                      },
                      icon: const Icon(Icons.close_rounded, size: 18),
                    )
                        : null,
                  ),
                  onChanged: (value) => setState(() => _query = value),
                ),
                const SizedBox(height: 12),

                // 5 individual filter buttons (horizontally scrollable)
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _FilterPillButton(
                        label: _selectedSpecialty ?? 'Specialty',
                        active: _selectedSpecialty != null,
                        onTap: _openSpecialtyDialog,
                      ),
                      const SizedBox(width: 8),
                      _FilterPillButton(
                        label: _selectedCity ?? 'City',
                        active: _selectedCity != null,
                        onTap: _openCityDialog,
                      ),
                      const SizedBox(width: 8),
                      _FilterPillButton(
                        label: _selectedHospital != null
                            ? 'Hospital (1)'
                            : 'Hospital',
                        active: _selectedHospital != null,
                        onTap: () => _openHospitalDialog(state.doctors),
                      ),
                      const SizedBox(width: 8),
                      _FilterPillButton(
                        label: _selectedFee == _FeeFilter.any
                            ? 'Fee range'
                            : _selectedFee.label,
                        active: _selectedFee != _FeeFilter.any,
                        onTap: _openFeeDialog,
                      ),
                      const SizedBox(width: 8),
                      _FilterPillButton(
                        label: _selectedAvailability ?? 'Availability',
                        active: _selectedAvailability != null,
                        onTap: _openAvailabilityDialog,
                      ),
                    ],
                  ),
                ),

                // Active filter removable chips
                if (_hasActiveFilters) ...[
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      if (_selectedSpecialty != null)
                        _ActiveChip(
                          label: _selectedSpecialty!,
                          onRemove: () =>
                              setState(() => _selectedSpecialty = null),
                        ),
                      if (_selectedCity != null)
                        _ActiveChip(
                          label: _selectedCity!,
                          onRemove: () => setState(() => _selectedCity = null),
                        ),
                      if (_selectedHospital != null)
                        _ActiveChip(
                          label: _selectedHospital!,
                          onRemove: () =>
                              setState(() => _selectedHospital = null),
                        ),
                      if (_selectedFee != _FeeFilter.any)
                        _ActiveChip(
                          label: _selectedFee.label,
                          onRemove: () =>
                              setState(() => _selectedFee = _FeeFilter.any),
                        ),
                      if (_selectedAvailability != null)
                        _ActiveChip(
                          label: _selectedAvailability!,
                          onRemove: () =>
                              setState(() => _selectedAvailability = null),
                        ),
                      TextButton(
                        style: TextButton.styleFrom(
                          minimumSize: Size.zero,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                        ),
                        onPressed: _clearAllFilters,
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
                const SizedBox(height: 10),

                // Results count + Sort dropdown
                Row(
                  children: [
                    Text(
                      '${results.length}${results.length == 1 ? 'doctor' : 'doctors'} found',
                      style: textTheme.labelLarge?.copyWith(
                        color: AppColors.mutedText,
                      ),
                    ),
                    const Spacer(),
                    PopupMenuButton<_DoctorSort>(
                      initialValue: _sortBy,
                      onSelected: (value) => setState(() => _sortBy = value),
                      itemBuilder: (context) => _DoctorSort.values
                          .map(
                            (s) => PopupMenuItem<_DoctorSort>(
                          value: s,
                          child: Text(s.label),
                        ),
                      )
                          .toList(),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.sort_rounded,
                              size: 16,
                              color: AppColors.primary,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              _sortBy.label,
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: AppColors.ink,
                              ),
                            ),
                            const SizedBox(width: 2),
                            const Icon(
                              Icons.keyboard_arrow_down_rounded,
                              size: 16,
                              color: AppColors.mutedText,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // Doctor list or empty-results state
          Expanded(
            child: results.isEmpty
                ? Center(
              child: Padding(
                padding: const EdgeInsets.all(28),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 64,
                      height: 64,
                      decoration: BoxDecoration(
                        color: AppColors.softTint,
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: const Icon(
                        Icons.search_off_rounded,
                        color: AppColors.primary,
                        size: 32,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      'No matching doctors found',
                      style: textTheme.headlineSmall,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Try clearing one or more filters, or searching another city or specialty.',
                      style: textTheme.bodyMedium?.copyWith(
                        color: AppColors.mutedText,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 18),
                    OutlinedButton(
                      onPressed: _clearAllFilters,
                      child: const Text('Reset all filters'),
                    ),
                  ],
                ),
              ),
            )
                : ListView.separated(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
              itemCount: results.length,
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final doctor = results[index];
                final isSaved = state.isDoctorSaved(doctor.id);
                final primaryClinic = doctor.clinics.isNotEmpty
                    ? doctor.clinics.first.name
                    : doctor.city;

                return Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            SizedBox(
                              width: 56,
                              height: 56,
                              child: Stack(
                                children: [
                                  Container(
                                    width: 54,
                                    height: 54,
                                    alignment: Alignment.center,
                                    decoration: BoxDecoration(
                                      color: AppColors.softTint,
                                      borderRadius: BorderRadius.circular(
                                        15,
                                      ),
                                      border: Border.all(
                                        color: AppColors.border,
                                      ),
                                    ),
                                    child: Text(
                                      _initials(doctor.name),
                                      style: textTheme.titleMedium
                                          ?.copyWith(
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
                                        border: Border.all(
                                          color: Colors.white,
                                          width: 1.5,
                                        ),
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
                                crossAxisAlignment:
                                CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    doctor.name,
                                    style: textTheme.titleMedium
                                        ?.copyWith(
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    '${doctor.specialty} ·${doctor.qualification}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: textTheme.bodySmall,
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    '$primaryClinic · ${doctor.city}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: textTheme.bodySmall?.copyWith(
                                      color: AppColors.ink,
                                    ),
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
                                        '${doctor.experienceYears} yrs exp',
                                        style: textTheme.bodySmall,
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                            IconButton(
                              tooltip: isSaved
                                  ? 'Remove from saved'
                                  : 'Save doctor',
                              onPressed: () => HomeCareScope.read(
                                context,
                              ).toggleSavedDoctor(doctor.id),
                              icon: Icon(
                                isSaved
                                    ? Icons.favorite_rounded
                                    : Icons.favorite_border_rounded,
                                color: isSaved
                                    ? AppColors.formError
                                    : AppColors.mutedText,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        const Divider(),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment:
                                CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'From PKR ${doctor.baseFeePkr}',
                                    style: textTheme.titleMedium
                                        ?.copyWith(
                                      color: AppColors.primary,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Row(
                                    children: [
                                      const Icon(
                                        Icons.schedule_rounded,
                                        size: 13,
                                        color: AppColors.accent,
                                      ),
                                      const SizedBox(width: 4),
                                      Expanded(
                                        child: Text(
                                          doctor.availabilityLabel,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: textTheme.bodySmall,
                                        ),
                                      ),
                                    ],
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
                              onPressed: () =>
                                  widget.onOpenDoctor(doctor),
                              child: const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text('View profile'),
                                  SizedBox(width: 6),
                                  Icon(
                                    Icons.arrow_forward_rounded,
                                    size: 16,
                                  ),
                                ],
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

class _FilterPillButton extends StatelessWidget {
  const _FilterPillButton({
    required this.label,
    required this.active,
    required this.onTap,
  });

  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: active ? AppColors.primary : AppColors.surface,
      borderRadius: BorderRadius.circular(999),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: active ? AppColors.primary : AppColors.border,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                style: TextStyle(
                  color: active ? Colors.white : AppColors.ink,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(width: 4),
              Icon(
                Icons.keyboard_arrow_down_rounded,
                size: 16,
                color: active ? Colors.white : AppColors.mutedText,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ActiveChip extends StatelessWidget {
  const _ActiveChip({
    required this.label,
    required this.onRemove,
  });

  final String label;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: AppColors.softTint,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: const TextStyle(
              color: AppColors.primary,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(width: 4),
          GestureDetector(
            onTap: onRemove,
            child: const Icon(
              Icons.close_rounded,
              size: 14,
              color: AppColors.primary,
            ),
          ),
        ],
      ),
    );
  }
}