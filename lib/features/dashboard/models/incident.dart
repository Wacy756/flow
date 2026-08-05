class Incident {
  final String id;
  final String title;
  final String description;
  final String status; // reported | approved | visit_requested | visit_confirmed | quoted | in_progress | work_submitted | completed | disputed
  final String? category;
  final DateTime createdAt;
  final String? tenantId;
  final String? tenancyId;
  final List<String> mediaUrls;
  final double? quoteAmount;
  /// Abode's platform fee cut, stored per-job. Currently always 0 — see
  /// PlatformFee.kPlatformFeeLive in payment_state.dart. Not yet collected.
  final double? platformFee;
  /// What the contractor actually receives (quoteAmount - platformFee).
  /// Equal to quoteAmount today, since platformFee is 0.
  final double? contractorPayout;
  /// 'unpaid' = not yet settled | 'payout_sent' = the landlord has confirmed
  /// they paid the contractor off-platform. Abode moves no money itself.
  final String paymentStatus;
  /// 'pending' | 'held' = awaiting landlord approval;
  /// 'released' = APPROVED FOR PAYMENT (nothing has been transferred);
  /// 'withheld' = disputed.
  final String payoutStatus;
  final DateTime? quoteAcceptedAt;
  final DateTime? paymentConfirmedAt;
  final bool isTenantCompleted;
  final bool isContractorCompleted;
  final String? contractorId;
  final List<String> declinedBy;

  // Visit scheduling
  final List<Map<String, dynamic>> visitSlots;
  final Map<String, dynamic>? confirmedVisitSlot;

  // Joined — tenant
  final String? tenantName;
  final String? tenantEmail;
  // Joined — contractor
  final String? contractorName;
  final String? contractorPhone;
  final String? contractorEmail;
  // Joined — property
  final String? propertyAddress;
  final String? propertyPostcode;
  final double? distanceMeters;

  // ── Awaab's Law fields ────────────────────────────────────────────────────
  /// Whether this incident is tracked under Awaab's Law
  final bool isAwaabsLaw;
  /// Hazard category (damp_mould, excess_cold, fire, etc.)
  final String? awaabsCategory;
  /// Emergency hazard — 24-hour response required
  final bool isEmergency;
  /// When the hazard was formally identified / reported
  final DateTime? hazardIdentifiedAt;
  /// Deadline to complete investigation (14 days from identification)
  final DateTime? investigationDeadline;
  /// Deadline to begin repair works (after investigation)
  final DateTime? repairStartDeadline;
  /// Emergency fix deadline (24 hours from identification)
  final DateTime? emergencyDeadline;
  /// Whether this has been escalated due to missed deadlines
  final bool awaabsEscalated;

  // ── Dispute fields ────────────────────────────────────────────────────────
  final String? disputeReason;
  final DateTime? disputeRaisedAt;
  final String? contractorDisputeResponse;
  final DateTime? contractorDisputeResponseAt;
  final DateTime? disputeResolvedAt;
  final String? disputeResolution;

  const Incident({
    required this.id,
    required this.title,
    required this.description,
    required this.status,
    this.category,
    required this.createdAt,
    this.tenantId,
    this.tenancyId,
    this.mediaUrls = const [],
    this.quoteAmount,
    this.platformFee,
    this.contractorPayout,
    this.paymentStatus = 'unpaid',
    this.payoutStatus = 'pending',
    this.quoteAcceptedAt,
    this.paymentConfirmedAt,
    this.isTenantCompleted = false,
    this.isContractorCompleted = false,
    this.contractorId,
    this.declinedBy = const [],
    this.visitSlots = const [],
    this.confirmedVisitSlot,
    this.tenantName,
    this.tenantEmail,
    this.contractorName,
    this.contractorPhone,
    this.contractorEmail,
    this.propertyAddress,
    this.propertyPostcode,
    this.distanceMeters,
    // Awaab's Law
    this.isAwaabsLaw = false,
    this.awaabsCategory,
    this.isEmergency = false,
    this.hazardIdentifiedAt,
    this.investigationDeadline,
    this.repairStartDeadline,
    this.emergencyDeadline,
    this.awaabsEscalated = false,
    this.disputeReason,
    this.disputeRaisedAt,
    this.contractorDisputeResponse,
    this.contractorDisputeResponseAt,
    this.disputeResolvedAt,
    this.disputeResolution,
  });

  factory Incident.fromJson(Map<String, dynamic> json) {
    String? tenantName, tenantEmail;
    final tenantRaw = json['tenant'];
    if (tenantRaw is Map<String, dynamic>) {
      tenantName = tenantRaw['full_name'] as String?;
      tenantEmail = tenantRaw['email'] as String?;
    } else {
      // From RPC mapped fields
      tenantName = json['tenant_name'] as String?;
    }

    String? contractorName, contractorPhone, contractorEmail;
    final contractorRaw = json['contractor'];
    if (contractorRaw is Map<String, dynamic>) {
      contractorName  = contractorRaw['full_name'] as String?;
      contractorPhone = contractorRaw['phone'] as String?;
      contractorEmail = contractorRaw['email'] as String?;
    }

    String? propertyAddress, propertyPostcode;
    final propRaw = json['property'];
    if (propRaw is Map<String, dynamic>) {
      propertyAddress = propRaw['address_line_1'] as String?;
      propertyPostcode = propRaw['postcode'] as String?;
    } else {
      propertyAddress = json['property_address'] as String?;
      propertyPostcode = json['property_postcode'] as String?;
    }

    final mediaRaw = json['media_urls'];
    final List<String> media = mediaRaw is List
        ? mediaRaw.map((e) => e.toString()).toList()
        : [];

    final declinedRaw = json['declined_by'];
    final List<String> declined = declinedRaw is List
        ? declinedRaw.map((e) => e.toString()).toList()
        : [];

    return Incident(
      id: json['id'] as String? ?? '',
      title: json['title'] as String? ?? '',
      description: json['description'] as String? ?? '',
      status: json['status'] as String? ?? 'reported',
      category: json['category'] as String?,
      createdAt: DateTime.tryParse(json['created_at'] as String? ?? '') ??
          DateTime.now(),
      tenantId: json['tenant_id'] as String?,
      tenancyId: json['tenancy_id'] as String?,
      mediaUrls: media,
      quoteAmount:        (json['quote_amount']       as num?)?.toDouble(),
      platformFee:        (json['platform_fee']       as num?)?.toDouble(),
      contractorPayout:   (json['contractor_payout']  as num?)?.toDouble(),
      paymentStatus:      json['payment_status']      as String? ?? 'unpaid',
      payoutStatus:       json['payout_status']       as String? ?? 'pending',
      quoteAcceptedAt:    json['quote_accepted_at'] == null ? null
          : DateTime.tryParse(json['quote_accepted_at'] as String),
      // .toLocal(): Supabase returns timestamptz as UTC. Comparing or
      // formatting a UTC-flagged DateTime against local wall-clock values
      // (DateFormat, DateTime.now().month) silently uses UTC calendar
      // fields — correct instant, wrong displayed day. Convert once here so
      // every consumer gets local-correct .day/.month/.year for free.
      paymentConfirmedAt: json['payment_confirmed_at'] == null ? null
          : DateTime.tryParse(json['payment_confirmed_at'] as String)?.toLocal(),
      isTenantCompleted: json['is_tenant_completed'] as bool? ?? false,
      isContractorCompleted: json['is_contractor_completed'] as bool? ?? false,
      contractorId: json['contractor_id'] as String?,
      declinedBy: declined,
      visitSlots: (json['visit_slots'] as List?)
              ?.map((e) => Map<String, dynamic>.from(e as Map))
              .toList() ??
          [],
      confirmedVisitSlot: json['confirmed_visit_slot'] == null
          ? null
          : Map<String, dynamic>.from(json['confirmed_visit_slot'] as Map),
      tenantName: tenantName,
      tenantEmail: tenantEmail,
      contractorName: contractorName,
      contractorPhone: contractorPhone,
      contractorEmail: contractorEmail,
      propertyAddress: propertyAddress,
      propertyPostcode: propertyPostcode,
      distanceMeters: (json['distance_meters'] as num?)?.toDouble(),
      // Awaab's Law
      isAwaabsLaw: json['is_awaabs_law'] as bool? ?? false,
      awaabsCategory: json['awaabs_category'] as String?,
      isEmergency: json['is_emergency'] as bool? ?? false,
      hazardIdentifiedAt: json['hazard_identified_at'] == null
          ? null
          : DateTime.tryParse(json['hazard_identified_at'] as String),
      investigationDeadline: json['investigation_deadline'] == null
          ? null
          : DateTime.tryParse(json['investigation_deadline'] as String),
      repairStartDeadline: json['repair_start_deadline'] == null
          ? null
          : DateTime.tryParse(json['repair_start_deadline'] as String),
      emergencyDeadline: json['emergency_deadline'] == null
          ? null
          : DateTime.tryParse(json['emergency_deadline'] as String),
      awaabsEscalated: json['awaabs_escalated'] as bool? ?? false,
      disputeReason: json['dispute_reason'] as String?,
      disputeRaisedAt: json['dispute_raised_at'] == null
          ? null
          : DateTime.tryParse(json['dispute_raised_at'] as String),
      contractorDisputeResponse: json['contractor_dispute_response'] as String?,
      contractorDisputeResponseAt: json['contractor_dispute_response_at'] == null
          ? null
          : DateTime.tryParse(json['contractor_dispute_response_at'] as String),
      disputeResolvedAt: json['dispute_resolved_at'] == null
          ? null
          : DateTime.tryParse(json['dispute_resolved_at'] as String),
      disputeResolution: json['dispute_resolution'] as String?,
    );
  }

  String get displayStatus => status.replaceAll('_', ' ');

  bool get isActive => status != 'completed';

  // ── Response clock ─────────────────────────────────────────────────────────
  // The Awaab's Law deadlines were stored but never shown to the tenant, who
  // only saw a bare age like "56d ago" in red with no explanation. These
  // getters expose the next live deadline so any surface can render it.

  /// The next deadline that still applies, earliest first, or null if none.
  ({DateTime at, String label})? get nextDeadline {
    if (!isActive) return null;
    final candidates = <({DateTime at, String label})>[
      if (isEmergency && emergencyDeadline != null)
        (at: emergencyDeadline!, label: 'Emergency response due'),
      if (investigationDeadline != null)
        (at: investigationDeadline!, label: 'Investigation due'),
      if (repairStartDeadline != null)
        (at: repairStartDeadline!, label: 'Repair work due to start'),
    ]..sort((a, b) => a.at.compareTo(b.at));
    return candidates.isEmpty ? null : candidates.first;
  }

  /// Whole days until [nextDeadline]; negative once it has passed.
  int? get daysToDeadline {
    final d = nextDeadline;
    if (d == null) return null;
    final now = DateTime.now();
    return DateTime(d.at.year, d.at.month, d.at.day)
        .difference(DateTime(now.year, now.month, now.day))
        .inDays;
  }

  bool get isDeadlineBreached {
    final days = daysToDeadline;
    return awaabsEscalated || (days != null && days < 0);
  }

  /// Days since the tenant reported it, regardless of Awaab's Law status.
  int get ageInDays => DateTime.now().difference(createdAt).inDays;

  /// A non-Awaab repair that has been sitting open a long time. Used to give
  /// the tenant an escalation route rather than an unexplained red age label.
  bool get isStalled => isActive && !isAwaabsLaw && ageInDays >= 28;
}