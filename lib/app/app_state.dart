import 'package:material_ui/material_ui.dart';

import '../core/constants/pakistan_cities.dart';
import '../shared/models/home_care_models.dart';

class HomeCareState extends ChangeNotifier {
  HomeCareState() {
    _doctors = _seedDoctors();
    _appointments = _seedAppointments();
    _notifications = [
      'Dr. Ahmed Raza approved your appointment request at Shaukat Khanum Clinic. Tap Pay Now to confirm.',
      'Reminder emails will be sent to your registered email address 24 hours before confirmed visits.',
    ];
  }

  PatientProfile? _currentPatient;
  DoctorProfile? _currentDoctor;
  String _selectedCity = PakistanCities.defaultCity;

  late List<DoctorProfile> _doctors;
  late List<Appointment> _appointments;
  late List<String> _notifications;
  final Set<String> _savedDoctorIds = {'doc_001'};

  PatientProfile? get currentPatient => _currentPatient;
  DoctorProfile? get currentDoctor => _currentDoctor;
  String get selectedCity => _selectedCity;

  List<DoctorProfile> get doctors => List.unmodifiable(_doctors);
  List<Appointment> get appointments => List.unmodifiable(_appointments);
  List<String> get notifications => List.unmodifiable(_notifications);
  Set<String> get savedDoctorIds => Set.unmodifiable(_savedDoctorIds);

  bool isDoctorSaved(String doctorId) => _savedDoctorIds.contains(doctorId);

  DoctorProfile? findDoctorById(String doctorId) {
    for (final doctor in _doctors) {
      if (doctor.id == doctorId) return doctor;
    }
    return null;
  }

  List<DoctorProfile> get savedDoctors =>
      _doctors.where((d) => _savedDoctorIds.contains(d.id)).toList();

  // ---- Patient Auth & Profile ----

  void signInPatient(PatientProfile profile) {
    _currentPatient = profile;
    _selectedCity = profile.city;
    notifyListeners();
  }

  void updatePatientProfile(PatientProfile updated) {
    _currentPatient = updated;
    _selectedCity = updated.city;
    notifyListeners();
  }

  void setSelectedCity(String city) {
    _selectedCity = city;
    if (_currentPatient != null) {
      _currentPatient = _currentPatient!.copyWith(city: city);
    }
    notifyListeners();
  }

  void toggleSavedDoctor(String doctorId) {
    if (_savedDoctorIds.contains(doctorId)) {
      _savedDoctorIds.remove(doctorId);
    } else {
      _savedDoctorIds.add(doctorId);
    }
    notifyListeners();
  }

  void signOutPatient() {
    _currentPatient = null;
    _selectedCity = PakistanCities.defaultCity;
    notifyListeners();
  }

  // ---- Doctor Auth & Profile ----

  void signInDoctor(DoctorProfile doctor) {
    _currentDoctor = doctor;
    notifyListeners();
  }

  void updateDoctorProfile(DoctorProfile updated) {
    _currentDoctor = updated;
    notifyListeners();
  }

  void signOutDoctor() {
    _currentDoctor = null;
    notifyListeners();
  }

  // ---- Appointments & Payments ----

  Appointment requestAppointment({
    required DoctorProfile doctor,
    required HospitalClinic clinic,
    required String dateIso,
    required String timeSlotPkt,
    String? visitReason,
  }) {
    final now = DateTime.now();
    final trimmedReason = visitReason?.trim();

    final appointment = Appointment(
      id: 'apt_${now.millisecondsSinceEpoch}',
      patientId: _currentPatient?.id ?? 'pat_001',
      doctorId: doctor.id,
      doctorName: doctor.name,
      doctorTitle: doctor.title,
      doctorQualification: doctor.qualification,
      doctorPhotoUrl: doctor.photoUrl,
      clinicId: clinic.id,
      hospitalName: clinic.name,
      address: clinic.address,
      city: clinic.city,
      requestedAtPkt: now,
      expiresAtPkt: now.add(const Duration(hours: 24)),
      dateIso: dateIso,
      timeSlotPkt: timeSlotPkt,
      feePkr: clinic.feePkr,
      visitReason: (trimmedReason == null || trimmedReason.isEmpty)
          ? null
          : trimmedReason,
      status: AppointmentStatus.requested,
      paid: false,
    );

    _appointments = [appointment, ..._appointments];
    _notifications = [
      'Appointment request sent to ${doctor.name} (${clinic.name}). Payment is not required until approved.',
      ..._notifications,
    ];
    notifyListeners();
    return appointment;
  }

