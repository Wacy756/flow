import 'incident.dart';

/// The one place that decides what a contractor is told about their money.
///
/// IMPORTANT — Abode has no automated payment rail. There is no Stripe Connect,
/// no bank payout, no wallet. When a landlord approves a job, nothing is
/// transferred: the landlord pays the contractor directly (bank transfer, cash,
/// invoice) and then records that here.
///
/// So the vocabulary is deliberately narrow:
///   * "Approved for payment" — the landlord signed off the amount. No money
///     has moved. Never call this "released", "sent" or "paid".
///   * "Paid" — the landlord has confirmed they actually paid, and we hold a
///     method and a date to show for it.
///
/// Every contractor-facing surface must read its label from here rather than
/// inventing its own, or the wording drifts back to claiming payment that
/// hasn't happened. Stripe Connect is the intended future path.
enum PaymentState {
  /// Work submitted, landlord hasn't approved it yet.
  awaitingApproval,

  /// Landlord approved the amount. Nothing transferred yet.
  approvedForPayment,

  /// Landlord confirmed they paid the contractor off-platform.
  paid,

  /// Disputed — payment is on hold.
  withheld;

  static PaymentState of(Incident job) {
    if (job.status == 'disputed' || job.payoutStatus == 'withheld') {
      return PaymentState.withheld;
    }
    if (job.paymentStatus == 'payout_sent') return PaymentState.paid;
    if (job.payoutStatus == 'released') return PaymentState.approvedForPayment;
    return PaymentState.awaitingApproval;
  }

  /// Sentence-case label for rows, timelines and sheets.
  String get label => switch (this) {
    PaymentState.awaitingApproval   => 'Awaiting approval',
    PaymentState.approvedForPayment => 'Approved for payment',
    PaymentState.paid               => 'Paid',
    PaymentState.withheld           => 'Withheld',
  };

  /// Upper-case badge text. Kept short enough for a chip.
  String get badge => switch (this) {
    PaymentState.awaitingApproval   => 'AWAITING APPROVAL',
    PaymentState.approvedForPayment => 'APPROVED',
    PaymentState.paid               => 'PAID',
    PaymentState.withheld           => 'WITHHELD',
  };

  /// What this actually means for the contractor, in plain English.
  String get explanation => switch (this) {
    PaymentState.awaitingApproval =>
      'The landlord is reviewing your work. Nothing is due until they approve it.',
    PaymentState.approvedForPayment =>
      'The landlord has approved this amount and pays you directly. '
      'Abode does not hold or transfer the money.',
    PaymentState.paid =>
      'The landlord has confirmed they paid you. If you have not received it, '
      'contact them directly.',
    PaymentState.withheld =>
      'This job is disputed, so payment is on hold until it is resolved.',
  };

  bool get isPaid     => this == PaymentState.paid;
  bool get isApproved => this == PaymentState.approvedForPayment;
  /// Approved but not yet settled — what the landlord still owes.
  bool get isOutstanding => this == PaymentState.approvedForPayment;
}

/// How a landlord says they settled a payment. Mirrors the
/// payout_releases.settlement_method check constraint.
enum SettlementMethod {
  bankTransfer('bank_transfer', 'Bank transfer'),
  cash('cash', 'Cash'),
  cheque('cheque', 'Cheque'),
  invoice('invoice', 'Paid against invoice'),
  other('other', 'Other');

  const SettlementMethod(this.value, this.label);
  final String value;
  final String label;

  static String labelFor(String? value) => switch (value) {
    'bank_transfer' => 'Bank transfer',
    'cash'          => 'Cash',
    'cheque'        => 'Cheque',
    'invoice'       => 'Paid against invoice',
    'other'         => 'Other method',
    _               => 'Unrecorded method',
  };
}

/// A settlement record from payout_releases, joined onto a job.
class JobSettlement {
  final String jobId;
  final double? amount;
  final DateTime? approvedAt;
  final DateTime? settledAt;
  final String? method;
  final String? reference;

  const JobSettlement({
    required this.jobId,
    this.amount,
    this.approvedAt,
    this.settledAt,
    this.method,
    this.reference,
  });

  bool get isSettled => settledAt != null;
  String get methodLabel => SettlementMethod.labelFor(method);

  factory JobSettlement.fromJson(Map<String, dynamic> json) => JobSettlement(
    jobId: json['job_id'] as String,
    amount: (json['amount'] as num?)?.toDouble(),
    approvedAt: json['approved_at'] == null
        ? null
        : DateTime.tryParse(json['approved_at'] as String),
    settledAt: json['settled_at'] == null
        ? null
        : DateTime.tryParse(json['settled_at'] as String),
    method: json['settlement_method'] as String?,
    reference: json['settlement_reference'] as String?,
  );
}
