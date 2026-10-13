// ─────────────────────────────────────────────────────────────────────────────
// Abode pricing — 30-day trial, then banded by portfolio size.
//
// WHY NOT "FIRST PROPERTY FREE FOREVER":
//   A capacity-limited free tier is gamed by registering one account per
//   property, and the people most likely to do it are exactly the target
//   segment (2–4 properties). A time-limited trial is far harder to abuse:
//   re-registering means abandoning the tenancy record, compliance history and
//   the GoCardless mandate — which would force the tenant to re-authorise a
//   Direct Debit. Nobody does that to their tenant to save £10.
//
// MODEL:
//   • Tenants — free forever (demand side; nothing to game).
//   • Contractors — no subscription; 4% per completed job.
//   • Landlords & agents — 30 days free, no card. Then banded, role-agnostic
//     so an agency can't dodge pricing by registering as a landlord:
//        1–4 → £9.99 · 5–14 → £19.99 · 15–49 → £49 · 50+ → £1.25/property
//   • Bands PRICE the account; they are NOT caps. Nobody is ever blocked for
//     holding too many properties — they move up a band.
//   • When a trial lapses the account goes READ-ONLY, not locked: everything
//     stays visible, nothing can be created. A lapsed account is a dormant
//     lead, not a lost one, and we never hold compliance records hostage.
//
// SOURCE OF TRUTH: this mirrors public.abode_price_band() and
// public.abode_account_state() in the database, which are the *enforced*
// versions (migration: trial_and_banded_pricing_entitlements). Anything here is
// presentation only — never rely on it as a security boundary.
// ─────────────────────────────────────────────────────────────────────────────

/// Server-computed account state. Mirrors `public.abode_account_state()`.
enum AbodeAccountState {
  trial,
  active,
  readOnly;

  static AbodeAccountState fromString(String? v) => switch (v) {
    'trial'     => AbodeAccountState.trial,
    'active'    => AbodeAccountState.active,
    _           => AbodeAccountState.readOnly,
  };

  /// Can this account create properties, tenancies and collect rent?
  bool get canWrite => this != AbodeAccountState.readOnly;

  bool get isTrialing => this == AbodeAccountState.trial;
}

/// A pricing band. Mirrors `public.abode_price_band(int)`.
class AbodeBand {
  final String tier;
  final String label;
  final int monthlyPence;
  const AbodeBand(this.tier, this.label, this.monthlyPence);

  double get monthly => monthlyPence / 100;

  String get priceLabel {
    final v = monthly;
    return v == v.roundToDouble()
        ? '£${v.toStringAsFixed(0)}'
        : '£${v.toStringAsFixed(2)}';
  }
}

class AbodePricing {
  AbodePricing._();

  /// Free trial length for landlords and agents. No card required.
  static const int trialDays = 30;

  /// Per-property rate once a book passes [meteredFrom] properties.
  static const int meteredPencePerProperty = 125;
  static const int meteredFrom = 50;

  /// Agreed platform fee rate for contractor jobs, once collection is live.
  /// NOT currently charged — see PlatformFee.kPlatformFeeLive in
  /// payment_state.dart. There is no mechanism collecting this today: the
  /// landlord pays the contractor directly, in full. It activates when
  /// Stripe Connect direct charges ship in-app payment.
  static const double contractorFeeRate = 0.04;

  static const List<AbodeBand> bands = [
    AbodeBand('starter', '1–4 properties', 999),
    AbodeBand('growth', '5–14 properties', 1999),
    AbodeBand('portfolio', '15–49 properties', 4900),
  ];

  /// Band for a portfolio of [count] properties.
  ///   0–4 → £9.99 · 5 → £19.99 · 15 → £49 · 50 → £62.50 · 150 → £187.50
  static AbodeBand bandFor(int count) {
    if (count >= meteredFrom) {
      return AbodeBand(
        'enterprise',
        '$meteredFrom+ properties',
        count * meteredPencePerProperty,
      );
    }
    if (count >= 15) return bands[2];
    if (count >= 5) return bands[1];
    return bands[0];
  }

