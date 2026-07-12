/// Section 13 Rent Review — formal rent increase process under the RRA
class RentReview {
  final String id;
  final String tenancyId;

  /// Current rent before this review
  final double currentRent;

  /// Proposed new rent amount
  final double proposedRent;

  /// Date Section 13 notice was served (must be ≥ 2 months before effective date)
  final DateTime noticeServedDate;

  /// Date the new rent becomes effective
  final DateTime effectiveDate;

  /// Current status of this review
  final String status; // 'notice_served' | 'tenant_accepted' | 'tribunal_referred' | 'tribunal_determined' | 'withdrawn'

  /// Final determined rent (if tribunal involved)
  final double? determinedRent;

  /// Tribunal reference number (if applicable)
  final String? tribunalRef;

  /// Notes
  final String? notes;

  final DateTime createdAt;

  const RentReview({
    required this.id,
    required this.tenancyId,
    required this.currentRent,
    required this.proposedRent,
    required this.noticeServedDate,
    required this.effectiveDate,
    required this.status,
    this.determinedRent,
    this.tribunalRef,
    this.notes,
    required this.createdAt,
  });

  factory RentReview.fromJson(Map<String, dynamic> json) => RentReview(
        id: json['id'] as String,
        tenancyId: json['tenancy_id'] as String,
        currentRent: (json['current_rent'] as num).toDouble(),
        proposedRent: (json['proposed_rent'] as num).toDouble(),
        noticeServedDate: DateTime.parse(json['notice_served_date'] as String),
        effectiveDate: DateTime.parse(json['effective_date'] as String),
        status: json['status'] as String? ?? 'notice_served',
        determinedRent: (json['determined_rent'] as num?)?.toDouble(),
        tribunalRef: json['tribunal_ref'] as String?,
        notes: json['notes'] as String?,
        createdAt:
            DateTime.tryParse(json['created_at'] as String? ?? '') ??
                DateTime.now(),
      );

  double get increase => proposedRent - currentRent;
  double get increasePercent =>
      currentRent > 0 ? (increase / currentRent) * 100 : 0;

  String get displayStatus => status.replaceAll('_', ' ');

  /// Days remaining until effective date
  int get daysUntilEffective =>
      effectiveDate.difference(DateTime.now()).inDays;

  bool get isTribunalInvolved =>
      status == 'tribunal_referred' || status == 'tribunal_determined';
}
