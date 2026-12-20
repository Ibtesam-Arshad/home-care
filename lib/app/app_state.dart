import 'package:material_ui/material_ui.dart';

import '../core/constants/pakistan_cities.dart';
import '../shared/models/home_care_models.dart';

class PayoutHistoryEntry {
  const PayoutHistoryEntry({
    required this.id,
    required this.period,
    required this.amount,
    required this.visits,
    required this.status,
  });

  final String id;
  final String period;
  final String amount;
  final String visits;
  final String status;
}

class HomeCareState extends ChangeNotifier {
  HomeCareState() {
    _doctors = _seedDoctors();
    _appointments = _seedAppointments();
    _notifications = [
      'Dr. Ahmed Raza approved your appointment request at Doctors Hospital & Medical Centre. Tap Pay Now to confirm.',
      'Reminder emails will be sent to your registered email address 24 hours before confirmed visits.',
    ];
    _doctorNotifications = [
      'New cardiology request from Ayesha Tariq at Doctors Hospital & Medical Centre.',
      'Weekly payout of PKR 5,700 was transferred to HBL •••• 4821.',
    ];
    _payoutHistory = const [
      PayoutHistoryEntry(
        id: 'pay_003',
        period: 'Mon, Dec 14 · Weekly Batch',
        amount: 'PKR 5,700',
        visits: '2 completed visits (after 5% fee)',
        status: 'Paid',
      ),
      PayoutHistoryEntry(
        id: 'pay_002',
        period: 'Mon, Dec 07 · Weekly Batch',
        amount: 'PKR 8,550',
        visits: '3 completed visits (after 5% fee)',
        status: 'Paid',
      ),
      PayoutHistoryEntry(
        id: 'pay_001',
        period: 'Mon, Nov 30 · Weekly Batch',
        amount: 'PKR 6,175',
        visits: '2 completed visits (after 5% fee)',
        status: 'Paid',
      ),
    ];
  }

  PatientProfile? _currentPatient;
  DoctorProfile? _currentDoctor;
  String _selectedCity = PakistanCities.defaultCity;

  late List<DoctorProfile> _doctors;
  late List<Appointment> _appointments;
  late List<String> _notifications;
  late List<String> _doctorNotifications;
  late List<PayoutHistoryEntry> _payoutHistory;
  final Set<String> _savedDoctorIds = {'doc_001'};

  // Doctor notification preferences (demo state)
  bool _doctorBookingAlerts = true;
  bool _doctorPayoutAlerts = true;
  bool _doctorEmailSummary = true;

  // Doctor payout bank account (demo state)
  String _bankName = 'HBL (Habib Bank Limited)';
  String _accountTitle = 'Dr. Ahmed Raza';
  String _ibanFull = 'PK36HABB0012345678904821';

  PatientProfile? get currentPatient => _currentPatient;
  DoctorProfile? get currentDoctor => _currentDoctor;
  String get selectedCity => _selectedCity;

  List<DoctorProfile> get doctors => List.unmodifiable(_doctors);
  List<Appointment> get appointments => List.unmodifiable(_appointments);
  List<String> get notifications => List.unmodifiable(_notifications);
  List<String> get doctorNotifications =>
      List.unmodifiable(_doctorNotifications);
  List<PayoutHistoryEntry> get doctorPayoutHistory =>
      List.unmodifiable(_payoutHistory);
  Set<String> get savedDoctorIds => Set.unmodifiable(_savedDoctorIds);

  bool get doctorBookingAlerts => _doctorBookingAlerts;
  bool get doctorPayoutAlerts => _doctorPayoutAlerts;
  bool get doctorEmailSummary => _doctorEmailSummary;

  String get doctorBankName => _bankName;
  String get doctorAccountTitle => _accountTitle;
  String get doctorIbanFull => _ibanFull;
  String get doctorMaskedBankAccount {
    final cleaned = _ibanFull.replaceAll(RegExp(r'\s+'), '');
    final last4 = cleaned.length >= 4
        ? cleaned.substring(cleaned.length - 4)
        : cleaned;
    final shortBank = _bankName.split(' ').first;
    return '$shortBank •••• $last4';
  }

  bool isDoctorSaved(String doctorId) => _savedDoctorIds.contains(doctorId);

  DoctorProfile? findDoctorById(String doctorId) {
    for (final doctor in _doctors) {
      if (doctor.id == doctorId) return doctor;
    }
    return null;
  }

  List<DoctorProfile> get savedDoctors =>
      _doctors.where((d) => _savedDoctorIds.contains(d.id)).toList();

  String patientNameFor(String patientId) {
    if (_currentPatient != null && _currentPatient!.id == patientId) {
      return _currentPatient!.name;
    }
    switch (patientId) {
      case 'pat_001':
        return _currentPatient?.name ?? 'Ali Khan';
      case 'pat_002':
        return 'Ayesha Tariq';
      case 'pat_003':
        return 'Hamza Siddiqui';
      case 'pat_004':
        return 'Zainab Farooq';
      default:
        return 'Patient';
    }
  }

