import '../../shared/models/home_care_models.dart';
import 'api_client.dart';

typedef JsonMap = Map<String, dynamic>;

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

class PatientOtpResult {
  const PatientOtpResult({
    required this.message,
    required this.phone,
    required this.isExistingUser,
    required this.expiresInSeconds,
    this.devOtp,
  });

  final String message;
  final String phone;
  final bool isExistingUser;
  final int expiresInSeconds;
  final String? devOtp;
}

class PatientAuthResult {
  const PatientAuthResult({
    required this.accessToken,
    required this.patient,
  });

  final String accessToken;
  final PatientProfile patient;
}

class DoctorAuthResult {
  const DoctorAuthResult({
    required this.accessToken,
    required this.doctor,
    required this.bankName,
    required this.accountTitle,
    required this.iban,
    required this.bookingAlerts,
    required this.payoutAlerts,
    required this.emailSummary,
  });

  final String accessToken;
  final DoctorProfile doctor;
  final String bankName;
  final String accountTitle;
  final String iban;
  final bool bookingAlerts;
  final bool payoutAlerts;
  final bool emailSummary;
}

class ParsedAppointment {
  const ParsedAppointment({
    required this.appointment,
    required this.patientName,
  });

  final Appointment appointment;
  final String patientName;
}

class DoctorPayoutData {
  const DoctorPayoutData({
    required this.summary,
    required this.bankName,
    required this.accountTitle,
    required this.history,
  });

  final PayoutSummary summary;
  final String bankName;
  final String accountTitle;
  final List<PayoutHistoryEntry> history;
}

class VerificationStatusData {
  const VerificationStatusData({
    required this.status,
    required this.registrationFeePaid,
    required this.registrationFeeRefunded,
    required this.acceptingBookings,
    required this.requiredDocsReady,
    required this.missingRequiredDocs,
    this.rejectionReason,
  });

  final VerificationStatus status;
  final bool registrationFeePaid;
  final bool registrationFeeRefunded;
  final bool acceptingBookings;
  final bool requiredDocsReady;
  final List<String> missingRequiredDocs;
  final String? rejectionReason;
}

class HomeCareApi {
  HomeCareApi(this.client);

  final ApiClient client;

  // ---- Health ----

  Future<bool> checkHealth() async {
    try {
      final res = await client.get('/health');
      return res is Map && res['status'] == 'ok';
    } catch (_) {
      return false;
    }
  }

  // ---- Patient Auth ----

  Future<PatientOtpResult> requestPatientOtp(String phone) async {
    final res = await client.post(
      '/auth/patient/request-otp',
      body: {'phone': phone},
    ) as JsonMap;

    return PatientOtpResult(
      message: (res['message'] as String?) ?? 'OTP sent.',
      phone: (res['phone'] as String?) ?? phone,
      isExistingUser: (res['is_existing_user'] as bool?) ?? false,
      expiresInSeconds: ((res['expires_in_seconds'] as num?) ?? 300).toInt(),
      devOtp: res['dev_otp'] as String?,
    );
  }

  Future<PatientAuthResult> verifyPatientOtp({
    required String phone,
    required String code,
    String? fullName,
    String? email,
    String? city,
    String? optionalPassword,
  }) async {
    final body = <String, dynamic>{
      'phone': phone,
      'code': code,
      if (fullName != null && fullName.trim().isNotEmpty)
        'full_name': fullName.trim(),
      if (email != null && email.trim().isNotEmpty)
        'email': email.trim().toLowerCase(),
      if (city != null && city.trim().isNotEmpty) 'city': city.trim(),
      if (optionalPassword != null && optionalPassword.trim().isNotEmpty)
        'optional_password': optionalPassword.trim(),
    };

    final res = await client.post('/auth/patient/verify-otp', body: body)
    as JsonMap;
    return PatientAuthResult(
      accessToken: res['access_token'] as String,
      patient: parsePatient(res['patient'] as JsonMap),
    );
  }

