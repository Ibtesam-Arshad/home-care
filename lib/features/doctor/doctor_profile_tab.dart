import 'package:material_ui/material_ui.dart';

import '../../app/app_state.dart';
import '../../app/routes.dart';
import '../../app/theme/app_colors.dart';
import '../../core/constants/pakistan_cities.dart';
import '../../shared/models/home_care_models.dart';
import '../patient/doctor_profile_screen.dart';

class DoctorProfileTab extends StatelessWidget {
  const DoctorProfileTab({super.key});

  static const Color _dangerBg = Color(0xFFFAF0EC);
  static const Color _dangerText = Color(0xFF996052);

  String _initials(String name) {
    final parts = name
        .replaceAll(RegExp(r'^Dr\.?\s*', caseSensitive: false), '')
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.isEmpty) return 'DR';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return '${parts.first[0]}${parts[1][0]}'.toUpperCase();
  }

  Future<void> _openEditDoctorSheet(
      BuildContext context,
      DoctorProfile doctor,
      ) async {
    final updated = await showModalBottomSheet<DoctorProfile>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => _EditDoctorProfileSheet(doctor: doctor),
    );

    if (updated != null && context.mounted) {
      HomeCareScope.read(context).updateDoctorProfile(updated);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Doctor profile updated and synced to Patient Search!',
          ),
        ),
      );
    }
  }

  void _openNotificationPrefsSheet(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) {
        final state = HomeCareScope.of(sheetContext);
        final textTheme = Theme.of(sheetContext).textTheme;

        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 22),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Text(
                      'Notification Preferences',
                      style: textTheme.headlineSmall,
                    ),
                    const Spacer(),
                    IconButton(
                      onPressed: () => Navigator.of(sheetContext).pop(),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('New appointment requests'),
                  subtitle: const Text(
                    'Instant alerts so requests are reviewed within 24h',
                  ),
                  value: state.doctorBookingAlerts,
                  onChanged: (v) => HomeCareScope.read(sheetContext)
                      .updateDoctorNotificationPrefs(bookingAlerts: v),
                ),
                const Divider(),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Weekly payout transfers'),
                  subtitle: const Text(
                    'Alerts when weekly Monday bank payouts are sent',
                  ),
                  value: state.doctorPayoutAlerts,
                  onChanged: (v) => HomeCareScope.read(sheetContext)
                      .updateDoctorNotificationPrefs(payoutAlerts: v),
                ),
                const Divider(),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Daily clinic schedule email'),
                  subtitle: const Text(
                    'Morning summary of confirmed visits per hospital',
                  ),
                  value: state.doctorEmailSummary,
                  onChanged: (v) => HomeCareScope.read(sheetContext)
                      .updateDoctorNotificationPrefs(emailSummary: v),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _openDoctorPoliciesSheet(BuildContext context) {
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
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 22),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Text('Support & Policies', style: textTheme.headlineSmall),
                      const Spacer(),
                      IconButton(
                        onPressed: () => Navigator.of(sheetContext).pop(),
                        icon: const Icon(Icons.close_rounded),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  const _PolicyItem(
                    title: '5% Platform Commission & Weekly Payouts',
                    body:
                    'Home Care deducts a 5% platform fee per completed consultation and transfers net earnings automatically every Monday to your linked bank account.',
                  ),
                  const _PolicyItem(
                    title: '24-Hour Request Auto-Expiry',
                    body:
                    'Unanswered patient requests auto-expire after 24 hours with zero charge to the patient.',
                  ),
                  const _PolicyItem(
                    title: 'Cancellation & No-Show Rules',
                    body:
                    'Doctor cancellations refund 100% to the patient. Patient cancellations refund 75% (25% retained by admin). Patient no-shows are non-refundable.',
                  ),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppColors.softTint,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: const Row(
                      children: [
                        Icon(
                          Icons.support_agent_rounded,
                          color: AppColors.primary,
                        ),
                        SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            'Doctor Support Desk: doctors@homecare.pk (Mon–Sat, 9 AM – 8 PM PKT).',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: AppColors.ink,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Future<void> _openChangePasswordDialog(BuildContext context) async {
    final saved = await showDialog<bool>(
      context: context,
      builder: (_) => const _DoctorPasswordDialog(),
    );

    if (saved == true && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Doctor password updated (demo mode).'),
        ),
      );
    }
  }

  Future<void> _confirmLogout(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: AppColors.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: const Text('Log out of Doctor Portal?'),
          content: const Text(
            'Your current doctor session will be signed out and you will return to the Welcome screen.',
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
                minimumSize: const Size(0, 42),
              ),
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Log Out'),
            ),
          ],
        );
      },
    );

    if (confirmed == true && context.mounted) {
      final appState = HomeCareScope.read(context);
      Navigator.of(context).pushNamedAndRemoveUntil(
        AppRoutes.welcome,
            (_) => false,
      );
      appState.signOutDoctor();
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final state = HomeCareScope.of(context);
    final doctor = state.currentDoctor ?? state.doctors.first;

    final statusLabel = switch (doctor.verificationStatus) {
      VerificationStatus.approved => 'Verified',
      VerificationStatus.pendingReview => 'Pending',
      VerificationStatus.rejected => 'Rejected',
    };

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Doctor Profile', style: textTheme.headlineMedium),
            const SizedBox(height: 6),

            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: AppColors.softTint,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.border),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.sync_rounded,
                    size: 16,
                    color: AppColors.primary,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Profile edits sync live with your public patient listing.',
                      style: textTheme.bodySmall?.copyWith(color: AppColors.ink),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Identity Card (mirrors Patient Profile polish)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Avatar + photo upload button
                        SizedBox(
                          width: 68,
                          height: 68,
                          child: Stack(
                            children: [
                              Container(
                                width: 64,
                                height: 64,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  color: AppColors.softTint,
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: AppColors.primary,
                                    width: 1.6,
                                  ),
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
                                child: InkWell(
                                  borderRadius: BorderRadius.circular(999),
                                  onTap: () {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content: Text(
                                          'Doctor headshot upload (up to 2 MB) will connect to storage when backend/media is wired.',
                                        ),
                                      ),
                                    );
                                  },
                                  child: Container(
                                    width: 24,
                                    height: 24,
                                    decoration: BoxDecoration(
                                      color: AppColors.primary,
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: Colors.white,
                                        width: 2,
                                      ),
                                    ),
                                    child: const Icon(
                                      Icons.add_rounded,
                                      color: Colors.white,
                                      size: 14,
                                    ),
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
                                      'PMDC · ${doctor.pmdcNumber}',
                                      style: const TextStyle(
                                        color: AppColors.primary,
                                        fontSize: 11,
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
                                style: textTheme.bodySmall?.copyWith(
                                  color: AppColors.ink,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${doctor.qualification} · ${doctor.experienceYears} yrs · ${doctor.rating} ★ (${doctor.reviewCount})',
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
                    _InfoRow(
                      icon: Icons.medical_services_outlined,
                      label: 'Specialty',
                      value: doctor.specialty,
                    ),
                    _InfoRow(
                      icon: Icons.phone_outlined,
                      label: 'Phone',
                      value: doctor.phone,
                    ),
                    _InfoRow(
                      icon: Icons.email_outlined,
                      label: 'Email',
                      value: doctor.email,
                    ),
                    _InfoRow(
                      icon: Icons.location_on_outlined,
                      label: 'City',
                      value: '${doctor.city}, Pakistan',
                    ),
                    const Divider(height: 20),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text(
                        'Accepting new bookings',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                      subtitle: Text(
                        doctor.acceptingBookings
                            ? 'Patients can request visits at your active clinics'
                            : 'Bookings paused temporarily',
                      ),
                      value: doctor.acceptingBookings,
                      onChanged: (value) {
                        HomeCareScope.read(context).updateDoctorProfile(
                          DoctorProfile(
                            id: doctor.id,
                            name: doctor.name,
                            email: doctor.email,
                            phone: doctor.phone,
                            pmdcNumber: doctor.pmdcNumber,
                            specialty: doctor.specialty,
                            title: doctor.title,
                            qualification: doctor.qualification,
                            experienceYears: doctor.experienceYears,
                            rating: doctor.rating,
                            reviewCount: doctor.reviewCount,
                            city: doctor.city,
                            baseFeePkr: doctor.baseFeePkr,
                            availabilityLabel: doctor.availabilityLabel,
                            photoUrl: doctor.photoUrl,
                            verificationStatus: doctor.verificationStatus,
                            rejectionReason: doctor.rejectionReason,
                            registrationFeePaid: doctor.registrationFeePaid,
                            registrationFeeRefunded:
                            doctor.registrationFeeRefunded,
                            acceptingBookings: value,
                            clinics: doctor.clinics,
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () =>
                                _openEditDoctorSheet(context, doctor),
                            child: const Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text('Edit Profile'),
                                SizedBox(width: 6),
                                Icon(Icons.edit_outlined, size: 15),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              minimumSize: const Size(0, 46),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                              ),
                            ),
                            onPressed: () {
                              Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) =>
                                      DoctorProfileScreen(doctor: doctor),
                                ),
                              );
                            },
                            child: const Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Flexible(
                                  child: Text(
                                    'Public View',
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                SizedBox(width: 5),
                                Icon(Icons.visibility_outlined, size: 16),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 18),

            // Account menu card
            Text('Practice & Account', style: textTheme.titleSmall),
            const SizedBox(height: 8),
            Card(
              child: Column(
                children: [
                  _MenuRow(
                    icon: Icons.verified_user_outlined,
                    title: 'PMDC & Verification Status',
                    trailingText: statusLabel,
                    onTap: () {
                      Navigator.of(context).pushNamed(
                        AppRoutes.doctorVerificationGate,
                      );
                    },
                  ),
                  const Divider(),
                  _MenuRow(
                    icon: Icons.notifications_none_rounded,
                    title: 'Notification Preferences',
                    onTap: () => _openNotificationPrefsSheet(context),
                  ),
                  const Divider(),
                  _MenuRow(
                    icon: Icons.help_outline_rounded,
                    title: 'FAQs, Support & Policies',
                    onTap: () => _openDoctorPoliciesSheet(context),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),

            // Account Actions card
            Text('Account Actions', style: textTheme.titleSmall),
            const SizedBox(height: 8),
            Card(
              child: Column(
                children: [
                  _MenuRow(
                    icon: Icons.lock_outline_rounded,
                    title: 'Change Password',
                    onTap: () => _openChangePasswordDialog(context),
                  ),
                  const Divider(),
                  Material(
                    color: Colors.transparent,
                    child: InkWell(
                      borderRadius: const BorderRadius.vertical(
                        bottom: Radius.circular(16),
                      ),
                      hoverColor: _dangerBg,
                      onTap: () => _confirmLogout(context),
                      child: const Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 15,
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.logout_rounded,
                              size: 20,
                              color: _dangerText,
                            ),
                            SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                'Log Out',
                                style: TextStyle(
                                  color: _dangerText,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            Icon(
                              Icons.chevron_right_rounded,
                              color: _dangerText,
                              size: 20,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EditDoctorProfileSheet extends StatefulWidget {
  const _EditDoctorProfileSheet({required this.doctor});

  final DoctorProfile doctor;

  @override
  State<_EditDoctorProfileSheet> createState() =>
      _EditDoctorProfileSheetState();
}

class _EditDoctorProfileSheetState extends State<_EditDoctorProfileSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _titleController;
  late final TextEditingController _qualificationController;
  late final TextEditingController _experienceController;
  late final TextEditingController _emailController;
  late final TextEditingController _phoneController;

  static const List<String> _specialties = [
    'Cardiology',
    'Dermatology',
    'Neurology',
    'Pediatrics',
    'Dentistry',
    'General Physician',
  ];

  late String _specialty;
  late String _city;

  @override
  void initState() {
    super.initState();
    final d = widget.doctor;
    _nameController = TextEditingController(text: d.name);
    _titleController = TextEditingController(text: d.title);
    _qualificationController = TextEditingController(text: d.qualification);
    _experienceController = TextEditingController(text: '${d.experienceYears}');
    _emailController = TextEditingController(text: d.email);
    _phoneController = TextEditingController(text: d.phone);
    _specialty = d.specialty;
    _city = d.city;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _titleController.dispose();
    _qualificationController.dispose();
    _experienceController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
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
                        'Select practice city',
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

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          18,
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
                    Text('Edit Doctor Profile', style: textTheme.headlineSmall),
                    const Spacer(),
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
                const SizedBox(height: 10),

                Text('Full name', style: textTheme.labelLarge),
                const SizedBox(height: 6),
                TextFormField(
                  controller: _nameController,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(
                    prefixIcon: Icon(Icons.person_outline_rounded),
                  ),
                  validator: (v) =>
                  (v == null || v.trim().length < 3)
                      ? 'Enter your full name.'
                      : null,
                ),
                const SizedBox(height: 12),

                Text('Professional title', style: textTheme.labelLarge),
                const SizedBox(height: 6),
                TextFormField(
                  controller: _titleController,
                  decoration: const InputDecoration(
                    hintText: 'e.g. Senior Consultant Cardiologist',
                    prefixIcon: Icon(Icons.badge_outlined),
                  ),
                  validator: (v) =>
                  (v == null || v.trim().length < 3)
                      ? 'Enter your clinical title.'
                      : null,
                ),
                const SizedBox(height: 12),

                Text('Qualifications', style: textTheme.labelLarge),
                const SizedBox(height: 6),
                TextFormField(
                  controller: _qualificationController,
                  decoration: const InputDecoration(
                    hintText: 'e.g. MBBS, FCPS (Cardiology)',
                    prefixIcon: Icon(Icons.school_outlined),
                  ),
                  validator: (v) =>
                  (v == null || v.trim().length < 3)
                      ? 'Enter your qualifications.'
                      : null,
                ),
                const SizedBox(height: 12),

                Text('Specialty', style: textTheme.labelLarge),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: _specialties.map((s) {
                    return ChoiceChip(
                      label: Text(s),
                      selected: s == _specialty,
                      onSelected: (_) => setState(() => _specialty = s),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 12),

                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Experience (yrs)', style: textTheme.labelLarge),
                          const SizedBox(height: 6),
                          TextFormField(
                            controller: _experienceController,
                            keyboardType: TextInputType.number,
                            validator: (v) {
                              final years = int.tryParse(v?.trim() ?? '');
                              if (years == null || years < 0 || years > 60) {
                                return '0–60';
                              }
                              return null;
                            },
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Practice city', style: textTheme.labelLarge),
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
                  ],
                ),
                const SizedBox(height: 12),

                Text('Email address', style: textTheme.labelLarge),
                const SizedBox(height: 6),
                TextFormField(
                  controller: _emailController,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(
                    prefixIcon: Icon(Icons.email_outlined),
                  ),
                  validator: (v) {
                    final email = v?.trim() ?? '';
                    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)) {
                      return 'Enter a valid email address.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),

                Text('Mobile number', style: textTheme.labelLarge),
                const SizedBox(height: 6),
                TextFormField(
                  controller: _phoneController,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(
                    prefixIcon: Icon(Icons.phone_outlined),
                  ),
                  validator: (v) {
                    final digits = (v ?? '').replaceAll(RegExp(r'\D'), '');
                    if (digits.length < 10) {
                      return 'Enter a valid Pakistan mobile number.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 18),

                ElevatedButton(
                  onPressed: () {
                    if (!(_formKey.currentState?.validate() ?? false)) return;
                    final d = widget.doctor;
                    Navigator.of(context).pop(
                      DoctorProfile(
                        id: d.id,
                        name: _nameController.text.trim(),
                        email: _emailController.text.trim().toLowerCase(),
                        phone: _phoneController.text.trim(),
                        pmdcNumber: d.pmdcNumber,
                        specialty: _specialty,
                        title: _titleController.text.trim(),
                        qualification: _qualificationController.text.trim(),
                        experienceYears: int.parse(
                          _experienceController.text.trim(),
                        ),
                        rating: d.rating,
                        reviewCount: d.reviewCount,
                        city: _city,
                        baseFeePkr: d.baseFeePkr,
                        availabilityLabel: d.availabilityLabel,
                        photoUrl: d.photoUrl,
                        verificationStatus: d.verificationStatus,
                        rejectionReason: d.rejectionReason,
                        registrationFeePaid: d.registrationFeePaid,
                        registrationFeeRefunded: d.registrationFeeRefunded,
                        acceptingBookings: d.acceptingBookings,
                        clinics: d.clinics,
                      ),
                    );
                  },
                  child: const Text('Save Profile Changes'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DoctorPasswordDialog extends StatefulWidget {
  const _DoctorPasswordDialog();

  @override
  State<_DoctorPasswordDialog> createState() => _DoctorPasswordDialogState();
}

class _DoctorPasswordDialogState extends State<_DoctorPasswordDialog> {
  final _formKey = GlobalKey<FormState>();
  final _currentController = TextEditingController();
  final _newController = TextEditingController();
  final _confirmController = TextEditingController();

  @override
  void dispose() {
    _currentController.dispose();
    _newController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: AppColors.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: const Text('Change Password'),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextFormField(
              controller: _currentController,
              obscureText: true,
              decoration: const InputDecoration(
                hintText: 'Current password',
                prefixIcon: Icon(Icons.lock_outline_rounded),
              ),
              validator: (v) =>
              (v == null || v.trim().length < 8)
                  ? 'Enter your current password.'
                  : null,
            ),
            const SizedBox(height: 10),
            TextFormField(
              controller: _newController,
              obscureText: true,
              decoration: const InputDecoration(
                hintText: 'New password (min 8 chars)',
                prefixIcon: Icon(Icons.lock_outline_rounded),
              ),
              validator: (v) =>
              (v == null || v.trim().length < 8)
                  ? 'Min 8 characters.'
                  : null,
            ),
            const SizedBox(height: 10),
            TextFormField(
              controller: _confirmController,
              obscureText: true,
              decoration: const InputDecoration(
                hintText: 'Confirm new password',
                prefixIcon: Icon(Icons.lock_outline_rounded),
              ),
              validator: (v) =>
              v != _newController.text ? 'Passwords do not match.' : null,
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text(
            'Cancel',
            style: TextStyle(color: AppColors.mutedText),
          ),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(minimumSize: const Size(0, 42)),
          onPressed: () {
            if (!(_formKey.currentState?.validate() ?? false)) return;
            Navigator.of(context).pop(true);
          },
          child: const Text('Update'),
        ),
      ],
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          Icon(icon, size: 17, color: AppColors.primary),
          const SizedBox(width: 10),
          SizedBox(
            width: 68,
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

class _MenuRow extends StatelessWidget {
  const _MenuRow({
    required this.icon,
    required this.title,
    required this.onTap,
    this.trailingText,
  });

  final IconData icon;
  final String title;
  final VoidCallback onTap;
  final String? trailingText;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
        child: Row(
          children: [
            Icon(icon, size: 20, color: AppColors.primary),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                title,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            if (trailingText != null) ...[
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: AppColors.softTint,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  trailingText!,
                  style: const TextStyle(
                    color: AppColors.primary,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: 6),
            ],
            const Icon(
              Icons.chevron_right_rounded,
              color: AppColors.mutedText,
              size: 20,
            ),
          ],
        ),
      ),
    );
  }
}

class _PolicyItem extends StatelessWidget {
  const _PolicyItem({
    required this.title,
    required this.body,
  });

  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 4),
          Text(
            body,
            style: textTheme.bodySmall?.copyWith(color: AppColors.mutedText),
          ),
        ],
      ),
    );
  }
}