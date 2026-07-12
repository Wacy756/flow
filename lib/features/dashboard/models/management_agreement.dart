class ManagementAgreement {
  final String id;
  final String propertyId;
  final String agentId;
  final String status;
  final DateTime createdAt;

  const ManagementAgreement({
    required this.id,
    required this.propertyId,
    required this.agentId,
    required this.status,
    required this.createdAt,
  });

  factory ManagementAgreement.fromJson(Map<String, dynamic> json) => ManagementAgreement(
        id: json['id'] as String? ?? '',
        propertyId: json['property_id'] as String? ?? '',
        agentId: json['agent_id'] as String? ?? '',
        status: json['status'] as String? ?? 'pending',
        createdAt: DateTime.parse(json['created_at'] as String),
      );
}
