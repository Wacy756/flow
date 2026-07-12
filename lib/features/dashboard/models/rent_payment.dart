class RentPayment {
  final String id;
  final String tenancyId;
  final String? landlordId;
  final double amountDue;
  final double amountPaid;
  final DateTime dueDate;
  final DateTime? paidAt;
  final String status; // 'pending' | 'paid' | 'partial' | 'late' | 'missed' | 'collecting'
  final String? notes;
  final String? gcPaymentId;
  final String? gcPaymentStatus;

  const RentPayment({
    required this.id,
    required this.tenancyId,
    this.landlordId,
    required this.amountDue,
    required this.amountPaid,
    required this.dueDate,
    this.paidAt,
    required this.status,
    this.notes,
    this.gcPaymentId,
    this.gcPaymentStatus,
  });

  bool get hasDiscrepancy => notes?.startsWith('DISCREPANCY:') == true;
  String? get discrepancyNote => hasDiscrepancy ? notes!.substring('DISCREPANCY:'.length).trim() : null;

  bool get isPaid => status == 'paid' || paidAt != null;
  bool get isCollecting => status == 'collecting' ||
      (gcPaymentStatus != null && !['failed', 'cancelled', 'charged_back'].contains(gcPaymentStatus) && gcPaymentStatus != 'paid_out');
  bool get isOverdue =>
      !isPaid && dueDate.isBefore(DateTime.now());
  bool get isDueThisMonth {
    final now = DateTime.now();
    return dueDate.year == now.year && dueDate.month == now.month;
  }
  double get balance => amountDue - amountPaid;

  String get monthLabel {
    const months = ['Jan','Feb','Mar','Apr','May','Jun',
                    'Jul','Aug','Sep','Oct','Nov','Dec'];
    return '${months[dueDate.month - 1]} ${dueDate.year}';
  }

  factory RentPayment.fromJson(Map<String, dynamic> json) => RentPayment(
        id: json['id'] as String,
        tenancyId: json['tenancy_id'] as String,
        landlordId: json['landlord_id'] as String?,
        amountDue: (json['amount_due'] as num?)?.toDouble() ??
            (json['amount'] as num?)?.toDouble() ??
            0.0,
        amountPaid: (json['amount_paid'] as num?)?.toDouble() ?? 0.0,
        dueDate: DateTime.tryParse(json['due_date'] as String? ?? '') ??
            DateTime.now(),
        paidAt: json['paid_at'] != null
            ? DateTime.tryParse(json['paid_at'] as String)
            : json['paid_date'] != null
                ? DateTime.tryParse(json['paid_date'] as String)
                : null,
        status: json['status'] as String? ?? 'pending',
        notes: json['notes'] as String?,
        gcPaymentId: json['gc_payment_id'] as String?,
        gcPaymentStatus: json['gc_payment_status'] as String?,
      );
}
