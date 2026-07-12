import 'service_area.dart';

const kWorkTypes = [
  'Plumbing',
  'Carpentry',
  'Locksmith',
  'Electrical',
  'Painting',
  'Roofing',
  'Gardening',
  'Cleaning',
  'General Maintenance',
  'HVAC',
];

// unverified → pending_review → approved | rejected
typedef VerificationStatus = String;

class ContractorDetails {
  final String id;
  final String contractorId; // == user id
  final List<String> workTypes;
  final List<ServiceArea> serviceAreas;
  final bool isSetupCompleted;

  // Vetting
  final VerificationStatus verificationStatus; // 'unverified' | 'pending_review' | 'approved' | 'rejected'
  final String? rejectionReason;
  final DateTime? submittedForReviewAt;
  final DateTime? verifiedAt;

  // Certification fields
  final String? insuranceCertNumber;
  final DateTime? insuranceExpiry;
  final String? gasSafeNumber;
  final DateTime? gasSafeExpiry;
  final String? niceicNumber;
  final DateTime? niceicExpiry;

  // Ratings (computed by DB trigger)
  final double averageRating;
  final int totalRatings;

  const ContractorDetails({
    required this.id,
    required this.contractorId,
    this.workTypes = const [],
    this.serviceAreas = const [],
    this.isSetupCompleted = false,
    this.verificationStatus = 'unverified',
    this.rejectionReason,
    this.submittedForReviewAt,
    this.verifiedAt,
    this.insuranceCertNumber,
    this.insuranceExpiry,
    this.gasSafeNumber,
    this.gasSafeExpiry,
    this.niceicNumber,
    this.niceicExpiry,
    this.averageRating = 0,
    this.totalRatings = 0,
  });

  factory ContractorDetails.fromJson(Map<String, dynamic> json) {
    final rawWork = json['work_types'];
    final List<String> workTypes = rawWork is List
        ? rawWork.map((e) => e.toString()).toList()
        : [];

    final rawAreas = json['service_areas'];
    final List<ServiceArea> serviceAreas = rawAreas is List
        ? rawAreas
            .map((e) =>
                ServiceArea.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList()
        : [];

    return ContractorDetails(
      id: json['id'] as String? ?? '',
      contractorId: json['contractor_id'] as String? ?? '',
      workTypes: workTypes,
      serviceAreas: serviceAreas,
      isSetupCompleted: json['is_setup_completed'] as bool? ?? false,
      verificationStatus: json['verification_status'] as String? ?? 'unverified',
      rejectionReason: json['rejection_reason'] as String?,
      submittedForReviewAt: json['submitted_for_review_at'] == null
          ? null
          : DateTime.tryParse(json['submitted_for_review_at'] as String),
      verifiedAt: json['verified_at'] == null
          ? null
          : DateTime.tryParse(json['verified_at'] as String),
      insuranceCertNumber: json['insurance_cert_number'] as String?,
      insuranceExpiry: json['insurance_expiry'] != null
          ? DateTime.tryParse(json['insurance_expiry'] as String)
          : null,
      gasSafeNumber: json['gas_safe_number'] as String?,
      gasSafeExpiry: json['gas_safe_expiry'] != null
          ? DateTime.tryParse(json['gas_safe_expiry'] as String)
          : null,
      niceicNumber: json['niceic_number'] as String?,
      niceicExpiry: json['niceic_expiry'] != null
          ? DateTime.tryParse(json['niceic_expiry'] as String)
          : null,
      averageRating:
          (json['average_rating'] as num?)?.toDouble() ?? 0,
      totalRatings: json['total_ratings'] as int? ?? 0,
    );
  }

  // -------------------------------------------------------------------------
  // Computed helpers

  bool get isSetUp => isSetupCompleted;
  bool get isApproved => verificationStatus == 'approved';
  bool get isPendingReview => verificationStatus == 'pending_review';
  bool get isRejected => verificationStatus == 'rejected';

  /// True if at least one certification field is filled in
  bool get hasAnyCert =>
      (insuranceCertNumber?.isNotEmpty ?? false) ||
      (gasSafeNumber?.isNotEmpty ?? false) ||
      (niceicNumber?.isNotEmpty ?? false);

  /// Star rating string e.g. "4.7" or "—" if no ratings yet
  String get ratingDisplay =>
      totalRatings == 0 ? '—' : averageRating.toStringAsFixed(1);
}
