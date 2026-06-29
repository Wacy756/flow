/// Compliance Certificate — tracks property safety certs required under UK law
class ComplianceCertificate {
  final String id;
  final String tenancyId; // empty string when cert is property-level (no tenancy)
  final String? propertyId;

  final String certType; // 'gas_safety' | 'eicr' | 'epc' | 'pat_test' | 'fire_risk' | 'legionella' | 'other'
  final String? certRef;

  final DateTime issuedDate;
  final DateTime expiryDate;

  /// Who issued / carried out the certificate
  final String? issuedBy;

  final String status; // 'valid' | 'expiring_soon' | 'expired' | 'missing'

  /// Storage URL for the certificate document
  final String? documentUrl;

  final DateTime createdAt;

  const ComplianceCertificate({
    required this.id,
    required this.tenancyId,
    this.propertyId,
    required this.certType,
    this.certRef,
    required this.issuedDate,
    required this.expiryDate,
    this.issuedBy,
    required this.status,
    this.documentUrl,
    required this.createdAt,
  });

  factory ComplianceCertificate.fromJson(Map<String, dynamic> json) =>
      ComplianceCertificate(
        id: json['id'] as String,
        tenancyId: json['tenancy_id'] as String? ?? '',
        propertyId: json['property_id'] as String?,
        certType: json['cert_type'] as String? ?? 'other',
        certRef: json['cert_ref'] as String?,
        issuedDate: DateTime.parse(json['issued_date'] as String),
        expiryDate: DateTime.parse(json['expiry_date'] as String),
        issuedBy: json['issued_by'] as String?,
        status: json['status'] as String? ?? 'valid',
        documentUrl: json['document_url'] as String?,
        createdAt:
            DateTime.tryParse(json['created_at'] as String? ?? '') ??
                DateTime.now(),
      );

  bool get isExpired => DateTime.now().isAfter(expiryDate);

  bool get isExpiringSoon {
    final daysLeft = daysUntilExpiry;
    return daysLeft >= 0 && daysLeft <= 90;
  }

  int get daysUntilExpiry =>
      expiryDate.difference(DateTime.now()).inDays;

  String get displayType => switch (certType) {
    'gas_safety'  => 'Gas Safety (CP12)',
    'eicr'        => 'EICR',
    'epc'         => 'EPC',
    'pat_test'    => 'PAT Test',
    'fire_risk'   => 'Fire Risk Assessment',
    'legionella'  => 'Legionella Risk',
    _             => 'Certificate',
  };

  String get statusColourCode => switch (status) {
    'expired'       => 'red',
    'expiring_soon' => 'amber',
    'missing'       => 'red',
    _               => 'green',
  };
}