  List<Appointment> appointmentsForDoctor(String doctorId) {
    return _appointments.where((a) => a.doctorId == doctorId).toList();
  }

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

  // ---- Doctor Auth, Profile, Schedule & Bank ----

  void signInDoctor(DoctorProfile doctor) {
    _currentDoctor = doctor;
    _accountTitle = doctor.name;
    notifyListeners();
  }

  void updateDoctorProfile(DoctorProfile updated) {
    _currentDoctor = updated;
    final idx = _doctors.indexWhere((d) => d.id == updated.id);
    if (idx != -1) {
      _doctors = [
        for (int i = 0; i < _doctors.length; i++)
          if (i == idx) updated else _doctors[i],
      ];
    } else if (updated.verificationStatus == VerificationStatus.approved) {
      _doctors = [updated, ..._doctors];
    }
    notifyListeners();
  }

  void addClinicForCurrentDoctor(HospitalClinic clinic) {
    final current = _currentDoctor ?? _doctors.first;
    final updatedClinics = [...current.clinics, clinic];
    _saveUpdatedClinics(current, updatedClinics);
  }

  void updateClinicForCurrentDoctor(HospitalClinic updatedClinic) {
    final current = _currentDoctor ?? _doctors.first;
    final updatedClinics = current.clinics
        .map((c) => c.id == updatedClinic.id ? updatedClinic : c)
        .toList();
    _saveUpdatedClinics(current, updatedClinics);
  }

  void removeClinicForCurrentDoctor(String clinicId) {
    final current = _currentDoctor ?? _doctors.first;
    final updatedClinics =
    current.clinics.where((c) => c.id != clinicId).toList();
    _saveUpdatedClinics(current, updatedClinics);
  }

  void toggleClinicActiveForCurrentDoctor(String clinicId) {
    final current = _currentDoctor ?? _doctors.first;
    final updatedClinics = current.clinics.map((c) {
      if (c.id != clinicId) return c;
      return HospitalClinic(
        id: c.id,
        name: c.name,
        address: c.address,
        city: c.city,
        feePkr: c.feePkr,
        daysLabel: c.daysLabel,
        hoursLabel: c.hoursLabel,
        slotsPkt: c.slotsPkt,
        closedWeekday: c.closedWeekday,
        isActive: !c.isActive,
      );
    }).toList();
    _saveUpdatedClinics(current, updatedClinics);
  }

  void _saveUpdatedClinics(
      DoctorProfile current,
      List<HospitalClinic> clinics,
      ) {
    final activeClinics = clinics.where((c) => c.isActive).toList();
    final lowestFee = activeClinics.isNotEmpty
        ? activeClinics
        .map((c) => c.feePkr)
        .reduce((a, b) => a < b ? a : b)
        : (clinics.isNotEmpty ? clinics.first.feePkr : current.baseFeePkr);

    final nextSlotLabel = activeClinics.isNotEmpty &&
        activeClinics.first.slotsPkt.isNotEmpty
        ? 'Today · ${activeClinics.first.slotsPkt.first} PKT'
        : 'No active slots';

    updateDoctorProfile(
      DoctorProfile(
        id: current.id,
        name: current.name,
        email: current.email,
        phone: current.phone,
        pmdcNumber: current.pmdcNumber,
        specialty: current.specialty,
        title: current.title,
        qualification: current.qualification,
        experienceYears: current.experienceYears,
        rating: current.rating,
        reviewCount: current.reviewCount,
        city: current.city,
        baseFeePkr: lowestFee,
        availabilityLabel: nextSlotLabel,
        photoUrl: current.photoUrl,
        verificationStatus: current.verificationStatus,
        rejectionReason: current.rejectionReason,
        registrationFeePaid: current.registrationFeePaid,
        registrationFeeRefunded: current.registrationFeeRefunded,
        acceptingBookings: current.acceptingBookings,
        clinics: clinics,
      ),
    );
  }

  void updateDoctorNotificationPrefs({
    bool? bookingAlerts,
    bool? payoutAlerts,
    bool? emailSummary,
  }) {
    if (bookingAlerts != null) _doctorBookingAlerts = bookingAlerts;
    if (payoutAlerts != null) _doctorPayoutAlerts = payoutAlerts;
    if (emailSummary != null) _doctorEmailSummary = emailSummary;
    notifyListeners();
  }