  Future<PatientAuthResult> loginPatientWithPassword({
    required String identifier,
    required String password,
  }) async {
    final res = await client.post(
      '/auth/patient/login-password',
      body: {
        'identifier': identifier.trim(),
        'password': password,
      },
    ) as JsonMap;

    return PatientAuthResult(
      accessToken: res['access_token'] as String,
      patient: parsePatient(res['patient'] as JsonMap),
    );
  }

  // ---- Doctor Auth ----

  Future<DoctorAuthResult> registerDoctor({
    required String fullName,
    required String email,
    required String phone,
    required String pmdcNumber,
    required String specialty,
    required String city,
    required String password,
  }) async {
    final res = await client.post(
      '/auth/doctor/register',
      body: {
        'full_name': fullName.trim(),
        'email': email.trim().toLowerCase(),
        'phone': phone.trim(),
        'pmdc_number': pmdcNumber.trim().toUpperCase(),
        'specialty': specialty.trim(),
        'city': city.trim(),
        'password': password,
      },
    ) as JsonMap;

    return _parseDoctorAuth(res);
  }

  Future<DoctorAuthResult> loginDoctor({
    required String email,
    required String password,
  }) async {
    final res = await client.post(
      '/auth/doctor/login',
      body: {
        'email': email.trim().toLowerCase(),
        'password': password,
      },
    ) as JsonMap;

    return _parseDoctorAuth(res);
  }

  // ---- Profile & Saved Doctors ----

  Future<JsonMap> fetchMe() async {
    final res = await client.get('/me');
    return res as JsonMap;
  }
  Future<JsonMap> uploadProfilePhoto({
    required String fileName,
    required List<int> bytes,
  }) async {
    final res = await client.uploadBytes(
      '/me/photo',
      fieldName: 'file',
      fileName: fileName,
      bytes: bytes,
      fields: const {},
    );
    return res as JsonMap;
  }

  Future<JsonMap> removeProfilePhoto() async {
    final res = await client.delete('/me/photo');
    return res as JsonMap;
  }

  Future<PatientProfile> updatePatientProfile({
    String? name,
    String? email,
    String? phone,
    String? city,
    bool? appointmentUpdatesEnabled,
    bool? appointmentRemindersEnabled,
    bool? newsEnabled,
  }) async {
    final body = <String, dynamic>{
      'name': ?name,
      'email': ?email,
      'phone': ?phone,
      'city': ?city,
      'appointment_updates_enabled': ?appointmentUpdatesEnabled,
      'appointment_reminders_enabled': ?appointmentRemindersEnabled,
      'news_enabled': ?newsEnabled,
    };

    final res = await client.patch('/me/patient', body: body) as JsonMap;
    return parsePatient(res);
  }

  Future<DoctorProfile> updateDoctorProfile({
    String? name,
    String? email,
    String? phone,
    String? city,
    String? specialty,
    String? title,
    String? qualification,
    int? experienceYears,
    bool? acceptingBookings,
    String? bankName,
    String? accountTitle,
    String? iban,
    bool? bookingAlertsEnabled,
    bool? payoutAlertsEnabled,
    bool? emailSummaryEnabled,
    List<HospitalClinic> existingClinics = const [],
  }) async {
    final body = <String, dynamic>{
      'name': ?name,
      'email': ?email,
      'phone': ?phone,
      'city': ?city,
      'specialty': ?specialty,
      'title': ?title,
      'qualification': ?qualification,
      'experience_years': ?experienceYears,
      'accepting_bookings': ?acceptingBookings,
      'bank_name': ?bankName,
      'account_title': ?accountTitle,
      'iban': ?iban,
      'booking_alerts_enabled': ?bookingAlertsEnabled,
      'payout_alerts_enabled': ?payoutAlertsEnabled,
      'email_summary_enabled': ?emailSummaryEnabled,
    };

    final res = await client.patch('/me/doctor', body: body) as JsonMap;
    return parseDoctor(res, clinicsOverride: existingClinics);
  }

