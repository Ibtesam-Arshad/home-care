import 'package:material_ui/material_ui.dart';

import '../../app/app_state.dart';
import '../../app/theme/app_colors.dart';
import '../../shared/models/home_care_models.dart';

class DoctorProfileScreen extends StatefulWidget {
  const DoctorProfileScreen({
    super.key,
    required this.doctor,
  });

  final DoctorProfile doctor;

  @override
  State<DoctorProfileScreen> createState() => _DoctorProfileScreenState();
}

class _DoctorProfileScreenState extends State<DoctorProfileScreen> {
  static const List<String> _weekdays = [
    'Mon',
    'Tue',
    'Wed',
    'Thu',
    'Fri',
    'Sat',
    'Sun',
  ];
  static const List<String> _months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  final _reasonController = TextEditingController();

  late final List<DateTime> _nextSevenDays;
  int _selectedClinicIndex = 0;
  int _selectedDateIndex = 0;
  String? _selectedSlot;
  bool _acceptedPolicy = false;
  String? _validationError;
  Appointment? _submittedAppointment;

  HospitalClinic? get _selectedClinic =>
      widget.doctor.clinics.isNotEmpty
          ? widget.doctor.clinics[_selectedClinicIndex]
          : null;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _nextSevenDays = List.generate(
      7,
          (index) => DateTime(now.year, now.month, now.day + index),
    );
    _syncDateAndSlotForClinic();
  }

  @override
  void dispose() {
    _reasonController.dispose();
    super.dispose();
  }

  String _weekdayShort(DateTime date) => _weekdays[date.weekday - 1];

  bool _isDateClosed(DateTime date, HospitalClinic clinic) {
    return _weekdayShort(date).toLowerCase() ==
        clinic.closedWeekday.trim().toLowerCase();
  }

  void _syncDateAndSlotForClinic() {
    final clinic = _selectedClinic;
    if (clinic == null) return;

    // Pick the first open date in the 7-day window if current selection is closed
    if (_isDateClosed(_nextSevenDays[_selectedDateIndex], clinic)) {
      final firstOpen = _nextSevenDays.indexWhere(
            (d) => !_isDateClosed(d, clinic),
      );
      _selectedDateIndex = firstOpen == -1 ? 0 : firstOpen;
    }

    _selectedSlot = clinic.slotsPkt.isNotEmpty ? clinic.slotsPkt.first : null;
  }

  void _selectClinic(int index) {
    setState(() {
      _selectedClinicIndex = index;
      _validationError = null;
      _syncDateAndSlotForClinic();
    });
  }

  String _formatDateIso(DateTime date) {
    final y = date.year.toString().padLeft(4, '0');
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  String _formatReadableDate(DateTime date) {
    return '${_weekdayShort(date)}, ${_months[date.month - 1]} ${date.day}';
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

  List<String> _areasOfCare(String specialty) {
    switch (specialty.toLowerCase()) {
      case 'cardiology':
        return const [
          'Hypertension & BP',
          'ECG & Echo Review',
          'Chest Pain Evaluation',
          'Preventive Heart Care',
        ];
      case 'dermatology':
        return const [
          'Acne & Scarring',
          'Skin Allergies & Eczema',
          'Hair & Scalp Disorders',
          'Clinical Dermatology',
        ];
      case 'neurology':
        return const [
          'Migraine & Headaches',
          'Epilepsy & Seizures',
          'Nerve Pain & Neuropathy',
          'Stroke Follow-Up',
        ];
      case 'pediatrics':
        return const [
          'Newborn & Child Wellness',
          'Vaccinations',
          'Fever & Infections',
          'Growth & Nutrition',
        ];
      case 'dentistry':
        return const [
          'Dental Checkups & Scaling',
          'Root Canal & Fillings',
          'Crowns & Implants',
          'Cosmetic Dentistry',
        ];
      default:
        return const [
          'General Consultations',
          'Diabetes & BP Management',
          'Fever & Viral Illness',
          'Preventive Health Checks',
        ];
    }
  }

  void _submitRequest() {
    final clinic = _selectedClinic;
    if (clinic == null) {
      setState(() => _validationError = 'No active clinic schedule available.');
      return;
    }

    final chosenDate = _nextSevenDays[_selectedDateIndex];
    if (_isDateClosed(chosenDate, clinic)) {
      setState(() => _validationError = 'Please select an open clinic day.');
      return;
    }

    if (_selectedSlot == null) {
      setState(() => _validationError = 'Please select a PKT time slot.');
      return;
    }

    if (!_acceptedPolicy) {
      setState(
            () => _validationError =
        'Please confirm the approval & cancellation policy before submitting.',
      );
      return;
    }

    final appointment = HomeCareScope.read(context).requestAppointment(
      doctor: widget.doctor,
      clinic: clinic,
      dateIso: _formatDateIso(chosenDate),
      timeSlotPkt: _selectedSlot!,
      visitReason: _reasonController.text,
    );

    setState(() {
      _validationError = null;
      _submittedAppointment = appointment;
    });
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final state = HomeCareScope.of(context);
    final doctor = widget.doctor;
    final isSaved = state.isDoctorSaved(doctor.id);

    if (_submittedAppointment != null) {
      return _buildConfirmationScaffold(
        context,
        textTheme,
        _submittedAppointment!,
      );
    }

    final clinic = _selectedClinic;
    final chosenDate = _nextSevenDays[_selectedDateIndex];

    return Scaffold(
      backgroundColor: AppColors.canvas,
      appBar: AppBar(
        titleSpacing: 0,
        title: Text(
          'Doctor Profile',
          style: textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
        ),
        actions: [
          IconButton(
            tooltip: isSaved ? 'Remove from saved' : 'Save doctor',
            onPressed: () =>
                HomeCareScope.read(context).toggleSavedDoctor(doctor.id),
            icon: Icon(
              isSaved ? Icons.favorite_rounded : Icons.favorite_border_rounded,
              color: isSaved ? AppColors.formError : AppColors.ink,
            ),
          ),
          const SizedBox(width: 6),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Doctor header card
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SizedBox(
                            width: 68,
                            height: 68,
                            child: Stack(
                              children: [
                                Container(
                                  width: 66,
                                  height: 66,
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    color: AppColors.softTint,
                                    borderRadius: BorderRadius.circular(18),
                                    border: Border.all(color: AppColors.border),
                                  ),
                                  child: Text(
                                    _initials(doctor.name),
                                    style: textTheme.headlineSmall?.copyWith(
                                      color: AppColors.primary,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                                Positioned(
                                  right: 0,
                                  bottom: 0,
                                  child: Container(
                                    width: 22,
                                    height: 22,
                                    decoration: BoxDecoration(
                                      color: AppColors.primary,
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: Colors.white,
                                        width: 2,
                                      ),
                                    ),
                                    child: const Icon(
                                      Icons.verified_user_rounded,
                                      color: Colors.white,
                                      size: 12,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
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
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Icon(
                                        Icons.verified_rounded,
                                        size: 13,
                                        color: AppColors.primary,
                                      ),
                                      const SizedBox(width: 4),
                                      Text(
                                        'PMDC Verified · ${doctor.pmdcNumber}',
                                        style: const TextStyle(
                                          color: AppColors.primary,
                                          fontSize: 12,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  doctor.name,
                                  style: textTheme.headlineSmall,
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  doctor.title,
                                  style: textTheme.bodyMedium?.copyWith(
                                    color: AppColors.mutedText,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  doctor.qualification,
                                  style: textTheme.bodySmall,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      const Divider(),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          _StatTile(
                            label: 'Rating',
                            value: '${doctor.rating} ★',
                            sublabel: '${doctor.reviewCount} reviews',
                          ),
                          _StatTile(
                            label: 'Experience',
                            value: '${doctor.experienceYears} yrs',
                            sublabel: doctor.specialty,
                          ),
                          _StatTile(
                            label: 'Selected Fee',
                            value: 'PKR ${clinic?.feePkr ?? doctor.baseFeePkr}',
                            sublabel: 'In-person visit',
                            highlight: true,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // About, Languages & Areas of Care
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('About', style: textTheme.titleMedium),
                      const SizedBox(height: 6),
                      Text(
                        '${doctor.name} is a PMDC-verified ${doctor.title.toLowerCase()} in ${doctor.city} with ${doctor.experienceYears} years of clinical experience (${doctor.qualification}). Known for thorough in-person consultations and patient-first care.',
                        style: textTheme.bodyMedium?.copyWith(
                          color: AppColors.mutedText,
                        ),
                      ),
                      const SizedBox(height: 12),
                      const Row(
                        children: [
                          Icon(
                            Icons.translate_rounded,
                            size: 16,
                            color: AppColors.primary,
                          ),
                          SizedBox(width: 8),
                          Text(
                            'Languages: Urdu, English',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: AppColors.ink,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Text('Areas of care', style: textTheme.titleSmall),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: _areasOfCare(doctor.specialty).map((area) {
                          return Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.softTint,
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(color: AppColors.border),
                            ),
                            child: Text(
                              area,
                              style: const TextStyle(
                                color: AppColors.ink,
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),

              // 1. Multi-hospital switcher
              Text('1. Choose hospital / clinic', style: textTheme.headlineSmall),
              const SizedBox(height: 4),
              Text(
                'Fees and available PKT slots update automatically per clinic.',
                style: textTheme.bodySmall,
              ),
              const SizedBox(height: 10),
              ...List.generate(doctor.clinics.length, (index) {
                final item = doctor.clinics[index];
                final selected = index == _selectedClinicIndex;

                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Material(
                    color: selected ? AppColors.softTint : AppColors.surface,
                    borderRadius: BorderRadius.circular(16),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(16),
                      onTap: () => _selectClinic(index),
                      child: Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: selected
                                ? AppColors.primary
                                : AppColors.border,
                            width: selected ? 1.6 : 1,
                          ),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(
                              selected
                                  ? Icons.radio_button_checked_rounded
                                  : Icons.radio_button_off_rounded,
                              color: selected
                                  ? AppColors.primary
                                  : AppColors.mutedText,
                              size: 20,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          item.name,
                                          style: textTheme.titleSmall?.copyWith(
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Text(
                                        'PKR ${item.feePkr}',
                                        style: textTheme.titleSmall?.copyWith(
                                          color: AppColors.primary,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    item.address,
                                    style: textTheme.bodySmall,
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    '${item.daysLabel} · ${item.hoursLabel} (Closed ${item.closedWeekday})',
                                    style: const TextStyle(
                                      color: AppColors.primary,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              }),

              if (clinic != null) ...[
                const SizedBox(height: 12),
                // 2. Date picker (next 7 days, respects clinic closedWeekday)
                Text('2. Select date', style: textTheme.headlineSmall),
                const SizedBox(height: 10),
                SizedBox(
                  height: 78,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: _nextSevenDays.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 8),
                    itemBuilder: (context, index) {
                      final date = _nextSevenDays[index];
                      final closed = _isDateClosed(date, clinic);
                      final selected = !closed && index == _selectedDateIndex;

                      return InkWell(
                        borderRadius: BorderRadius.circular(14),
                        onTap: closed
                            ? null
                            : () => setState(() {
                          _selectedDateIndex = index;
                          _validationError = null;
                        }),
                        child: Container(
                          width: 68,
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          decoration: BoxDecoration(
                            color: closed
                                ? AppColors.canvas
                                : selected
                                ? AppColors.primary
                                : AppColors.surface,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: selected
                                  ? AppColors.primary
                                  : AppColors.border,
                            ),
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                _weekdayShort(date),
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: closed
                                      ? AppColors.mutedText
                                      : selected
                                      ? Colors.white
                                      : AppColors.mutedText,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '${date.day}',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w800,
                                  color: closed
                                      ? AppColors.mutedText
                                      : selected
                                      ? Colors.white
                                      : AppColors.ink,
                                ),
                              ),
                              if (closed)
                                const Text(
                                  'Closed',
                                  style: TextStyle(
                                    fontSize: 10,
                                    color: AppColors.mutedText,
                                  ),
                                ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 18),

                // 3. Time slot picker (PKT)
                Text('3. Select time slot (PKT)', style: textTheme.headlineSmall),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: clinic.slotsPkt.map((slot) {
                    final selected = slot == _selectedSlot;
                    return InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () => setState(() {
                        _selectedSlot = slot;
                        _validationError = null;
                      }),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: selected
                              ? AppColors.primary
                              : AppColors.surface,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: selected
                                ? AppColors.primary
                                : AppColors.border,
                          ),
                        ),
                        child: Text(
                          '$slot PKT',
                          style: TextStyle(
                            color: selected ? Colors.white : AppColors.ink,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 18),

                // 4. Optional visit reason
                Text(
                  '4. Reason for visit (optional)',
                  style: textTheme.headlineSmall,
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _reasonController,
                  maxLines: 3,
                  maxLength: 200,
                  decoration: const InputDecoration(
                    hintText:
                    'Briefly share symptoms or follow-up notes for the doctor...',
                  ),
                ),
                const SizedBox(height: 8),

                // Request summary card (always reflects clinic.feePkr + no upfront payment)
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.softTint,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Request summary', style: textTheme.titleSmall),
                      const SizedBox(height: 8),
                      _SummaryRow(label: 'Clinic', value: clinic.name),
                      _SummaryRow(
                        label: 'Schedule',
                        value:
                        '${_formatReadableDate(chosenDate)} · ${_selectedSlot ?? '-'} PKT',
                      ),
                      _SummaryRow(
                        label: 'Clinic fee',
                        value: 'PKR ${clinic.feePkr}',
                        boldValue: true,
                      ),
                      const _SummaryRow(
                        label: 'Payment',
                        value: 'Not required yet (pay only after approval)',
                        highlightValue: true,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),

                // Policy consent checkbox
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Checkbox(
                      value: _acceptedPolicy,
                      onChanged: (checked) {
                        setState(() {
                          _acceptedPolicy = checked ?? false;
                          if (_acceptedPolicy) _validationError = null;
                        });
                      },
                    ),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.only(top: 10),
                        child: Text(
                          'I understand no payment is charged now. Requests auto-expire in 24 hours if unapproved. After payment, patient cancellations refund 75% (25% retained by admin), doctor cancellations refund 100%, and no-shows are non-refundable.',
                          style: textTheme.bodySmall?.copyWith(
                            color: AppColors.ink,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),

                if (_validationError != null) ...[
                  const SizedBox(height: 6),
                  Text(
                    _validationError!,
                    style: const TextStyle(
                      color: AppColors.formError,
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],

                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: _submitRequest,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text('Request visit · PKR ${clinic.feePkr} after approval'),
                      const SizedBox(width: 8),
                      const Icon(Icons.arrow_forward_rounded, size: 18),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildConfirmationScaffold(
      BuildContext context,
      TextTheme textTheme,
      Appointment appointment,
      ) {
    return Scaffold(
      backgroundColor: AppColors.canvas,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: const Text('Request Submitted'),
        actions: [
          IconButton(
            onPressed: () => Navigator.of(context).pop(false),
            icon: const Icon(Icons.close_rounded),
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 68,
                  height: 68,
                  decoration: BoxDecoration(
                    color: AppColors.softTint,
                    shape: BoxShape.circle,
                    border: Border.all(color: AppColors.primary, width: 1.5),
                  ),
                  child: const Icon(
                    Icons.check_rounded,
                    color: AppColors.primary,
                    size: 36,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Appointment request sent!',
                style: textTheme.headlineMedium,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 6),
              Text(
                'No upfront payment was taken. You will be notified as soon as ${appointment.doctorName} reviews your request (auto-expires in 24 hours if unanswered).',
                style: textTheme.bodyMedium?.copyWith(
                  color: AppColors.mutedText,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 20),

              // Confirmation details card (uses appointment.feePkr = exact clinic fee!)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.pendingBg,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: const Text(
                              'Requested · Awaiting doctor approval',
                              style: TextStyle(
                                color: AppColors.pendingText,
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      _SummaryRow(
                        label: 'Doctor',
                        value: appointment.doctorName,
                        boldValue: true,
                      ),
                      _SummaryRow(
                        label: 'Hospital / Clinic',
                        value: appointment.hospitalName,
                      ),
                      _SummaryRow(
                        label: 'Date & Time',
                        value:
                        '${appointment.dateIso} · ${appointment.timeSlotPkt} PKT',
                      ),
                      _SummaryRow(
                        label: 'Clinic Fee',
                        value: 'PKR ${appointment.feePkr}',
                        boldValue: true,
                      ),
                      const _SummaryRow(
                        label: 'Payment',
                        value: 'Not required yet',
                        highlightValue: true,
                      ),
                      if (appointment.visitReason != null)
                        _SummaryRow(
                          label: 'Visit Reason',
                          value: appointment.visitReason!,
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // What happens next timeline
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.softTint,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('What happens next', style: textTheme.titleSmall),
                    const SizedBox(height: 8),
                    const _TimelineBullet(
                      step: '1',
                      text:
                      'Doctor reviews your request within 24 hours (auto-expires with zero charge if unanswered).',
                    ),
                    const _TimelineBullet(
                      step: '2',
                      text:
                      'Once approved, tap Pay Now in My Appointments to confirm your slot.',
                    ),
                    const _TimelineBullet(
                      step: '3',
                      text:
                      'Receive an email reminder before your in-person clinic visit.',
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 22),

              ElevatedButton(
                onPressed: () => Navigator.of(context).pop(true),
                child: const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text('View My Appointments'),
                    SizedBox(width: 8),
                    Icon(Icons.calendar_today_rounded, size: 17),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              OutlinedButton(
                onPressed: () => Navigator.of(context).pop(false),
                child: const Text('Back to Doctors'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({
    required this.label,
    required this.value,
    required this.sublabel,
    this.highlight = false,
  });

  final String label;
  final String value;
  final String sublabel;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: textTheme.bodySmall),
          const SizedBox(height: 2),
          Text(
            value,
            style: textTheme.titleSmall?.copyWith(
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
    );
  }
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({
    required this.label,
    required this.value,
    this.boldValue = false,
    this.highlightValue = false,
  });

  final String label;
  final String value;
  final bool boldValue;
  final bool highlightValue;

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
              style: TextStyle(
                fontSize: 13,
                color: highlightValue ? AppColors.primary : AppColors.ink,
                fontWeight: (boldValue || highlightValue)
                    ? FontWeight.w700
                    : FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TimelineBullet extends StatelessWidget {
  const _TimelineBullet({
    required this.step,
    required this.text,
  });

  final String step;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 20,
            height: 20,
            alignment: Alignment.center,
            decoration: const BoxDecoration(
              color: AppColors.primary,
              shape: BoxShape.circle,
            ),
            child: Text(
              step,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 11,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: AppColors.ink,
              ),
            ),
          ),
        ],
      ),
    );
  }
}