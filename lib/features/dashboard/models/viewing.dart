class Viewing {
  final String id;
  final String listingId;
  final String applicantName;
  final String? applicantEmail;
  final String? applicantPhone;
  final DateTime scheduledAt;
  /// scheduled | completed | cancelled | no_show
  final String status;
  final String? notes;
  final String? feedback;
  final bool interested;
  final DateTime createdAt;

  // Joined from listing (for calendar view)
  final String? listingAddress;
  final String? listingPostcode;

  const Viewing({
    required this.id,
    required this.listingId,
    required this.applicantName,
    this.applicantEmail,
    this.applicantPhone,
    required this.scheduledAt,
    required this.status,
    this.notes,
    this.feedback,
    this.interested = false,
    required this.createdAt,
    this.listingAddress,
    this.listingPostcode,
  });

  factory Viewing.fromJson(Map<String, dynamic> json) {
    String? listingAddress, listingPostcode;
    final listingRaw = json['listing'];
    if (listingRaw is Map<String, dynamic>) {
      listingAddress  = listingRaw['address_line_1'] as String?;
      listingPostcode = listingRaw['postcode'] as String?;
    }

    return Viewing(
      id: json['id'] as String? ?? '',
      listingId: json['listing_id'] as String? ?? '',
      applicantName: json['applicant_name'] as String? ?? 'Unknown',
      applicantEmail: json['applicant_email'] as String?,
      applicantPhone: json['applicant_phone'] as String?,
      scheduledAt: DateTime.tryParse(json['scheduled_at'] as String? ?? '') ??
          DateTime.now(),
      status: json['status'] as String? ?? 'scheduled',
      notes: json['notes'] as String?,
      feedback: json['feedback'] as String?,
      interested: json['interested'] as bool? ?? false,
      createdAt: DateTime.tryParse(json['created_at'] as String? ?? '') ??
          DateTime.now(),
      listingAddress: listingAddress,
      listingPostcode: listingPostcode,
    );
  }

  bool get isUpcoming =>
      status == 'scheduled' && scheduledAt.isAfter(DateTime.now());
  bool get isPast => scheduledAt.isBefore(DateTime.now());
}