  Future<List<String>> fetchSavedDoctorIds() async {
    final res = await client.get('/me/saved-doctors') as JsonMap;
    final ids = (res['saved_doctor_ids'] as List<dynamic>?) ?? const [];
    return ids.map((e) => e.toString()).toList();
  }

  Future<bool> toggleSavedDoctor(String doctorId) async {
    final res =
    await client.post('/me/saved-doctors/$doctorId/toggle') as JsonMap;
    return (res['saved'] as bool?) ?? false;
  }

  // ---- Verification Gate ----

  Future<VerificationStatusData> fetchVerificationStatus() async {
    final res = await client.get('/verification/status') as JsonMap;
    final missing =
        (res['missing_required_docs'] as List<dynamic>?) ?? const [];
    return VerificationStatusData(
      status: parseVerificationStatus(res['verification_status'] as String?),
      registrationFeePaid: (res['registration_fee_paid'] as bool?) ?? false,
      registrationFeeRefunded:
      (res['registration_fee_refunded'] as bool?) ?? false,
      acceptingBookings: (res['accepting_bookings'] as bool?) ?? false,
      requiredDocsReady: (res['required_docs_ready'] as bool?) ?? false,
      missingRequiredDocs: missing.map((e) => e.toString()).toList(),
      rejectionReason: res['rejection_reason'] as String?,
    );
  }

  Future<void> uploadVerificationDocument({
    required String docType,
    required String fileName,
    required List<int> bytes,
  }) async {
    await client.uploadBytes(
      '/verification/documents',
      fieldName: 'file',
      fileName: fileName,
      bytes: bytes,
      fields: {'doc_type': docType},
    );
  }

  Future<DoctorProfile> payRegistrationFee({
    required String paymentMethod,
    List<HospitalClinic> existingClinics = const [],
  }) async {
    final res = await client.post(
      '/verification/pay-registration-fee',
      body: {'payment_method': paymentMethod},
    ) as JsonMap;

    return parseDoctor(
      res['doctor'] as JsonMap,
      clinicsOverride: existingClinics,
    );
  }

  // ---- Public Doctors & Doctor Clinics ----

  Future<List<DoctorProfile>> fetchPublicDoctors({
    String? query,
    String? city,
    String? specialty,
  }) async {
    final params = <String, String>{
      if (query != null && query.trim().isNotEmpty) 'q': query.trim(),
      if (city != null && city.trim().isNotEmpty) 'city': city.trim(),
      if (specialty != null && specialty.trim().isNotEmpty)
        'specialty': specialty.trim(),
    };

    final res = await client.get('/doctors', query: params) as List<dynamic>;
    return res.map((e) => parseDoctor(e as JsonMap)).toList();
  }

  Future<List<HospitalClinic>> fetchMyClinics() async {
    final res = await client.get('/doctor/clinics') as List<dynamic>;
    return res.map((e) => parseClinic(e as JsonMap)).toList();
  }

  Future<HospitalClinic> addMyClinic(HospitalClinic clinic) async {
    final res = await client.post(
      '/doctor/clinics',
      body: {
        'name': clinic.name,
        'address': clinic.address,
        'city': clinic.city,
        'fee_pkr': clinic.feePkr,
        'days_label': clinic.daysLabel,
        'hours_label': clinic.hoursLabel,
        'slots_pkt': clinic.slotsPkt,
        'closed_weekday': clinic.closedWeekday,
        'is_active': clinic.isActive,
      },
    ) as JsonMap;
    return parseClinic(res);
  }

  Future<HospitalClinic> updateMyClinic(HospitalClinic clinic) async {
    final res = await client.patch(
      '/doctor/clinics/${clinic.id}',
      body: {
        'name': clinic.name,
        'address': clinic.address,
        'city': clinic.city,
        'fee_pkr': clinic.feePkr,
        'days_label': clinic.daysLabel,
        'hours_label': clinic.hoursLabel,
        'slots_pkt': clinic.slotsPkt,
        'closed_weekday': clinic.closedWeekday,
        'is_active': clinic.isActive,
      },
    ) as JsonMap;
    return parseClinic(res);
  }