  void updateDoctorBankAccount({
    required String bankName,
    required String accountTitle,
    required String iban,
  }) {
    _bankName = bankName.trim();
    _accountTitle = accountTitle.trim();
    _ibanFull = iban.trim().toUpperCase();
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
    _doctorNotifications = [
      'New request from ${patientNameFor(appointment.patientId)} at ${clinic.name} ($dateIso · $timeSlotPkt PKT).',
      ..._doctorNotifications,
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
      return _copyAppointment(
        apt,
        status: AppointmentStatus.completed,
        paid: true,
      );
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

  PayoutSummary payoutSummaryForDoctor(String doctorId) {
    final docAppointments = appointmentsForDoctor(doctorId);
    int gross = 0;
    double refunds = 0;

    for (final apt in docAppointments) {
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
      maskedBankAccount: doctorMaskedBankAccount,
    );
  }

  PayoutSummary get doctorPayoutSummary =>
      payoutSummaryForDoctor(_currentDoctor?.id ?? _doctors.first.id);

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
            address: '152-G/1 Canal Bank, Johar Town',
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
            address: '14 Abu Bakar Block, New Garden Town',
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
            address: 'D1 Commercial, Nespak Society',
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
            address: 'Phase 5 Commercial, DHA',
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
            address: 'St-1 Shahrah-e-Firdousi, Clifton',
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
            address: '4/B Shahrah-e-Ghalib, Block 6 Clifton',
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
            address: '10th Avenue, F-10 Markaz',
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
            address: 'Jinnah Super Market, F-7',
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
            address: 'University Road, Satellite Town',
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
            address: 'Club Road, Cantonment',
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
            address: 'Civic Center, Phase 4, Bahria Town',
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
            address: 'Bank Road, Saddar',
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
      // Dr. Ahmed Raza's Cardiology appointments
      Appointment(
        id: 'apt_100',
        patientId: 'pat_002',
        doctorId: 'doc_001',
        doctorName: 'Dr. Ahmed Raza',
        doctorTitle: 'Senior Consultant Cardiologist',
        doctorQualification: 'MBBS, FCPS (Cardiology)',
        clinicId: 'cl_001b',
        hospitalName: 'Hameed Latif Hospital',
        address: '14 Abu Bakar Block, New Garden Town',
        city: 'Lahore',
        requestedAtPkt: now.subtract(const Duration(hours: 2)),
        expiresAtPkt: now.add(const Duration(hours: 22)),
        dateIso: _formatDateIso(now.add(const Duration(days: 1))),
        timeSlotPkt: '6:00 PM',
        feePkr: 3500,
        visitReason: 'Mild chest tightness & cholesterol review',
        status: AppointmentStatus.requested,
        paid: false,
      ),
      Appointment(
        id: 'apt_101',
        patientId: 'pat_001',
        doctorId: 'doc_001',
        doctorName: 'Dr. Ahmed Raza',
        doctorTitle: 'Senior Consultant Cardiologist',
        doctorQualification: 'MBBS, FCPS (Cardiology)',
        clinicId: 'cl_001a',
        hospitalName: 'Doctors Hospital & Medical Centre',
        address: '152-G/1 Canal Bank, Johar Town',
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
        id: 'apt_104',
        patientId: 'pat_003',
        doctorId: 'doc_001',
        doctorName: 'Dr. Ahmed Raza',
        doctorTitle: 'Senior Consultant Cardiologist',
        doctorQualification: 'MBBS, FCPS (Cardiology)',
        clinicId: 'cl_001a',
        hospitalName: 'Doctors Hospital & Medical Centre',
        address: '152-G/1 Canal Bank, Johar Town',
        city: 'Lahore',
        requestedAtPkt: now.subtract(const Duration(days: 1)),
        expiresAtPkt: now,
        dateIso: _formatDateIso(now),
        timeSlotPkt: '12:30 PM',
        feePkr: 3000,
        visitReason: 'Post-angiography 3-month cardiac checkup',
        status: AppointmentStatus.confirmed,
        paid: true,
      ),
      Appointment(
        id: 'apt_105',
        patientId: 'pat_004',
        doctorId: 'doc_001',
        doctorName: 'Dr. Ahmed Raza',
        doctorTitle: 'Senior Consultant Cardiologist',
        doctorQualification: 'MBBS, FCPS (Cardiology)',
        clinicId: 'cl_001b',
        hospitalName: 'Hameed Latif Hospital',
        address: '14 Abu Bakar Block, New Garden Town',
        city: 'Lahore',
        requestedAtPkt: now.subtract(const Duration(days: 5)),
        expiresAtPkt: now.subtract(const Duration(days: 4)),
        dateIso: _formatDateIso(now.subtract(const Duration(days: 3))),
        timeSlotPkt: '5:00 PM',
        feePkr: 3500,
        visitReason: 'Echocardiogram report consultation',
        status: AppointmentStatus.completed,
        paid: true,
      ),
      // Other doctors' appointments (for Patient Portal variety)
      Appointment(
        id: 'apt_102',
        patientId: 'pat_001',
        doctorId: 'doc_002',
        doctorName: 'Dr. Sara Mehmood',
        doctorTitle: 'Consultant Dermatologist',
        doctorQualification: 'MBBS, FCPS (Dermatology)',
        clinicId: 'cl_002b',
        hospitalName: 'DHA Medical Centre',
        address: 'Phase 5 Commercial, DHA',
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
        address: 'Civic Center, Phase 4, Bahria Town',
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