  void payForAppointment(String appointmentId) {
    _appointments = _appointments.map((apt) {
      if (apt.id != appointmentId || apt.status != AppointmentStatus.approved) {
        return apt;
      }
      return _copyAppointment(
        apt,
        status: AppointmentStatus.confirmed,
        paid: true,
      );
    }).toList();
    _notifications = [
      'Payment confirmed! Your appointment is booked and an email reminder is scheduled.',
      ..._notifications,
    ];
    notifyListeners();
  }

  void cancelAppointment(
      String appointmentId, {
        required CancelledBy by,
      }) {
    _appointments = _appointments.map((apt) {
      if (apt.id != appointmentId) return apt;
      return _copyAppointment(
        apt,
        status: AppointmentStatus.cancelled,
        cancelledBy: by,
      );
    }).toList();
    notifyListeners();
  }

  void approveAppointment(String appointmentId) {
    _appointments = _appointments.map((apt) {
      if (apt.id != appointmentId) return apt;
      return _copyAppointment(apt, status: AppointmentStatus.approved);
    }).toList();
    notifyListeners();
  }

  void completeAppointment(String appointmentId) {
    _appointments = _appointments.map((apt) {
      if (apt.id != appointmentId) return apt;
      return _copyAppointment(apt, status: AppointmentStatus.completed);
    }).toList();
    notifyListeners();
  }

  void markNoShow(String appointmentId) {
    _appointments = _appointments.map((apt) {
      if (apt.id != appointmentId) return apt;
      return _copyAppointment(apt, status: AppointmentStatus.noShow);
    }).toList();
    notifyListeners();
  }

  PayoutSummary get doctorPayoutSummary {
    int gross = 0;
    double refunds = 0;

    for (final apt in _appointments) {
      if (apt.paid &&
          (apt.status == AppointmentStatus.confirmed ||
              apt.status == AppointmentStatus.completed ||
              apt.status == AppointmentStatus.noShow)) {
        gross += apt.feePkr;
      }
      if (apt.paid && apt.status == AppointmentStatus.cancelled) {
        refunds += apt.patientRefundPkr;
      }
    }

    final commission = gross * Appointment.platformCommissionRate;
    final net = (gross - commission).clamp(0, double.infinity).toDouble();

    return PayoutSummary(
      nextPayoutDateLabel: 'Every Monday (Automatic Bank Transfer)',
      grossBookingsPkr: gross,
      platformCommissionPkr: commission,
      refundAdjustmentsPkr: refunds,
      netPayoutPkr: net,
      maskedBankAccount: 'HBL •••• 4821',
    );
  }

  Appointment _copyAppointment(
      Appointment source, {
        AppointmentStatus? status,
        bool? paid,
        CancelledBy? cancelledBy,
      }) {
    return Appointment(
      id: source.id,
      patientId: source.patientId,
      doctorId: source.doctorId,
      doctorName: source.doctorName,
      doctorTitle: source.doctorTitle,
      doctorQualification: source.doctorQualification,
      doctorPhotoUrl: source.doctorPhotoUrl,
      clinicId: source.clinicId,
      hospitalName: source.hospitalName,
      address: source.address,
      city: source.city,
      requestedAtPkt: source.requestedAtPkt,
      expiresAtPkt: source.expiresAtPkt,
      dateIso: source.dateIso,
      timeSlotPkt: source.timeSlotPkt,
      feePkr: source.feePkr,
      visitReason: source.visitReason,
      status: status ?? source.status,
      paid: paid ?? source.paid,
      cancelledBy: cancelledBy ?? source.cancelledBy,
    );
  }

  // ---- Demo Seed Data ----

