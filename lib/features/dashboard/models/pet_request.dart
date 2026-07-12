/// Pet Permission Request — RRA grants tenants the right to request pets
class PetRequest {
  final String id;
  final String tenancyId;

  /// Tenant user id who made the request
  final String tenantId;

  final String petType;   // 'dog' | 'cat' | 'rabbit' | 'bird' | 'fish' | 'other'
  final String petBreed;
  final String? petName;
  final String? petDescription;

  /// Landlord/agent must respond within 42 days under the RRA
  final DateTime requestedAt;
  final DateTime responseDeadline; // requestedAt + 42 days

  final String status; // 'pending' | 'approved' | 'refused' | 'conditionally_approved'

  /// If refused — the reason (must be reasonable under RRA)
  final String? refusalReason;

  /// Any conditions attached to approval (e.g. additional deposit, insurance)
  final String? conditions;

  final DateTime? respondedAt;

  final DateTime createdAt;

  /// Optional notes from the tenant about the pet
  final String? notes;

  const PetRequest({
    required this.id,
    required this.tenancyId,
    required this.tenantId,
    required this.petType,
    required this.petBreed,
    this.petName,
    this.petDescription,
    required this.requestedAt,
    required this.responseDeadline,
    required this.status,
    this.refusalReason,
    this.conditions,
    this.respondedAt,
    required this.createdAt,
    this.notes,
  });

  factory PetRequest.fromJson(Map<String, dynamic> json) => PetRequest(
        id: json['id'] as String,
        tenancyId: json['tenancy_id'] as String,
        tenantId: json['tenant_id'] as String,
        petType: json['pet_type'] as String? ?? 'other',
        petBreed: json['pet_breed'] as String? ?? '',
        petName: json['pet_name'] as String?,
        petDescription: json['pet_description'] as String?,
        requestedAt: DateTime.parse(json['requested_at'] as String),
        responseDeadline:
            DateTime.parse(json['response_deadline'] as String),
        status: json['status'] as String? ?? 'pending',
        refusalReason: json['refusal_reason'] as String?,
        conditions: json['conditions'] as String?,
        respondedAt: json['responded_at'] == null
            ? null
            : DateTime.tryParse(json['responded_at'] as String),
        createdAt:
            DateTime.tryParse(json['created_at'] as String? ?? '') ??
                DateTime.now(),
      );

  bool get isPending => status == 'pending';
  bool get isOverdue =>
      isPending && DateTime.now().isAfter(responseDeadline);

  int get daysUntilDeadline =>
      responseDeadline.difference(DateTime.now()).inDays;

  String get displayStatus => status.replaceAll('_', ' ');

  String get petEmoji => switch (petType) {
    'dog'   => '🐶',
    'cat'   => '🐱',
    'rabbit'=> '🐰',
    'bird'  => '🐦',
    'fish'  => '🐠',
    _       => '🐾',
  };
}