  Future<HospitalClinic> toggleMyClinic(String clinicId) async {
    final res =
    await client.post('/doctor/clinics/$clinicId/toggle') as JsonMap;
    return parseClinic(res);
  }

  Future<void> deleteMyClinic(String clinicId) async {
    await client.delete('/doctor/clinics/$clinicId');
  }

  // ---- Appointments & Payouts ----

  Future<List<ParsedAppointment>> fetchPatientAppointments() async {
    final res = await client.get('/appointments/patient') as List<dynamic>;
    return res.map((e) => parseAppointment(e as JsonMap)).toList();
  }

  Future<List<ParsedAppointment>> fetchDoctorAppointments() async {
    final res = await client.get('/appointments/doctor') as List<dynamic>;
    return res.map((e) => parseAppointment(e as JsonMap)).toList();
  }

  Future<ParsedAppointment> createAppointment({
    required String doctorId,
    required String clinicId,
    required String dateIso,
    required String timeSlotPkt,
    String? visitReason,
  }) async {
    final res = await client.post(
      '/appointments',
      body: {
        'doctor_id': doctorId,
        'clinic_id': clinicId,
        'date_iso': dateIso,
        'time_slot_pkt': timeSlotPkt,
        if (visitReason != null && visitReason.trim().isNotEmpty)
          'visit_reason': visitReason.trim(),
      },
    ) as JsonMap;
    return parseAppointment(res['appointment'] as JsonMap);
  }

  Future<ParsedAppointment> approveAppointment(String appointmentId) async {
    final res =
    await client.post('/appointments/$appointmentId/approve') as JsonMap;
    return parseAppointment(res['appointment'] as JsonMap);
  }

  Future<ParsedAppointment> payAppointment(
      String appointmentId, {
        String paymentMethod = 'JazzCash',
      }) async {
    final res = await client.post(
      '/appointments/$appointmentId/pay',
      body: {'payment_method': paymentMethod},
    ) as JsonMap;
    return parseAppointment(res['appointment'] as JsonMap);
  }

  Future<ParsedAppointment> completeAppointment(String appointmentId) async {
    final res =
    await client.post('/appointments/$appointmentId/complete') as JsonMap;
    return parseAppointment(res['appointment'] as JsonMap);
  }

  Future<ParsedAppointment> markNoShow(String appointmentId) async {
    final res =
    await client.post('/appointments/$appointmentId/no-show') as JsonMap;
    return parseAppointment(res['appointment'] as JsonMap);
  }

  Future<ParsedAppointment> cancelAppointment(String appointmentId) async {
    final res =
    await client.post('/appointments/$appointmentId/cancel') as JsonMap;
    return parseAppointment(res['appointment'] as JsonMap);
  }

  Future<DoctorPayoutData> fetchDoctorPayoutSummary() async {
    final res = await client.get('/payouts/doctor/summary') as JsonMap;
    final rawHistory = (res['history'] as List<dynamic>?) ?? const [];

    final history = rawHistory.map((item) {
      final m = item as JsonMap;
      final visits = ((m['visits_count'] as num?) ?? 0).toInt();
      final net = ((m['net_pkr'] as num?) ?? 0).round();
      final rawStatus = (m['status'] as String?) ?? 'paid';
      final prettyStatus = rawStatus.isNotEmpty
          ? '${rawStatus[0].toUpperCase()}${rawStatus.substring(1)}'
          : 'Paid';

      return PayoutHistoryEntry(
        id: (m['id'] as String?) ?? '',
        period: (m['period_label'] as String?) ?? 'Weekly Batch',
        amount: 'PKR $net',
        visits: '$visits completed visits (after 5% fee)',
        status: prettyStatus,
      );
    }).toList();

    return DoctorPayoutData(
      summary: PayoutSummary(
        nextPayoutDateLabel: (res['next_payout_date_label'] as String?) ??
            'Every Monday (Automatic Bank Transfer)',
        grossBookingsPkr: ((res['gross_bookings_pkr'] as num?) ?? 0).toInt(),
        platformCommissionPkr:
        ((res['platform_commission_pkr'] as num?) ?? 0).toDouble(),
        refundAdjustmentsPkr:
        ((res['refund_adjustments_pkr'] as num?) ?? 0).toDouble(),
        netPayoutPkr: ((res['net_payout_pkr'] as num?) ?? 0).toDouble(),
        maskedBankAccount: (res['masked_bank_account'] as String?) ?? 'Bank',
      ),
      bankName: (res['bank_name'] as String?) ?? 'HBL (Habib Bank Limited)',
      accountTitle: (res['account_title'] as String?) ?? '',
      history: history,
    );
  }