  List<DoctorProfile> _seedDoctors() {
    return const [
      DoctorProfile(
        id: 'doc_001',
        name: 'Dr. Ahmed Raza',
        email: 'ahmed.raza@homecare.pk',
        phone: '+92 300 4112233',
        pmdcNumber: 'PMDC-54120-P',
        specialty: 'Cardiology',
        title: 'Senior Consultant Cardiologist',
        qualification: 'MBBS, FCPS (Cardiology)',
        experienceYears: 14,
        rating: 4.9,
        reviewCount: 218,
        city: 'Lahore',
        baseFeePkr: 3000,
        availabilityLabel: 'Today · 10:30 AM PKT',
        verificationStatus: VerificationStatus.approved,
        registrationFeePaid: true,
        clinics: [
          HospitalClinic(
            id: 'cl_001a',
            name: 'Doctors Hospital & Medical Centre',
            address: '152-G/1 Canal Bank, Johar Town, Lahore',
            city: 'Lahore',
            feePkr: 3000,
            daysLabel: 'Mon–Sat',
            hoursLabel: '10:00 AM – 2:00 PM',
            slotsPkt: ['10:30 AM', '11:30 AM', '12:30 PM', '1:30 PM'],
            closedWeekday: 'Sun',
          ),
          HospitalClinic(
            id: 'cl_001b',
            name: 'Hameed Latif Hospital',
            address: '14 Abu Bakar Block, New Garden Town, Lahore',
            city: 'Lahore',
            feePkr: 3500,
            daysLabel: 'Mon–Fri',
            hoursLabel: '5:00 PM – 8:00 PM',
            slotsPkt: ['5:00 PM', '6:00 PM', '7:00 PM'],
            closedWeekday: 'Sat',
          ),
        ],
      ),
      DoctorProfile(
        id: 'doc_002',
        name: 'Dr. Sara Mehmood',
        email: 'sara.mehmood@homecare.pk',
        phone: '+92 321 5544332',
        pmdcNumber: 'PMDC-61984-P',
        specialty: 'Dermatology',
        title: 'Consultant Dermatologist',
        qualification: 'MBBS, FCPS (Dermatology)',
        experienceYears: 9,
        rating: 4.8,
        reviewCount: 164,
        city: 'Lahore',
        baseFeePkr: 2500,
        availabilityLabel: 'Today · 4:00 PM PKT',
        verificationStatus: VerificationStatus.approved,
        registrationFeePaid: true,
        clinics: [
          HospitalClinic(
            id: 'cl_002a',
            name: 'Evercare Hospital Lahore',
            address: 'D1 Commercial, Nespak Society, Lahore',
            city: 'Lahore',
            feePkr: 2500,
            daysLabel: 'Mon–Sat',
            hoursLabel: '3:00 PM – 7:00 PM',
            slotsPkt: ['3:30 PM', '4:00 PM', '5:00 PM', '6:00 PM'],
            closedWeekday: 'Sun',
          ),
          HospitalClinic(
            id: 'cl_002b',
            name: 'DHA Medical Centre',
            address: 'Phase 5 Commercial, DHA, Lahore',
            city: 'Lahore',
            feePkr: 3000,
            daysLabel: 'Tue–Sat',
            hoursLabel: '11:00 AM – 2:00 PM',
            slotsPkt: ['11:00 AM', '12:00 PM', '1:00 PM'],
            closedWeekday: 'Mon',
          ),
        ],
      ),
      DoctorProfile(
        id: 'doc_003',
        name: 'Dr. Bilal Qureshi',
        email: 'bilal.qureshi@homecare.pk',
        phone: '+92 333 9988776',
        pmdcNumber: 'PMDC-48219-S',
        specialty: 'Neurology',
        title: 'Consultant Neurologist',
        qualification: 'MBBS, FCPS (Neurology)',
        experienceYears: 12,
        rating: 4.9,
        reviewCount: 132,
        city: 'Karachi',
        baseFeePkr: 3500,
        availabilityLabel: 'Tomorrow · 11:00 AM PKT',
        verificationStatus: VerificationStatus.approved,
        registrationFeePaid: true,
        clinics: [
          HospitalClinic(
            id: 'cl_003a',
            name: 'South City Hospital',
            address: 'St-1 Shahrah-e-Firdousi, Clifton, Karachi',
            city: 'Karachi',
            feePkr: 3500,
            daysLabel: 'Mon–Sat',
            hoursLabel: '10:00 AM – 1:00 PM',
            slotsPkt: ['10:30 AM', '11:00 AM', '12:00 PM'],
            closedWeekday: 'Sun',
          ),
          HospitalClinic(
            id: 'cl_003b',
            name: 'Ziauddin Hospital Clifton',
            address: '4/B Shahrah-e-Ghalib, Block 6 Clifton, Karachi',
            city: 'Karachi',
            feePkr: 4000,
            daysLabel: 'Mon–Thu',
            hoursLabel: '6:00 PM – 8:30 PM',
            slotsPkt: ['6:00 PM', '7:00 PM', '8:00 PM'],
            closedWeekday: 'Fri',
          ),
        ],
      ),
      DoctorProfile(
        id: 'doc_004',
        name: 'Dr. Hina Farooq',
        email: 'hina.farooq@homecare.pk',
        phone: '+92 345 1122990',
        pmdcNumber: 'PMDC-70312-I',
        specialty: 'Pediatrics',
        title: 'Child Specialist & Pediatrician',
        qualification: 'MBBS, DCH, FCPS (Pediatrics)',
        experienceYears: 10,
        rating: 4.8,
        reviewCount: 189,
        city: 'Islamabad',
        baseFeePkr: 2200,
        availabilityLabel: 'Today · 5:30 PM PKT',
        verificationStatus: VerificationStatus.approved,
        registrationFeePaid: true,
        clinics: [
          HospitalClinic(
            id: 'cl_004a',
            name: 'Maroof International Hospital',
            address: '10th Avenue, F-10 Markaz, Islamabad',
            city: 'Islamabad',
            feePkr: 2200,
            daysLabel: 'Mon–Sat',
            hoursLabel: '4:00 PM – 8:00 PM',
            slotsPkt: ['4:30 PM', '5:30 PM', '6:30 PM', '7:30 PM'],
            closedWeekday: 'Sun',
          ),
          HospitalClinic(
            id: 'cl_004b',
            name: 'Shifa Clinic F-7',
            address: 'Jinnah Super Market, F-7, Islamabad',
            city: 'Islamabad',
            feePkr: 2700,
            daysLabel: 'Mon–Fri',
            hoursLabel: '11:00 AM – 2:00 PM',
            slotsPkt: ['11:00 AM', '12:00 PM', '1:00 PM'],
            closedWeekday: 'Sat',
          ),
        ],
      ),
      DoctorProfile(
        id: 'doc_005',
        name: 'Dr. Usman Tariq',
        email: 'usman.tariq@homecare.pk',
        phone: '+92 301 7766554',
        pmdcNumber: 'PMDC-66510-P',
        specialty: 'Dentistry',
        title: 'Restorative & Cosmetic Dentist',
        qualification: 'BDS, FCPS (Operative Dentistry)',
        experienceYears: 8,
        rating: 4.7,
        reviewCount: 97,
        city: 'Sargodha',
        baseFeePkr: 1500,
        availabilityLabel: 'Today · 6:00 PM PKT',
        verificationStatus: VerificationStatus.approved,
        registrationFeePaid: true,
        clinics: [
          HospitalClinic(
            id: 'cl_005a',
            name: 'Sargodha Dental & Implant Centre',
            address: 'University Road, Satellite Town, Sargodha',
            city: 'Sargodha',
            feePkr: 1500,
            daysLabel: 'Mon–Sat',
            hoursLabel: '4:00 PM – 9:00 PM',
            slotsPkt: ['4:30 PM', '6:00 PM', '7:00 PM', '8:00 PM'],
            closedWeekday: 'Sun',
          ),
          HospitalClinic(
            id: 'cl_005b',
            name: 'Cantonment Medical Complex',
            address: 'Club Road, Cantonment, Sargodha',
            city: 'Sargodha',
            feePkr: 2000,
            daysLabel: 'Mon–Fri',
            hoursLabel: '10:00 AM – 1:00 PM',
            slotsPkt: ['10:00 AM', '11:00 AM', '12:00 PM'],
            closedWeekday: 'Sat',
          ),
        ],
      ),
      DoctorProfile(
        id: 'doc_006',
        name: 'Dr. Kamran Siddiqui',
        email: 'kamran.siddiqui@homecare.pk',
        phone: '+92 302 8899001',
        pmdcNumber: 'PMDC-51208-P',
        specialty: 'General Physician',
        title: 'Internal Medicine & Family Physician',
        qualification: 'MBBS, FCPS (Medicine)',
        experienceYears: 16,
        rating: 4.9,
        reviewCount: 274,
        city: 'Rawalpindi',
        baseFeePkr: 1800,
        availabilityLabel: 'Today · 12:00 PM PKT',
        verificationStatus: VerificationStatus.approved,
        registrationFeePaid: true,
        clinics: [
          HospitalClinic(
            id: 'cl_006a',
            name: 'Bahria International Clinic',
            address: 'Civic Center, Phase 4, Bahria Town, Rawalpindi',
            city: 'Rawalpindi',
            feePkr: 1800,
            daysLabel: 'Mon–Sat',
            hoursLabel: '10:00 AM – 2:00 PM',
            slotsPkt: ['10:30 AM', '12:00 PM', '1:00 PM'],
            closedWeekday: 'Sun',
          ),
          HospitalClinic(
            id: 'cl_006b',
            name: 'Saddar Health Care Hospital',
            address: 'Bank Road, Saddar, Rawalpindi',
            city: 'Rawalpindi',
            feePkr: 2200,
            daysLabel: 'Mon–Fri',
            hoursLabel: '5:30 PM – 8:30 PM',
            slotsPkt: ['5:30 PM', '6:30 PM', '7:30 PM'],
            closedWeekday: 'Sat',
          ),
        ],
      ),
    ];
  }

