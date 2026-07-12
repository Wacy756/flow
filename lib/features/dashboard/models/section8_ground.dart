/// Section 8 Notice — mandatory / discretionary grounds under the RRA
class Section8Ground {
  final String id;
  final String tenancyId;

  /// Ground number as string, e.g. '8', '10', '11', '14'
  final String groundNumber;
  final String groundType; // 'mandatory' | 'discretionary'
  final String description;

  /// Date the Section 8 notice was formally served
  final DateTime noticeServedDate;

  /// Earliest date the landlord can apply to court
  final DateTime? earliestCourtDate;

  /// Current status of this ground/notice
  final String status; // 'notice_served' | 'court_applied' | 'hearing_listed' | 'order_granted' | 'withdrawn'

  /// Free-text notes / supporting evidence summary
  final String? notes;

  /// Total rent arrears amount (if grounds 8/10/11)
  final double? arrearsAmount;

  final DateTime createdAt;

  const Section8Ground({
    required this.id,
    required this.tenancyId,
    required this.groundNumber,
    required this.groundType,
    required this.description,
    required this.noticeServedDate,
    this.earliestCourtDate,
    required this.status,
    this.notes,
    this.arrearsAmount,
    required this.createdAt,
  });

  factory Section8Ground.fromJson(Map<String, dynamic> json) => Section8Ground(
        id: json['id'] as String,
        tenancyId: json['tenancy_id'] as String,
        groundNumber: json['ground_number'] as String,
        groundType: json['ground_type'] as String? ?? 'discretionary',
        description: json['description'] as String? ?? '',
        noticeServedDate:
            DateTime.parse(json['notice_served_date'] as String),
        earliestCourtDate: json['earliest_court_date'] == null
            ? null
            : DateTime.tryParse(json['earliest_court_date'] as String),
        status: json['status'] as String? ?? 'notice_served',
        notes: json['notes'] as String?,
        arrearsAmount: (json['arrears_amount'] as num?)?.toDouble(),
        createdAt:
            DateTime.tryParse(json['created_at'] as String? ?? '') ??
                DateTime.now(),
      );

  String get displayStatus => status.replaceAll('_', ' ');

  bool get isMandatory => groundType == 'mandatory';
}

/// Lookup data for all RRA Section 8 grounds
const kSection8Grounds = <String, Map<String, String>>{
  '8':  {'type': 'mandatory',    'label': 'Ground 8 — Rent Arrears (≥2 months)'},
  '10': {'type': 'discretionary','label': 'Ground 10 — Some Rent Arrears'},
  '11': {'type': 'discretionary','label': 'Ground 11 — Persistent Late Payment'},
  '12': {'type': 'discretionary','label': 'Ground 12 — Breach of Tenancy'},
  '13': {'type': 'discretionary','label': 'Ground 13 — Deterioration of Property'},
  '14': {'type': 'discretionary','label': 'Ground 14 — Nuisance / Annoyance'},
  '14A':{'type': 'mandatory',    'label': 'Ground 14A — Domestic Violence'},
  '17': {'type': 'discretionary','label': 'Ground 17 — False Statement'},
};