  // ---- JSON Parsers ----

  DoctorAuthResult _parseDoctorAuth(JsonMap res) {
    final docJson = res['doctor'] as JsonMap;
    return DoctorAuthResult(
      accessToken: res['access_token'] as String,
      doctor: parseDoctor(docJson),
      bankName: (docJson['bank_name'] as String?) ?? 'HBL (Habib Bank Limited)',
      accountTitle: (docJson['account_title'] as String?) ??
          (docJson['name'] as String? ?? ''),
      iban: (docJson['iban'] as String?) ?? '',
      bookingAlerts: (docJson['booking_alerts_enabled'] as bool?) ?? true,
      payoutAlerts: (docJson['payout_alerts_enabled'] as bool?) ?? true,
      emailSummary: (docJson['email_summary_enabled'] as bool?) ?? true,
    );
  }

  static PatientProfile parsePatient(JsonMap json) {
    return PatientProfile(
      id: (json['id'] as String?) ?? '',
      name: (json['name'] as String?) ?? 'Patient',
      phone: (json['phone'] as String?) ?? '',
      email: (json['email'] as String?) ?? '',
      city: (json['city'] as String?) ?? 'Lahore',
      photoUrl: json['photo_url'] as String?,
      hasOptionalPassword: (json['has_optional_password'] as bool?) ?? false,
      appointmentUpdatesEnabled:
      (json['appointment_updates_enabled'] as bool?) ?? true,
      appointmentRemindersEnabled:
      (json['appointment_reminders_enabled'] as bool?) ?? true,
      newsEnabled: (json['news_enabled'] as bool?) ?? false,
    );
  }

  static HospitalClinic parseClinic(JsonMap json) {
    final rawSlots = (json['slots_pkt'] as List<dynamic>?) ?? const [];
    return HospitalClinic(
      id: (json['id'] as String?) ?? '',
      name: (json['name'] as String?) ?? '',
      address: (json['address'] as String?) ?? '',
      city: (json['city'] as String?) ?? 'Lahore',
      feePkr: ((json['fee_pkr'] as num?) ?? 2000).toInt(),
      daysLabel: (json['days_label'] as String?) ?? 'Mon–Sat',
      hoursLabel: (json['hours_label'] as String?) ?? '10:00 AM – 2:00 PM',
      slotsPkt: rawSlots.map((e) => e.toString()).toList(),
      closedWeekday: (json['closed_weekday'] as String?) ?? 'Sun',
      isActive: (json['is_active'] as bool?) ?? true,
    );
  }

