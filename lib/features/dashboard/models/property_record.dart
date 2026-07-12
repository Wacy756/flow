/// A property owned by a landlord, with optional active tenancy info.
class PropertyRecord {
  final String id;
  final String landlordId;
  final String addressLine1;
  final String? addressLine2;
  final String? town;
  final String postcode;
  final String? propertyType;
  final int? numBedrooms;
  final int? numBathrooms;
  final String? agentId;
  final DateTime createdAt;

  // ── EPC (Energy Performance Certificate) ─────────────────────────────────
  /// 'A' | 'B' | 'C' | 'D' | 'E' | 'F' | 'G'
  final String? epcRating;
  final int? epcScore;
  final String? epcCertUrl;
  final DateTime? epcExpiryDate;
  final DateTime? epcFetchedAt;

  /// Tenancy rows joined from the `tenancies` table (may be empty → vacant).
  final List<_LinkedTenancy> tenancies;

  const PropertyRecord({
    required this.id,
    required this.landlordId,
    required this.addressLine1,
    required this.postcode,
    required this.tenancies,
    this.addressLine2,
    this.town,
    this.propertyType,
    this.numBedrooms,
    this.numBathrooms,
    this.agentId,
    required this.createdAt,
    this.epcRating,
    this.epcScore,
    this.epcCertUrl,
    this.epcExpiryDate,
    this.epcFetchedAt,
  });

  bool get isVacant => tenancies.isEmpty ||
      tenancies.every((t) => t.status == 'ended' || t.status == 'terminated');

  String get displayAddress {
    final parts = [addressLine1, if (town != null) town, postcode];
    return parts.join(', ');
  }

  factory PropertyRecord.fromJson(Map<String, dynamic> json) {
    final rawTenancies = json['tenancies'] as List? ?? [];
    return PropertyRecord(
      id: json['id'] as String,
      landlordId: json['landlord_id'] as String,
      addressLine1: json['address_line_1'] as String? ?? '',
      addressLine2: json['address_line_2'] as String?,
      town: json['town'] as String?,
      postcode: json['postcode'] as String? ?? '',
      propertyType: json['property_type'] as String?,
      numBedrooms: json['num_bedrooms'] as int?,
      numBathrooms: json['num_bathrooms'] as int?,
      agentId: json['agent_id'] as String?,
      createdAt: DateTime.tryParse(json['created_at'] as String? ?? '') ?? DateTime.now(),
      epcRating: json['epc_rating'] as String?,
      epcScore: json['epc_score'] as int?,
      epcCertUrl: json['epc_cert_url'] as String?,
      epcExpiryDate: json['epc_expiry_date'] == null
          ? null : DateTime.tryParse(json['epc_expiry_date'] as String),
      epcFetchedAt: json['epc_fetched_at'] == null
          ? null : DateTime.tryParse(json['epc_fetched_at'] as String),
      tenancies: rawTenancies
          .map((t) => _LinkedTenancy.fromJson(Map<String, dynamic>.from(t as Map)))
          .toList(),
    );
  }
}

class _LinkedTenancy {
  final String id;
  final String status;
  final String? tenantName;
  final String? tenantEmail;
  final double? monthlyRent;
  final String? startDate;
  final String? endDate;

  const _LinkedTenancy({
    required this.id,
    required this.status,
    this.tenantName,
    this.tenantEmail,
    this.monthlyRent,
    this.startDate,
    this.endDate,
  });

  factory _LinkedTenancy.fromJson(Map<String, dynamic> json) {
    final tenant = json['tenant'] as Map<String, dynamic>?;
    return _LinkedTenancy(
      id: json['id'] as String,
      status: json['status'] as String? ?? 'pending',
      tenantName: tenant?['full_name'] as String?,
      tenantEmail: tenant?['email'] as String?,
      monthlyRent: (json['monthly_rent'] as num?)?.toDouble(),
      startDate: json['start_date'] as String?,
      endDate: json['end_date'] as String?,
    );
  }

  String get displayStatus => switch (status) {
    'active'        => 'Active',
    'pending'       => 'Pending',
    'expiring_soon' => 'Expiring',
    'holding_over'  => 'Holding over',
    _               => status,
  };
}
