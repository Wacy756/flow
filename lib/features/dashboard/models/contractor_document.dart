class ContractorDocument {
  final String id;
  final String contractorId;
  final String docType; // 'public_liability' | 'gas_safe' | 'niceic' | 'other'
  final String fileUrl;
  final String fileName;
  final String? certNumber;
  final DateTime? expiryDate;
  final String status; // 'pending' | 'approved' | 'rejected'
  final String? rejectionReason;
  final DateTime uploadedAt;

  const ContractorDocument({
    required this.id,
    required this.contractorId,
    required this.docType,
    required this.fileUrl,
    required this.fileName,
    this.certNumber,
    this.expiryDate,
    this.status = 'pending',
    this.rejectionReason,
    required this.uploadedAt,
  });

  factory ContractorDocument.fromJson(Map<String, dynamic> json) =>
      ContractorDocument(
        id: json['id'] as String,
        contractorId: json['contractor_id'] as String,
        docType: json['doc_type'] as String,
        fileUrl: json['file_url'] as String,
        fileName: json['file_name'] as String? ?? '',
        certNumber: json['cert_number'] as String?,
        expiryDate: json['expiry_date'] == null
            ? null
            : DateTime.tryParse(json['expiry_date'] as String),
        status: json['status'] as String? ?? 'pending',
        rejectionReason: json['rejection_reason'] as String?,
        uploadedAt: DateTime.tryParse(json['uploaded_at'] as String? ?? '') ??
            DateTime.now(),
      );

  String get docTypeLabel => switch (docType) {
        'public_liability' => 'Public Liability Insurance',
        'gas_safe' => 'Gas Safe Certificate',
        'niceic' => 'NICEIC / Electrical Cert',
        _ => 'Other Document',
      };
}