  static DoctorProfile parseDoctor(
      JsonMap json, {
        List<HospitalClinic>? clinicsOverride,
      }) {
    final rawClinics = json['clinics'] as List<dynamic>?;
    final parsedClinics = clinicsOverride ??
        (rawClinics == null
            ? const <HospitalClinic>[]
            : rawClinics.map((c) => parseClinic(c as JsonMap)).toList());

    return DoctorProfile(
      id: (json['id'] as String?) ?? '',
      name: (json['name'] as String?) ?? 'Doctor',
      email: (json['email'] as String?) ?? '',
      phone: (json['phone'] as String?) ?? '',
      pmdcNumber: (json['pmdc_number'] as String?) ?? '',
      specialty: (json['specialty'] as String?) ?? 'General Physician',
      title: (json['title'] as String?) ?? 'Consultant',
      qualification: (json['qualification'] as String?) ?? 'MBBS',
      experienceYears: ((json['experience_years'] as num?) ?? 5).toInt(),
      rating: ((json['rating'] as num?) ?? 5.0).toDouble(),
      reviewCount: ((json['review_count'] as num?) ?? 0).toInt(),
      city: (json['city'] as String?) ?? 'Lahore',
      baseFeePkr: ((json['base_fee_pkr'] as num?) ?? 2000).toInt(),
      availabilityLabel: (json['availability_label'] as String?) ??
          'Schedule pending verification',
      photoUrl: json['photo_url'] as String?,
      verificationStatus:
      parseVerificationStatus(json['verification_status'] as String?),
      rejectionReason: json['rejection_reason'] as String?,
      registrationFeePaid: (json['registration_fee_paid'] as bool?) ?? false,
      registrationFeeRefunded:
      (json['registration_fee_refunded'] as bool?) ?? false,
      acceptingBookings: (json['accepting_bookings'] as bool?) ?? true,
      clinics: parsedClinics,
    );
  }

  static ParsedAppointment parseAppointment(JsonMap json) {
    final requested = DateTime.tryParse(
      (json['requested_at'] as String?) ?? '',
    ) ??
        DateTime.now();
    final expires = DateTime.tryParse(
      (json['expires_at'] as String?) ?? '',
    ) ??
        requested.add(const Duration(hours: 24));

    return ParsedAppointment(
      patientName: (json['patient_name'] as String?) ?? 'Patient',
      appointment: Appointment(
        id: (json['id'] as String?) ?? '',
        patientId: (json['patient_id'] as String?) ?? '',
        doctorId: (json['doctor_id'] as String?) ?? '',
        doctorName: (json['doctor_name'] as String?) ?? 'Doctor',
        doctorTitle: (json['doctor_title'] as String?) ?? 'Consultant',
        doctorQualification: (json['doctor_qualification'] as String?) ?? '',
        doctorPhotoUrl: json['doctor_photo_url'] as String?,
        clinicId: (json['clinic_id'] as String?) ?? '',
        hospitalName: (json['hospital_name'] as String?) ?? '',
        address: (json['address'] as String?) ?? '',
        city: (json['city'] as String?) ?? 'Lahore',
        requestedAtPkt: requested.toLocal(),
        expiresAtPkt: expires.toLocal(),
        dateIso: (json['date_iso'] as String?) ?? '',
        timeSlotPkt: (json['time_slot_pkt'] as String?) ?? '',
        feePkr: ((json['fee_pkr'] as num?) ?? 0).toInt(),
        visitReason: json['visit_reason'] as String?,
        status: parseAppointmentStatus(json['status'] as String?),
        paid: (json['paid'] as bool?) ?? false,
        cancelledBy: parseCancelledBy(json['cancelled_by'] as String?),
      ),
    );
  }

  static VerificationStatus parseVerificationStatus(String? raw) {
    switch (raw) {
      case 'approved':
        return VerificationStatus.approved;
      case 'rejected':
        return VerificationStatus.rejected;
      default:
        return VerificationStatus.pendingReview;
    }
  }

  static AppointmentStatus parseAppointmentStatus(String? raw) {
    switch (raw) {
      case 'approved':
        return AppointmentStatus.approved;
      case 'confirmed':
        return AppointmentStatus.confirmed;
      case 'completed':
        return AppointmentStatus.completed;
      case 'cancelled':
        return AppointmentStatus.cancelled;
      case 'no_show':
        return AppointmentStatus.noShow;
      case 'expired':
        return AppointmentStatus.expired;
      default:
        return AppointmentStatus.requested;
    }
  }

  static CancelledBy? parseCancelledBy(String? raw) {
    switch (raw) {
      case 'patient':
        return CancelledBy.patient;
      case 'doctor':
        return CancelledBy.doctor;
      case 'system':
        return CancelledBy.system;
      default:
        return null;
    }
  }
}