// ─────────────────────────────────────────────────────────────────────────────
// Abode pricing — PER-PROPERTY, role-agnostic (single source of truth)
//
// PRICING MODEL (June 2026, UK market):
//   • Tenants — free forever.
//   • Your FIRST property is always free.
//   • From property 2, a per-property/month platform fee, banded (marginal),
//     IDENTICAL for landlords and agencies (no role arbitrage):
//        2–10  £3.50 each | 11–50 £2.50 | 51–150 £1.75 | 151+ £1.25 (custom 500+)
//     Minimum £10/mo once you hold 2+. Prices shown are annual-billed; monthly
//     billing is ~20% higher. Cost scales with portfolio (a 150-unit account
//     pays far more than a 40-unit one) — per-unit makes that automatic.
//   • All PAID accounts get the FULL feature suite.
//   • Team seats: 1 user included; extra seats £8/seat/mo.
//   • "Professional" pack (white-label + API + priority support) auto-unlocks at
//     ≥20 properties (or as an explicit upgrade).
//   • Contractors — no subscription, keep 96%, 4% per completed job.
//   • Usage add-ons: referencing £9–15/tenant, e-signing £2.50–6/doc.
//
// Benchmarks: Arthur ~£1/unit (w/ floor); OpenRent Pro £9.99 single; Goodlord
//   ~£15/tenancy. Per-unit £1–2 is market — priced on risk avoided.
//
// THIS FILE IS THE SOURCE OF TRUTH. The marketing site (pricing.astro) and the
// onboarding plan screens mirror these numbers — keep them in sync.
// ─────────────────────────────────────────────────────────────────────────────

/// Computes the per-property platform fee from portfolio size.
/// Role-agnostic: the unit rate is the same whether landlord or agency.
class AbodePricing {
  AbodePricing._();

  /// The first property is always free.
  static const int freeAllowance = 1;

  /// Minimum monthly charge (annual-billed) once you hold 2+ properties.
  static const double minMonthly = 10.0;

  /// Extra team seat / month (one user is always included).
  static const double seatMonthly = 8.0;

  /// White-label + API + priority ("Professional") auto-unlocks at this size.
  static const int professionalThreshold = 20;

  /// Monthly billing is ~20% higher than the annual-billed monthly rate.
  static const double monthlyUplift = 1.20;

  /// Marginal per-property monthly rate at 1-based portfolio position [pos].
  static double rateAt(int pos) {
    if (pos <= 10) return 3.50;   // properties 2–10
    if (pos <= 50) return 2.50;   // 11–50
    if (pos <= 150) return 1.75;  // 51–150
    return 1.25;                  // 151+
  }

  /// Annual-billed monthly price for a portfolio of [count] properties.
  /// Marginal banding by absolute position; the first property is free.
  ///   1 → £0 · 3 → £10 (min) · 5 → £14 · 40 → £106.50 · 150 → £306.50
  static double monthlyAnnualBilled(int count) {
    if (count <= freeAllowance) return 0;
    var total = 0.0;
    for (var pos = freeAllowance + 1; pos <= count; pos++) {
      total += rateAt(pos);
    }
    return total < minMonthly ? minMonthly : total;
  }

  /// Monthly-billed price (~20% higher than annual-billed).
  static double monthlyBilled(int count) {
    final base = monthlyAnnualBilled(count);
    return base == 0 ? 0 : base * monthlyUplift;
  }

  /// Annual-billed monthly total including [extraSeats] beyond the included one.
  static double monthlyWithSeats(int count, {int extraSeats = 0}) =>
      monthlyAnnualBilled(count) + extraSeats * seatMonthly;

  /// Blended £/property (annual-billed) — for "~£X/unit" copy.
  static double perUnit(int count) =>
      count <= freeAllowance ? 0 : monthlyAnnualBilled(count) / count;

  static bool isProfessional(int count) => count >= professionalThreshold;

  /// Format a £ amount, dropping trailing .00.
  static String fmt(double v) => v == v.roundToDouble()
      ? '£${v.toStringAsFixed(0)}'
      : '£${v.toStringAsFixed(2)}';
}

