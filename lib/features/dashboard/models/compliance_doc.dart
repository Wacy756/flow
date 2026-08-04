class ComplianceDoc {
  final String id;
  final String tenancyId;
  final String docType;
  final String filePath;
  final String fileName;
  final String? uploadedBy;

  const ComplianceDoc({
    required this.id,
    required this.tenancyId,
    required this.docType,
    required this.filePath,
    required this.fileName,
    this.uploadedBy,
  });

  factory ComplianceDoc.fromJson(Map<String, dynamic> json) => ComplianceDoc(
        id: json['id'] as String,
        tenancyId: json['tenancy_id'] as String,
        docType: json['doc_type'] as String,
        filePath: json['file_path'] as String,
        fileName: json['file_name'] as String,
        uploadedBy: json['uploaded_by'] as String?,
      );

  bool get isExternal => filePath.startsWith('EXT:');
}

/// Documents the landlord must legally provide to the tenant.
/// Right to Rent is a landlord compliance record — NOT given to tenants.
const List<String> kComplianceDocTypes = [
  'Tenancy agreement',
  'How to Rent Guide',
  'EPC (Energy Performance Certificate)',
  'Gas Safety',
  'EICR (Electrical Installation Condition Report)',
];
