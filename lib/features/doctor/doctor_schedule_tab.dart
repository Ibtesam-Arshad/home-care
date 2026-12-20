import 'package:material_ui/material_ui.dart';

import '../../app/app_state.dart';
import '../../app/theme/app_colors.dart';
import '../../core/constants/pakistan_cities.dart';
import '../../shared/models/home_care_models.dart';

class DoctorScheduleTab extends StatelessWidget {
  const DoctorScheduleTab({super.key});

  static const Color _dangerText = Color(0xFF996052);

  String _formatLocation(HospitalClinic clinic) {
    if (clinic.address.toLowerCase().contains(clinic.city.toLowerCase())) {
      return clinic.address;
    }
    return '${clinic.address}, ${clinic.city}';
  }

  Future<void> _openClinicEditor(
      BuildContext context, {
        HospitalClinic? existing,
        required String defaultCity,
      }) async {
    final result = await showModalBottomSheet<HospitalClinic>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => _ClinicEditorSheet(
        existing: existing,
        defaultCity: defaultCity,
      ),
    );

    if (result != null && context.mounted) {
      final state = HomeCareScope.read(context);
      if (existing == null) {
        state.addClinicForCurrentDoctor(result);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Added "${result.name}" to your schedule.')),
        );
      } else {
        state.updateClinicForCurrentDoctor(result);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Updated "${result.name}".')),
        );
      }
    }
  }

  Future<void> _confirmRemoveClinic(
      BuildContext context,
      HospitalClinic clinic,
      ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: AppColors.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: const Text('Remove hospital / clinic?'),
          content: Text(
            'Remove "${clinic.name}" from your public booking schedule? Existing confirmed appointments are not deleted.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text(
                'Cancel',
                style: TextStyle(color: AppColors.mutedText),
              ),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: _dangerText,
                minimumSize: const Size(0, 40),
              ),
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Remove'),
            ),
          ],
        );
      },
    );

    if (confirmed == true && context.mounted) {
      HomeCareScope.read(context).removeClinicForCurrentDoctor(clinic.id);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Removed "${clinic.name}".')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final state = HomeCareScope.of(context);
    final doctor = state.currentDoctor ?? state.doctors.first;
    final activeCount = doctor.clinics.where((c) => c.isActive).length;

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Schedule & Hospitals',
                        style: textTheme.headlineMedium,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Manage fees, working hours, closed days, and PKT slots per clinic.',
                        style: textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    minimumSize: const Size(0, 42),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                  ),
                  onPressed: () => _openClinicEditor(
                    context,
                    defaultCity: doctor.city,
                  ),
                  icon: const Icon(Icons.add_rounded, size: 18),
                  label: const Text('Add'),
                ),
              ],
            ),
            const SizedBox(height: 14),

            // Live summary strip
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: AppColors.softTint,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.border),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.local_hospital_outlined,
                    size: 17,
                    color: AppColors.primary,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      '$activeCount of ${doctor.clinics.length} clinics active · Starting at PKR ${doctor.baseFeePkr}',
                      style: const TextStyle(
                        color: AppColors.ink,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            if (doctor.clinics.isEmpty)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(22),
                  child: Column(
                    children: [
                      Container(
                        width: 56,
                        height: 56,
                        decoration: BoxDecoration(
                          color: AppColors.softTint,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: const Icon(
                          Icons.add_business_outlined,
                          color: AppColors.primary,
                          size: 28,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'No hospitals added yet',
                        style: textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Add at least one clinic with your PKR fee and PKT slots so patients can request in-person visits.',
                        textAlign: TextAlign.center,
                        style: textTheme.bodySmall,
                      ),
                      const SizedBox(height: 16),
                      ElevatedButton.icon(
                        onPressed: () => _openClinicEditor(
                          context,
                          defaultCity: doctor.city,
                        ),
                        icon: const Icon(Icons.add_rounded, size: 18),
                        label: const Text('Add Your First Hospital'),
                      ),
                    ],
                  ),
                ),
              )
            else ...[
              ...doctor.clinics.map(
                    (clinic) => Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Card(
                    child: Padding(
                      padding: const EdgeInsets.all(15),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 8,
                                            vertical: 3,
                                          ),
                                          decoration: BoxDecoration(
                                            color: clinic.isActive
                                                ? AppColors.softTint
                                                : AppColors.pendingBg,
                                            borderRadius:
                                            BorderRadius.circular(999),
                                          ),
                                          child: Text(
                                            clinic.isActive
                                                ? 'Active'
                                                : 'Paused',
                                            style: TextStyle(
                                              color: clinic.isActive
                                                  ? AppColors.primary
                                                  : AppColors.pendingText,
                                              fontSize: 11,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        Text(
                                          'PKR ${clinic.feePkr}',
                                          style: textTheme.titleSmall?.copyWith(
                                            color: AppColors.primary,
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      clinic.name,
                                      style: textTheme.titleMedium?.copyWith(
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      _formatLocation(clinic),
                                      style: textTheme.bodySmall,
                                    ),
                                  ],
                                ),
                              ),
                              Switch(
                                value: clinic.isActive,
                                onChanged: (_) => HomeCareScope.read(context)
                                    .toggleClinicActiveForCurrentDoctor(
                                  clinic.id,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              const Icon(
                                Icons.schedule_rounded,
                                size: 15,
                                color: AppColors.primary,
                              ),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  '${clinic.daysLabel} · ${clinic.hoursLabel} · Closed ${clinic.closedWeekday}',
                                  style: const TextStyle(
                                    color: AppColors.primary,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: clinic.slotsPkt
                                .map(
                                  (slot) => Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 5,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.softTint,
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(
                                    color: AppColors.border,
                                  ),
                                ),
                                child: Text(
                                  '$slot PKT',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.ink,
                                  ),
                                ),
                              ),
                            )
                                .toList(),
                          ),
                          const SizedBox(height: 12),
                          const Divider(),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              Expanded(
                                child: OutlinedButton.icon(
                                  style: OutlinedButton.styleFrom(
                                    minimumSize: const Size(0, 40),
                                  ),
                                  onPressed: () => _openClinicEditor(
                                    context,
                                    existing: clinic,
                                    defaultCity: doctor.city,
                                  ),
                                  icon: const Icon(
                                    Icons.edit_outlined,
                                    size: 16,
                                  ),
                                  label: const Text('Edit Schedule'),
                                ),
                              ),
                              const SizedBox(width: 10),
                              TextButton.icon(
                                style: TextButton.styleFrom(
                                  minimumSize: const Size(0, 40),
                                  foregroundColor: _dangerText,
                                ),
                                onPressed: () =>
                                    _confirmRemoveClinic(context, clinic),
                                icon: const Icon(
                                  Icons.delete_outline_rounded,
                                  size: 17,
                                ),
                                label: const Text(
                                  'Remove',
                                  style: TextStyle(fontWeight: FontWeight.w700),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 4),
              OutlinedButton.icon(
                onPressed: () => _openClinicEditor(
                  context,
                  defaultCity: doctor.city,
                ),
                icon: const Icon(Icons.add_rounded, size: 18),
                label: const Text('Add Another Hospital / Clinic'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ClinicEditorSheet extends StatefulWidget {
  const _ClinicEditorSheet({
    required this.defaultCity,
    this.existing,
  });

  final HospitalClinic? existing;
  final String defaultCity;

  @override
  State<_ClinicEditorSheet> createState() => _ClinicEditorSheetState();
}

class _ClinicEditorSheetState extends State<_ClinicEditorSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _addressController;
  late final TextEditingController _feeController;
  late final TextEditingController _daysController;
  late final TextEditingController _hoursController;
  final _customSlotController = TextEditingController();

  static const List<String> _weekdays = [
    'Sun',
    'Mon',
    'Tue',
    'Wed',
    'Thu',
    'Fri',
    'Sat',
  ];

  static const List<String> _presetSlots = [
    '10:00 AM',
    '11:00 AM',
    '12:00 PM',
    '2:00 PM',
    '4:00 PM',
    '5:00 PM',
    '6:00 PM',
    '7:00 PM',
    '8:00 PM',
  ];

  late String _city;
  late String _closedWeekday;
  late List<String> _slots;
  String? _slotError;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _nameController = TextEditingController(text: e?.name ?? '');
    _addressController = TextEditingController(text: e?.address ?? '');
    _feeController = TextEditingController(
      text: e != null ? '${e.feePkr}' : '2500',
    );
    _daysController = TextEditingController(text: e?.daysLabel ?? 'Mon–Sat');
    _hoursController = TextEditingController(
      text: e?.hoursLabel ?? '5:00 PM – 8:00 PM',
    );
    _city = e?.city ?? widget.defaultCity;
    _closedWeekday = e?.closedWeekday ?? 'Sun';
    _slots = List<String>.from(
      e?.slotsPkt ?? const ['5:00 PM', '6:00 PM', '7:00 PM'],
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _addressController.dispose();
    _feeController.dispose();
    _daysController.dispose();
    _hoursController.dispose();
    _customSlotController.dispose();
    super.dispose();
  }

  Future<void> _pickCity() async {
    String query = '';

    final picked = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (pickerContext) {
        return StatefulBuilder(
          builder: (modalContext, setModalState) {
            final results = PakistanCities.search(query);
            return SafeArea(
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  20,
                  16,
                  20,
                  MediaQuery.of(modalContext).viewInsets.bottom + 16,
                ),
                child: SizedBox(
                  height: 420,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'Select clinic city',
                        style: Theme.of(modalContext).textTheme.headlineSmall,
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        autofocus: true,
                        decoration: const InputDecoration(
                          hintText: 'Search 40 cities across Pakistan...',
                          prefixIcon: Icon(Icons.search_rounded),
                        ),
                        onChanged: (v) => setModalState(() => query = v),
                      ),
                      const SizedBox(height: 12),
                      Expanded(
                        child: ListView.separated(
                          itemCount: results.length,
                          separatorBuilder: (_, _) => const Divider(),
                          itemBuilder: (_, index) {
                            final city = results[index];
                            return ListTile(
                              contentPadding: EdgeInsets.zero,
                              title: Text(city),
                              trailing: city == _city
                                  ? const Icon(
                                Icons.check_circle_rounded,
                                color: AppColors.primary,
                              )
                                  : null,
                              onTap: () => Navigator.of(pickerContext).pop(city),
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
      setState(() => _city = picked);
    }
  }

  void _addCustomSlot() {
    final raw = _customSlotController.text.trim().toUpperCase();
    if (raw.isEmpty) return;
    if (!_slots.contains(raw)) {
      setState(() {
        _slots.add(raw);
        _slotError = null;
      });
    }
    _customSlotController.clear();
  }

  void _save() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    if (_slots.isEmpty) {
      setState(() => _slotError = 'Add at least one PKT time slot.');
      return;
    }

    final fee = int.parse(_feeController.text.trim());
    final clinic = HospitalClinic(
      id: widget.existing?.id ?? 'cl_${DateTime.now().millisecondsSinceEpoch}',
      name: _nameController.text.trim(),
      address: _addressController.text.trim(),
      city: _city,
      feePkr: fee,
      daysLabel: _daysController.text.trim(),
      hoursLabel: _hoursController.text.trim(),
      slotsPkt: List<String>.unmodifiable(_slots),
      closedWeekday: _closedWeekday,
      isActive: widget.existing?.isActive ?? true,
    );

    Navigator.of(context).pop(clinic);
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final isEdit = widget.existing != null;

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          16,
          20,
          MediaQuery.of(context).viewInsets.bottom + 20,
        ),
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Text(
                      isEdit ? 'Edit Hospital Schedule' : 'Add Hospital / Clinic',
                      style: textTheme.headlineSmall,
                    ),
                    const Spacer(),
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
                const SizedBox(height: 10),

                Text('Hospital / Clinic name', style: textTheme.labelLarge),
                const SizedBox(height: 6),
                TextFormField(
                  controller: _nameController,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(
                    hintText: 'e.g. Shaukat Khanum Clinic',
                    prefixIcon: Icon(Icons.local_hospital_outlined),
                  ),
                  validator: (v) =>
                  (v == null || v.trim().length < 3)
                      ? 'Enter the hospital or clinic name.'
                      : null,
                ),
                const SizedBox(height: 12),

                Text('Street address / area', style: textTheme.labelLarge),
                const SizedBox(height: 6),
                TextFormField(
                  controller: _addressController,
                  decoration: const InputDecoration(
                    hintText: 'e.g. Block D, Satellite Town',
                    prefixIcon: Icon(Icons.location_on_outlined),
                  ),
                  validator: (v) =>
                  (v == null || v.trim().length < 4)
                      ? 'Enter the clinic address.'
                      : null,
                ),
                const SizedBox(height: 12),

                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('City', style: textTheme.labelLarge),
                          const SizedBox(height: 6),
                          InkWell(
                            borderRadius: BorderRadius.circular(12),
                            onTap: _pickCity,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 14,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.surface,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: AppColors.border),
                              ),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      _city,
                                      overflow: TextOverflow.ellipsis,
                                      style: textTheme.bodyMedium,
                                    ),
                                  ),
                                  const Icon(
                                    Icons.keyboard_arrow_down_rounded,
                                    size: 18,
                                    color: AppColors.mutedText,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Fee (PKR)', style: textTheme.labelLarge),
                          const SizedBox(height: 6),
                          TextFormField(
                            controller: _feeController,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                              hintText: '2500',
                              prefixText: 'PKR ',
                            ),
                            validator: (v) {
                              final parsed = int.tryParse(v?.trim() ?? '');
                              if (parsed == null || parsed < 500) {
                                return 'Min PKR 500';
                              }
                              return null;
                            },
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Working days', style: textTheme.labelLarge),
                          const SizedBox(height: 6),
                          TextFormField(
                            controller: _daysController,
                            decoration: const InputDecoration(
                              hintText: 'Mon–Sat',
                            ),
                            validator: (v) =>
                            (v == null || v.trim().isEmpty)
                                ? 'Required'
                                : null,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Clinic hours', style: textTheme.labelLarge),
                          const SizedBox(height: 6),
                          TextFormField(
                            controller: _hoursController,
                            decoration: const InputDecoration(
                              hintText: '5:00 PM – 8:00 PM',
                            ),
                            validator: (v) =>
                            (v == null || v.trim().isEmpty)
                                ? 'Required'
                                : null,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),

                Text('Weekly closed day', style: textTheme.labelLarge),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: _weekdays.map((day) {
                    final selected = day == _closedWeekday;
                    return ChoiceChip(
                      label: Text(day),
                      selected: selected,
                      onSelected: (_) => setState(() => _closedWeekday = day),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 14),

                Text('Available PKT slots', style: textTheme.labelLarge),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: _presetSlots.map((slot) {
                    final selected = _slots.contains(slot);
                    return FilterChip(
                      label: Text(slot),
                      selected: selected,
                      onSelected: (checked) {
                        setState(() {
                          _slotError = null;
                          if (checked) {
                            _slots.add(slot);
                          } else {
                            _slots.remove(slot);
                          }
                        });
                      },
                    );
                  }).toList(),
                ),
                const SizedBox(height: 10),

                // Add custom slot input
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _customSlotController,
                        decoration: const InputDecoration(
                          hintText: 'Custom slot (e.g. 4:30 PM)',
                        ),
                        onSubmitted: (_) => _addCustomSlot(),
                      ),
                    ),
                    const SizedBox(width: 8),
                    OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(0, 48),
                      ),
                      onPressed: _addCustomSlot,
                      child: const Text('Add slot'),
                    ),
                  ],
                ),

                if (_slots.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: _slots.map((slot) {
                      return InputChip(
                        label: Text('$slot PKT'),
                        onDeleted: () => setState(() => _slots.remove(slot)),
                      );
                    }).toList(),
                  ),
                ],

                if (_slotError != null) ...[
                  const SizedBox(height: 6),
                  Text(
                    _slotError!,
                    style: const TextStyle(
                      color: AppColors.formError,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],

                const SizedBox(height: 18),
                ElevatedButton(
                  onPressed: _save,
                  child: Text(isEdit ? 'Save Schedule Changes' : 'Add Hospital'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}