/// Account plan. Under the per-property model this collapses to:
///   free        → Starter: your first property, free forever (1 property cap)
///   essential   → Abode: the standard paid per-property plan (full suite)
///   pro         → Professional: Abode + white-label, API & priority support
/// `essential`/`pro` are retained as the paid + professional tiers (and for
/// back-compat with stored `selected_plan` values / RevenueCat entitlements).
enum AbodePlan {
  free,
  essential,
  pro;

  static AbodePlan fromString(String? value) => switch (value) {
    'essential' => AbodePlan.essential,
    'pro'       => AbodePlan.pro,
    _           => AbodePlan.free,
  };

  String get id => name;

  /// Any non-free plan is a paying account and gets the full feature suite.
  bool get isPaid => this != AbodePlan.free;

  String get displayName => switch (this) {
    AbodePlan.free      => 'Starter',
    AbodePlan.essential => 'Abode',
    AbodePlan.pro       => 'Professional',
  };

  /// Per-property model: free = 1 property; paid = unlimited.
  /// null = unlimited.
  int? get maxProperties =>
      this == AbodePlan.free ? AbodePricing.freeAllowance : null;

  /// Display price. The real charge is computed per-portfolio via [AbodePricing].
  String get price => switch (this) {
    AbodePlan.free => '£0',
    _              => 'From £3.50',
  };

  String get period => switch (this) {
    AbodePlan.free => 'forever',
    _              => '/ property · mo',
  };

  String get description => switch (this) {
    AbodePlan.free      => 'Your first property — free forever',
    AbodePlan.essential => 'Per property — every feature included',
    AbodePlan.pro       => 'For agencies & 20+ portfolios — white-label, API & priority',
  };

  /// Per-tenant referencing fee (usage add-on; lower for paid accounts).
  double get referencingFee => this == AbodePlan.free ? 15.0 : 9.0;

  /// Per-document e-signing fee (usage add-on; lower for paid accounts).
  double get eSignFee => this == AbodePlan.free ? 6.0 : 2.50;

  bool can(PlanFeature feature) => index >= feature.requiredPlanIndex;

  List<String> get featureList => switch (this) {
    AbodePlan.free => [
      'Your first property — free forever',
      'Tenant & tenancy management',
      'Maintenance & incident tracking',
      'Manual rent tracking',
      'Right to Rent check log',
      'In-app messaging',
      '£15/tenant referencing · £6/doc e-signing',
    ],
    AbodePlan.essential => [
      'Unlimited properties — billed per property',
      'First property always free',
      'Everything in Starter, plus:',
      'Contractor marketplace',
      'Full compliance suite & document vault',
      'Rent ledger & arrears alerts',
      'Legal notices (S13, S8) & Awaab\'s Law tracking',
      'Portfolio analytics & reporting',
      '1 team seat included (+£8/seat)',
      '£9/tenant referencing · £2.50/doc e-signing',
    ],
    AbodePlan.pro => [
      'Everything in Abode',
      'White-label & custom branding',
      'API access',
      'Priority support (same-day)',
      'Auto-included at 20+ properties',
    ],
  };

  String get annualSaving => switch (this) {
    AbodePlan.free => '',
    _              => 'Save ~20% billed annually',
  };
}

/// Individual gated features — each knows the minimum plan required.
/// Under the unified model every premium feature unlocks on any PAID plan
/// (index 1); API access is part of the Professional pack (index 2).
enum PlanFeature {
  documentVault         (requiredPlanIndex: 1, label: 'Document Vault'),
  contractorMarketplace (requiredPlanIndex: 1, label: 'Contractor Marketplace'),
  legalLetters          (requiredPlanIndex: 1, label: 'Legal Notice Generator'),
  fullCompliance        (requiredPlanIndex: 1, label: 'Full Compliance Suite'),
  rentLedger            (requiredPlanIndex: 1, label: 'Rent Ledger & Arrears'),
  teamAccess            (requiredPlanIndex: 1, label: 'Team Access'),
  analytics             (requiredPlanIndex: 1, label: 'Analytics & Reporting'),
  apiAccess             (requiredPlanIndex: 2, label: 'API Access');

  final int requiredPlanIndex;
  final String label;
  const PlanFeature({required this.requiredPlanIndex, required this.label});

  AbodePlan get requiredPlan => AbodePlan.values[requiredPlanIndex];
}
