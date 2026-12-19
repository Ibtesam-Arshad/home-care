enum UserRole { patient, doctor }

enum VerificationStatus { pendingReview, approved, rejected }

enum AppointmentStatus {
  requested,
  approved,
  confirmed,
  completed,
  cancelled,
  noShow,
  expired,
}

enum CancelledBy { patient, doctor, system }

class PatientProfile {
  final String id;
  final String name;
  final String phone; // e.g. "+92 300 1234567"
  final String email; // Required at registration for appointment reminders
  final String city;
  final String? photoUrl;
  final bool hasOptionalPassword;
  final bool appointmentUpdatesEnabled;
  final bool appointmentRemindersEnabled;
  final bool newsEnabled;

  const PatientProfile({
    required this.id,
    required this.name,
    required this.phone,
    required this.email,
    required this.city,
    this.photoUrl,
    this.hasOptionalPassword = false,
    this.appointmentUpdatesEnabled = true,
    this.appointmentRemindersEnabled = true,
    this.newsEnabled = false,
  });

  String get firstName {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return 'Patient';
    return trimmed.split(RegExp(r'\s+')).first;
  }

  PatientProfile copyWith({
    String? name,
    String? phone,
    String? email,
    String? city,
    String? photoUrl,
    bool? hasOptionalPassword,
    bool? appointmentUpdatesEnabled,
    bool? appointmentRemindersEnabled,
    bool? newsEnabled,
  }) {
    return PatientProfile(
      id: id,
      name: name ?? this.name,
      phone: phone ?? this.phone,
      email: email ?? this.email,
      city: city ?? this.city,
      photoUrl: photoUrl ?? this.photoUrl,
      hasOptionalPassword: hasOptionalPassword ?? this.hasOptionalPassword,
      appointmentUpdatesEnabled:
      appointmentUpdatesEnabled ?? this.appointmentUpdatesEnabled,
      appointmentRemindersEnabled:
      appointmentRemindersEnabled ?? this.appointmentRemindersEnabled,
      newsEnabled: newsEnabled ?? this.newsEnabled,
    );
  }
}

class HospitalClinic {
  final String id;
  final String name;
  final String address;
  final String city;
  final int feePkr;
  final String daysLabel; // e.g. "Mon–Sat"
  final String hoursLabel; // e.g. "10 AM–12 PM"
  final List<String> slotsPkt;
  final String closedWeekday; // e.g. "Sun"
  final bool isActive;

  const HospitalClinic({
    required this.id,
    required this.name,
    required this.address,
    required this.city,
    required this.feePkr,
    required this.daysLabel,
    required this.hoursLabel,
    required this.slotsPkt,
    required this.closedWeekday,
    this.isActive = true,
  });
}

class DoctorProfile {
  final String id;
  final String name;
  final String email;
  final String phone;
  final String pmdcNumber;
  final String specialty;
  final String title;
  final String qualification;
  final int experienceYears;
  final double rating;
  final int reviewCount;
  final String city;
  final int baseFeePkr;
  final String availabilityLabel;
  final String? photoUrl;
  final VerificationStatus verificationStatus;
  final String? rejectionReason;
  final bool registrationFeePaid;
  final bool registrationFeeRefunded;
  final bool acceptingBookings;
  final List<HospitalClinic> clinics;

  const DoctorProfile({
    required this.id,
    required this.name,
    required this.email,
    required this.phone,
    required this.pmdcNumber,
    required this.specialty,
    required this.title,
    required this.qualification,
    required this.experienceYears,
    required this.rating,
    required this.reviewCount,
    required this.city,
    required this.baseFeePkr,
    required this.availabilityLabel,
    this.photoUrl,
    this.verificationStatus = VerificationStatus.pendingReview,
    this.rejectionReason,
    this.registrationFeePaid = false,
    this.registrationFeeRefunded = false,
    this.acceptingBookings = true,
    this.clinics = const [],
  });
}

class Appointment {
  final String id;
  final String patientId;
  final String doctorId;
  final String doctorName;
  final String doctorTitle;
  final String doctorQualification;
  final String? doctorPhotoUrl;
  final String clinicId;
  final String hospitalName;
  final String address;
  final String city;
  final DateTime requestedAtPkt;
  final DateTime expiresAtPkt; // requestedAtPkt + 24 hours for non-response
  final String dateIso; // YYYY-MM-DD (PKT)
  final String timeSlotPkt;
  final int feePkr;
  final String? visitReason;
  final AppointmentStatus status;
  final bool paid;
  final CancelledBy? cancelledBy;

  const Appointment({
    required this.id,
    required this.patientId,
    required this.doctorId,
    required this.doctorName,
    required this.doctorTitle,
    required this.doctorQualification,
    this.doctorPhotoUrl,
    required this.clinicId,
    required this.hospitalName,
    required this.address,
    required this.city,
    required this.requestedAtPkt,
    required this.expiresAtPkt,
    required this.dateIso,
    required this.timeSlotPkt,
    required this.feePkr,
    this.visitReason,
    required this.status,
    required this.paid,
    this.cancelledBy,
  });

  static const double platformCommissionRate = 0.05;
  static const double patientCancelRefundRate = 0.75;
  static const double adminCancelRetentionRate = 0.25;

  double get doctorNetPayoutPkr => feePkr * (1 - platformCommissionRate);

  double get patientRefundPkr {
    if (status == AppointmentStatus.noShow ||
        status == AppointmentStatus.expired ||
        !paid) {
      return 0;
    }
    if (cancelledBy == CancelledBy.doctor) return feePkr.toDouble();
    if (cancelledBy == CancelledBy.patient) {
      return feePkr * patientCancelRefundRate;
    }
    return 0;
  }

  double get adminRetainedPkr {
    if (!paid) return 0;
    if (status == AppointmentStatus.cancelled &&
        cancelledBy == CancelledBy.patient) {
      return feePkr * adminCancelRetentionRate;
    }
    return 0;
  }
}

class PayoutSummary {
  final String nextPayoutDateLabel;
  final int grossBookingsPkr;
  final double platformCommissionPkr;
  final double refundAdjustmentsPkr;
  final double netPayoutPkr;
  final String maskedBankAccount;

  const PayoutSummary({
    required this.nextPayoutDateLabel,
    required this.grossBookingsPkr,
    required this.platformCommissionPkr,
    required this.refundAdjustmentsPkr,
    required this.netPayoutPkr,
    required this.maskedBankAccount,
  });
}