  List<Appointment> _seedAppointments() {
    final now = DateTime.now();

    return [
      Appointment(
        id: 'apt_101',
        patientId: 'pat_001',
        doctorId: 'doc_001',
        doctorName: 'Dr. Ahmed Raza',
        doctorTitle: 'Senior Consultant Cardiologist',
        doctorQualification: 'MBBS, FCPS (Cardiology)',
        clinicId: 'cl_001a',
        hospitalName: 'Doctors Hospital & Medical Centre',
        address: '152-G/1 Canal Bank, Johar Town, Lahore',
        city: 'Lahore',
        requestedAtPkt: now.subtract(const Duration(hours: 3)),
        expiresAtPkt: now.add(const Duration(hours: 21)),
        dateIso: _formatDateIso(now.add(const Duration(days: 1))),
        timeSlotPkt: '11:30 AM',
        feePkr: 3000,
        visitReason: 'Routine blood pressure & ECG follow-up',
        status: AppointmentStatus.approved,
        paid: false,
      ),
      Appointment(
        id: 'apt_102',
        patientId: 'pat_001',
        doctorId: 'doc_002',
        doctorName: 'Dr. Sara Mehmood',
        doctorTitle: 'Consultant Dermatologist',
        doctorQualification: 'MBBS, FCPS (Dermatology)',
        clinicId: 'cl_002b',
        hospitalName: 'DHA Medical Centre',
        address: 'Phase 5 Commercial, DHA, Lahore',
        city: 'Lahore',
        requestedAtPkt: now.subtract(const Duration(hours: 1)),
        expiresAtPkt: now.add(const Duration(hours: 23)),
        dateIso: _formatDateIso(now.add(const Duration(days: 2))),
        timeSlotPkt: '12:00 PM',
        feePkr: 3000,
        visitReason: 'Seasonal skin allergy checkup',
        status: AppointmentStatus.requested,
        paid: false,
      ),
      Appointment(
        id: 'apt_103',
        patientId: 'pat_001',
        doctorId: 'doc_006',
        doctorName: 'Dr. Kamran Siddiqui',
        doctorTitle: 'Internal Medicine & Family Physician',
        doctorQualification: 'MBBS, FCPS (Medicine)',
        clinicId: 'cl_006a',
        hospitalName: 'Bahria International Clinic',
        address: 'Civic Center, Phase 4, Bahria Town, Rawalpindi',
        city: 'Rawalpindi',
        requestedAtPkt: now.subtract(const Duration(days: 6)),
        expiresAtPkt: now.subtract(const Duration(days: 5)),
        dateIso: _formatDateIso(now.subtract(const Duration(days: 4))),
        timeSlotPkt: '12:00 PM',
        feePkr: 1800,
        visitReason: 'Annual general wellness checkup',
        status: AppointmentStatus.completed,
        paid: true,
      ),
    ];
  }

  String _formatDateIso(DateTime dt) {
    final y = dt.year.toString().padLeft(4, '0');
    final m = dt.month.toString().padLeft(2, '0');
    final d = dt.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }
}

class HomeCareScope extends InheritedNotifier<HomeCareState> {
  const HomeCareScope({
    super.key,
    required HomeCareState super.notifier,
    required super.child,
  });

  /// Subscribes the calling widget to state updates (use inside build()).
  static HomeCareState of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<HomeCareScope>();
    assert(scope != null, 'No HomeCareScope found above this widget.');
    return scope!.notifier!;
  }

  /// Reads state without subscribing to rebuilds (use inside button callbacks).
  static HomeCareState read(BuildContext context) {
    final scope = context.getInheritedWidgetOfExactType<HomeCareScope>();
    assert(scope != null, 'No HomeCareScope found above this widget.');
    return scope!.notifier!;
  }
}