  static double monthlyFor(int count) => bandFor(count).monthly;

  /// Headline price used across marketing and onboarding.
  static String get headline => '£9.99';

  static String fmt(double v) => v == v.roundToDouble()
      ? '£${v.toStringAsFixed(0)}'
      : '£${v.toStringAsFixed(2)}';
}

/// Stored plan identifier. Retained for back-compat with existing
/// `profiles.selected_plan` values and RevenueCat entitlements.
///
/// Under the trial model the *enforced* distinction is
/// [AbodeAccountState], not this. Treat this as a label.
enum AbodePlan {
  free,
  essential,
  pro;

  static AbodePlan fromString(String? value) => switch (value) {
    'essential' => AbodePlan.essential,
    'pro' => AbodePlan.pro,
    _ => AbodePlan.free,
  };

  String get id => name;

  bool get isPaid => this != AbodePlan.free;

  String get displayName => switch (this) {
    AbodePlan.free => 'Trial',
    AbodePlan.essential => 'Abode',
    AbodePlan.pro => 'Abode Portfolio',
  };

  /// Bands price the account rather than capping it, so there is no property
  /// limit on any plan. Kept so existing callers still compile; `null` means
  /// unlimited. Enforcement of *write access* lives server-side in
  /// `enforce_write_entitlement()`.
  int? get maxProperties => null;

  String get price => switch (this) {
    AbodePlan.free => '£0',
    _ => AbodePricing.headline,
  };

  String get period => switch (this) {
    AbodePlan.free => 'for ${AbodePricing.trialDays} days',
    _ => '/ month',
  };

  String get description => switch (this) {
    AbodePlan.free =>
      '${AbodePricing.trialDays} days free — no card required',
    AbodePlan.essential => 'Everything included, priced by portfolio size',
    AbodePlan.pro => 'Larger books — metered per property above 50',
  };

  double get referencingFee => 9.0;
  double get eSignFee => 2.50;

  bool can(PlanFeature feature) => index >= feature.requiredPlanIndex;

  List<String> get featureList => switch (this) {
    AbodePlan.free => [
      '${AbodePricing.trialDays} days of everything, free',
      'No card required to start',
      'Tenant & tenancy management',
      'Maintenance & incident tracking',
      'Rent collection by Direct Debit',
      'Full compliance suite',
      'Keeps working read-only if you don\'t subscribe',
    ],
    AbodePlan.essential => [
      'Everything in the trial, kept',
      'Unlimited properties — priced by band',
      'Contractor marketplace',
      'Document vault & compliance suite',
      'Rent ledger & arrears alerts',
      'Legal notices (S13, S8) & damp and mould tracking',
      '£9/tenant referencing · £2.50/doc e-signing',
    ],
    AbodePlan.pro => [
      'Everything in Abode',
      'Metered at £1.25/property above 50',
      'Team seats & portfolio reporting',
      'Priority support',
    ],
  };

  String get annualSaving => '';
}

/// Individual gated features. Under the trial model every feature is available
/// while `trial` or `active`; the real gate is [AbodeAccountState.canWrite].
enum PlanFeature {
  documentVault(requiredPlanIndex: 0, label: 'Document Vault'),
  contractorMarketplace(requiredPlanIndex: 0, label: 'Contractor Marketplace'),
  legalLetters(requiredPlanIndex: 0, label: 'Legal Notice Generator'),
  fullCompliance(requiredPlanIndex: 0, label: 'Full Compliance Suite'),
  rentLedger(requiredPlanIndex: 0, label: 'Rent Ledger & Arrears'),
  teamAccess(requiredPlanIndex: 0, label: 'Team Access'),
  analytics(requiredPlanIndex: 0, label: 'Analytics & Reporting'),
  apiAccess(requiredPlanIndex: 1, label: 'API Access');

  final int requiredPlanIndex;
  final String label;
  const PlanFeature({required this.requiredPlanIndex, required this.label});

  AbodePlan get requiredPlan => AbodePlan.values[requiredPlanIndex];
}
