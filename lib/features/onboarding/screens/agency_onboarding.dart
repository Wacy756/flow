import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/supabase/supabase_client.dart';
import '../../../core/theme/app_colors.dart';
import '../../dashboard/providers/dashboard_providers.dart';
import 'onboarding_flow.dart';

const _accent = kAgencyAccent;
const _steps  = 11;

class AgencyOnboarding extends ConsumerStatefulWidget {
  final UserProfile profile;
  final VoidCallback onComplete;
  const AgencyOnboarding({
    super.key,
    required this.profile,
    required this.onComplete,
  });

  @override
  ConsumerState<AgencyOnboarding> createState() => _AgencyOnboardingState();
}

class _AgencyOnboardingState extends ConsumerState<AgencyOnboarding> {
  final _pageCtrl = PageController();
  int _step = 0;

  // ── Collected data ─────────────────────────────────────────────
  final _agencyNameCtrl    = TextEditingController();
  final _companyNumCtrl    = TextEditingController();
  String?       _portfolioSize;   // '<30' | '30-100' | '100-250' | '250+'
  final _services  = <String>{};  // 'lettings' | 'management' | 'block'
  String?       _teamSize;        // 'solo' | '2-5' | '6-15' | '15+'
  final _teamRoles = <String>{};  // roles needed
  final List<_AgencyTeamInvite> _team = [];
  // First landlord
  final _landlordNameCtrl  = TextEditingController();
  final _landlordEmailCtrl = TextEditingController();
  // First property
  final _propAddr1Ctrl  = TextEditingController();
  final _propPostcode   = TextEditingController();
  String?       _propType;
  int           _bedrooms = 1;
  // Assignment
  String?       _assignedMemberId;
  // Contractors
  String?       _contractorSetup;  // 'marketplace' | 'own' | 'skip'
  // Plan
  String?       _selectedPlan;

  bool _saving = false;

  @override
  void dispose() {
    _pageCtrl.dispose();
    _agencyNameCtrl.dispose();
    _companyNumCtrl.dispose();
    _landlordNameCtrl.dispose();
    _landlordEmailCtrl.dispose();
    _propAddr1Ctrl.dispose();
    _propPostcode.dispose();
    super.dispose();
  }

  void _go(int delta) {
    int next = _step + delta;
    if (next < 0 || next >= _steps) return;
    // Skip team roles (step 4) if solo
    if (next == 4 && _teamSize == 'solo' && delta > 0) next = 5;
    // Skip team invites (step 5) if solo
    if (next == 5 && _teamSize == 'solo' && delta > 0) next = 6;
    // When going back skip same steps in reverse
    if (next == 5 && _teamSize == 'solo' && delta < 0) next = 3;
    setState(() => _step = next);
    _pageCtrl.animateToPage(
      next,
      duration: const Duration(milliseconds: 350),
      curve: Curves.easeOutCubic,
    );
  }

  bool get _canContinue => switch (_step) {
    0  => _agencyNameCtrl.text.trim().isNotEmpty,
    1  => _portfolioSize != null,
    2  => _services.isNotEmpty,
    3  => _teamSize != null,
    4  => true, // roles optional
    5  => true, // invites optional
    6  => true, // landlord optional
    7  => true, // property optional
    8  => true, // assignment optional
    9  => _contractorSetup != null,
    10 => _selectedPlan != null,
    _  => false,
  };

  String get _recommendedPlan {
    switch (_portfolioSize) {
      case '<30':    return 'starter';
      case '30-100': return 'growth';
      default:       return 'agency_pro';
    }
  }

  Future<void> _finish() async {
    if (_saving) return;
    setState(() => _saving = true);
    try {
      final userId = widget.profile.id;
      await saveOnboardingComplete(
        userId: userId,
        plan: _selectedPlan,
        agencyName: _agencyNameCtrl.text.trim(),
        portfolioSize: _portfolioSizeInt,
        teamSize: _teamSize,
      );
      if (mounted) widget.onComplete();
    } catch (_) {
      setState(() => _saving = false);
    }
  }

  int? get _portfolioSizeInt => switch (_portfolioSize) {
    '<30'    => 30,
    '30-100' => 100,
    '100-250'=> 250,
    '250+'   => 500,
    _        => null,
  };

  @override
  Widget build(BuildContext context) {
    return ObScaffold(
      step: _step,
      totalSteps: _steps,
      accent: _accent,
      onBack: _step > 0 ? () => _go(-1) : null,
      child: PageView(
        controller: _pageCtrl,
        physics: const NeverScrollableScrollPhysics(),
        children: [
          _step0(),
          _step1(),
          _step2(),
          _step3(),
          _step4(),
          _step5(),
          _step6(),
          _step7(),
          _step8(),
          _step9(),
          _step10(),
        ],
      ),
    );
  }

  // ── Step 0: Agency details ─────────────────────────────────────
  Widget _step0() => ObStep(
    title: 'Tell us about\nyour agency',
    subtitle: 'This will appear on your public profile.',
    accent: _accent,
    canContinue: _canContinue,
    onContinue: () => _go(1),
    content: Column(children: [
      ObTextField(
        controller: _agencyNameCtrl,
        hint: 'Central Gate Estates',
        label: 'AGENCY NAME',
        accent: _accent,
        autofocus: true,
        textCapitalization: TextCapitalization.words,
      ),
      const SizedBox(height: 14),
      ObTextField(
        controller: _companyNumCtrl,
        hint: '12345678 (optional)',
        label: 'COMPANY NUMBER',
        accent: _accent,
        keyboardType: TextInputType.number,
        textCapitalization: TextCapitalization.none,
      ),
    ]),
  );

  // ── Step 1: Portfolio size ─────────────────────────────────────
  Widget _step1() => ObStep(
    title: 'How many properties\ndo you manage?',
    subtitle: 'This determines the right plan for you.',
    accent: _accent,
    canContinue: _canContinue,
    onContinue: () => _go(1),
    content: Column(children: [
      ObOptionCard(
        label: 'Under 30 properties',
        description: 'Boutique or new agency',
        icon: Icons.home_work_outlined,
        selected: _portfolioSize == '<30',
        accent: _accent,
        onTap: () => setState(() => _portfolioSize = '<30'),
      ),
      ObOptionCard(
        label: '30 – 100 properties',
        description: 'Established local agency',
        icon: Icons.apartment_rounded,
        selected: _portfolioSize == '30-100',
        accent: _accent,
        onTap: () => setState(() => _portfolioSize = '30-100'),
      ),
      ObOptionCard(
        label: '100 – 250 properties',
        description: 'Regional agency',
        icon: Icons.location_city_rounded,
        selected: _portfolioSize == '100-250',
        accent: _accent,
        onTap: () => setState(() => _portfolioSize = '100-250'),
      ),
      ObOptionCard(
        label: '250+ properties',
        description: 'Large multi-branch agency',
        icon: Icons.corporate_fare_rounded,
        selected: _portfolioSize == '250+',
        accent: _accent,
        onTap: () => setState(() => _portfolioSize = '250+'),
      ),
    ]),
  );

  // ── Step 2: Services ───────────────────────────────────────────
  Widget _step2() => ObStep(
    title: 'What services\ndo you offer?',
    subtitle: 'Select everything that applies to your agency.',
    accent: _accent,
    canContinue: _canContinue,
    onContinue: () => _go(1),
    content: Column(children: [
      ObOptionCard(
        label: 'Tenant find only',
        description: 'You find tenants, landlord manages from there',
        icon: Icons.person_search_rounded,
        selected: _services.contains('lettings'),
        accent: _accent,
        onTap: () => setState(() {
          _services.contains('lettings')
              ? _services.remove('lettings')
              : _services.add('lettings');
        }),
      ),
      ObOptionCard(
        label: 'Full management',
        description: 'End-to-end — rent, repairs, compliance',
        icon: Icons.manage_accounts_rounded,
        selected: _services.contains('management'),
        accent: _accent,
        onTap: () => setState(() {
          _services.contains('management')
              ? _services.remove('management')
              : _services.add('management');
        }),
      ),
      ObOptionCard(
        label: 'Block management',
        description: 'Managing shared buildings and common areas',
        icon: Icons.domain_rounded,
        selected: _services.contains('block'),
        accent: _accent,
        onTap: () => setState(() {
          _services.contains('block')
              ? _services.remove('block')
              : _services.add('block');
        }),
      ),
    ]),
  );

  // ── Step 3: Team size ──────────────────────────────────────────
  Widget _step3() => ObStep(
    title: 'How big is\nyour team?',
    subtitle: 'Including yourself.',
    accent: _accent,
    canContinue: _canContinue,
    onContinue: () => _go(1),
    content: Column(children: [
      ObOptionCard(
        label: 'Just me',
        description: 'Sole trader or solo agent',
        icon: Icons.person_rounded,
        selected: _teamSize == 'solo',
        accent: _accent,
        onTap: () => setState(() { _teamSize = 'solo'; _team.clear(); }),
      ),
      ObOptionCard(
        label: '2 – 5 people',
        description: 'Small team',
        icon: Icons.group_rounded,
        selected: _teamSize == '2-5',
        accent: _accent,
        onTap: () => setState(() {
          _teamSize = '2-5';
          if (_team.isEmpty) _team.add(_AgencyTeamInvite());
        }),
      ),
      ObOptionCard(
        label: '6 – 15 people',
        description: 'Medium agency',
        icon: Icons.groups_rounded,
        selected: _teamSize == '6-15',
        accent: _accent,
        onTap: () => setState(() {
          _teamSize = '6-15';
          if (_team.isEmpty) _team.add(_AgencyTeamInvite());
        }),
      ),
      ObOptionCard(
        label: '15+ people',
        description: 'Large team — multiple departments',
        icon: Icons.corporate_fare_rounded,
        selected: _teamSize == '15+',
        accent: _accent,
        onTap: () => setState(() {
          _teamSize = '15+';
          if (_team.isEmpty) _team.add(_AgencyTeamInvite());
        }),
      ),
    ]),
  );

  // ── Step 4: Team roles ─────────────────────────────────────────
  Widget _step4() => ObStep(
    title: 'What roles does\nyour team cover?',
    subtitle: "We'll set up the right permissions for each role.",
    accent: _accent,
    canContinue: true,
    onContinue: () => _go(1),
    skipLabel: 'Set this up later',
    onSkip: () => _go(1),
    content: Wrap(
      spacing: 8,
      runSpacing: 8,
      children: _roleOptions.map((r) => ObChip(
        label: r.$1,
        icon: r.$2,
        selected: _teamRoles.contains(r.$1),
        accent: _accent,
        onTap: () => setState(() {
          _teamRoles.contains(r.$1)
              ? _teamRoles.remove(r.$1)
              : _teamRoles.add(r.$1);
        }),
      )).toList(),
    ),
  );

  static const _roleOptions = [
    ('Property Manager',      Icons.manage_accounts_rounded),
    ('Maintenance Coordinator', Icons.build_rounded),
    ('Accounts',              Icons.account_balance_rounded),
    ('Admin',                 Icons.admin_panel_settings_outlined),
    ('Viewer',                Icons.visibility_outlined),
  ];

  // ── Step 5: Invite team ────────────────────────────────────────
  Widget _step5() => ObStep(
    title: 'Invite your team',
    subtitle: "They'll get an email to set up their account.",
    accent: _accent,
    canContinue: true,
    onContinue: () => _go(1),
    skipLabel: 'Skip for now',
    onSkip: () => _go(1),
    content: Column(
      children: [
        ..._team.map((inv) => _AgencyTeamRow(
          invite: inv,
          accent: _accent,
          onChanged: () => setState(() {}),
        )),
        const SizedBox(height: 8),
        GestureDetector(
          onTap: () => setState(() => _team.add(_AgencyTeamInvite())),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.add_circle_outline_rounded, color: _accent, size: 18),
              const SizedBox(width: 6),
              Text('Add another',
                  style: const TextStyle(
                      color: _accent,
                      fontSize: 14,
                      fontWeight: FontWeight.w600)),
            ],
          ),
        ),
      ],
    ),
  );

  // ── Step 6: First landlord ─────────────────────────────────────
  Widget _step6() => ObStep(
    title: 'Add your first landlord',
    subtitle: "They'll get an invite email to join your agency.",
    accent: _accent,
    canContinue: true,
    onContinue: () => _go(1),
    skipLabel: "I'll add landlords later",
    onSkip: () => _go(1),
    content: Column(children: [
      ObTextField(
        controller: _landlordNameCtrl,
        hint: 'John Smith',
        label: "LANDLORD'S NAME",
        accent: _accent,
        textCapitalization: TextCapitalization.words,
      ),
      const SizedBox(height: 14),
      ObTextField(
        controller: _landlordEmailCtrl,
        hint: 'john@email.com',
        label: "LANDLORD'S EMAIL",
        accent: _accent,
        keyboardType: TextInputType.emailAddress,
        textCapitalization: TextCapitalization.none,
      ),
    ]),
  );

  // ── Step 7: First property ─────────────────────────────────────
  Widget _step7() {
    final p = AbodePalette.of(context);
    return ObStep(
      title: "Set up their property",
      subtitle: 'You can add more from the Tenancies tab.',
      accent: _accent,
      canContinue: true,
      onContinue: () => _go(1),
      skipLabel: 'Skip for now',
      onSkip: () => _go(1),
      content: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        ObTextField(
          controller: _propAddr1Ctrl,
          hint: '14 King Street',
          label: 'ADDRESS',
          accent: _accent,
          textCapitalization: TextCapitalization.words,
        ),
        const SizedBox(height: 14),
        ObTextField(
          controller: _propPostcode,
          hint: 'E1 6FQ',
          label: 'POSTCODE',
          accent: _accent,
          textCapitalization: TextCapitalization.characters,
        ),
        const SizedBox(height: 20),
        Text('PROPERTY TYPE',
            style: TextStyle(
                color: p.sub, fontSize: 12,
                fontWeight: FontWeight.w600, letterSpacing: 0.3)),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8, runSpacing: 8,
          children: [
            ('House',  'house',  Icons.house_rounded),
            ('Flat',   'flat',   Icons.apartment_rounded),
            ('HMO',    'hmo',    Icons.group_rounded),
          ].map((t) => ObChip(
            label: t.$1, icon: t.$3,
            selected: _propType == t.$2,
            accent: _accent,
            onTap: () => setState(() => _propType = t.$2),
          )).toList(),
        ),
      ]),
    );
  }

  // ── Step 8: Assign property manager ───────────────────────────
  Widget _step8() {
    final p = AbodePalette.of(context);
    if (_team.isEmpty) {
      // Auto-advance to next step
      WidgetsBinding.instance.addPostFrameCallback((_) => _go(1));
      return const SizedBox.shrink();
    }
    return ObStep(
      title: 'Who manages this property?',
      subtitle: 'Assign a team member as primary contact.',
      accent: _accent,
      canContinue: true,
      onContinue: () => _go(1),
      skipLabel: 'Assign later',
      onSkip: () => _go(1),
      content: Column(
        children: _team.map((inv) => ObOptionCard(
          label: inv.name.isEmpty ? 'Team member' : inv.name,
          description: inv.email.isEmpty ? null : inv.email,
          icon: Icons.person_outline_rounded,
          selected: _assignedMemberId == inv.email,
          accent: _accent,
          onTap: () => setState(() => _assignedMemberId = inv.email),
        )).toList(),
      ),
    );
  }

  // ── Step 9: Contractor network ─────────────────────────────────
  Widget _step9() => ObStep(
    title: 'Build your contractor\nnetwork',
    subtitle: 'How do you want to handle maintenance jobs?',
    accent: _accent,
    canContinue: _canContinue,
    onContinue: () => _go(1),
    content: Column(children: [
      ObOptionCard(
        label: 'Use the Abode marketplace',
        description: 'Contractors in your area quote for each job',
        icon: Icons.store_rounded,
        selected: _contractorSetup == 'marketplace',
        accent: _accent,
        onTap: () => setState(() => _contractorSetup = 'marketplace'),
      ),
      ObOptionCard(
        label: "I'll add my own contractors",
        description: 'Use your trusted, vetted contractors',
        icon: Icons.handyman_rounded,
        selected: _contractorSetup == 'own',
        accent: _accent,
        onTap: () => setState(() => _contractorSetup = 'own'),
      ),
      ObOptionCard(
        label: 'Set this up later',
        description: 'You can configure this from your dashboard',
        icon: Icons.schedule_rounded,
        selected: _contractorSetup == 'skip',
        accent: _accent,
        onTap: () => setState(() => _contractorSetup = 'skip'),
      ),
    ]),
  );

  // ── Step 10: Plan ──────────────────────────────────────────────
  Widget _step10() => ObStep(
    title: 'Your recommended plan',
    subtitle: 'Based on your portfolio — scale up or down anytime.',
    accent: _accent,
    canContinue: _selectedPlan != null,
    continueLabel: _saving ? 'Setting up…' : 'Launch My Agency',
    onContinue: _finish,
    content: Column(children: [
      ObPlanCard(
        name: 'Agency Starter',
        price: '£49',
        period: '/ month',
        description: 'Up to 30 properties, 3 team members',
        features: const [
          'Up to 30 properties',
          '3 team members',
          'Full compliance suite',
          'Contractor marketplace',
          'Tenant welcome packs',
          'Document vault',
        ],
        recommended: _recommendedPlan == 'starter',
        selected: _selectedPlan == 'starter',
        accent: _accent,
        onTap: () => setState(() => _selectedPlan = 'starter'),
      ),
      ObPlanCard(
        name: 'Agency Growth',
        price: '£99',
        period: '/ month',
        description: 'Up to 100 properties, 10 team members',
        features: const [
          'Up to 100 properties',
          '10 team members',
          'Everything in Starter',
          'Property channels & DMs',
          'Broadcast to all tenants',
          'Advanced analytics',
        ],
        recommended: _recommendedPlan == 'growth',
        selected: _selectedPlan == 'growth',
        accent: _accent,
        onTap: () => setState(() => _selectedPlan = 'growth'),
      ),
      ObPlanCard(
        name: 'Agency Pro',
        price: '£199',
        period: '/ month',
        description: 'Unlimited properties & team',
        features: const [
          'Unlimited properties',
          'Unlimited team members',
          'Everything in Growth',
          'Priority support',
          'Custom branding (coming soon)',
          'API access',
        ],
        recommended: _recommendedPlan == 'agency_pro',
        selected: _selectedPlan == 'agency_pro',
        accent: _accent,
        onTap: () => setState(() => _selectedPlan = 'agency_pro'),
      ),
    ]),
  );
}

// ─── Agency team invite ───────────────────────────────────────────────────────
class _AgencyTeamInvite {
  String name  = '';
  String email = '';
  String role  = 'manager';
}

class _AgencyTeamRow extends StatefulWidget {
  final _AgencyTeamInvite invite;
  final Color accent;
  final VoidCallback onChanged;
  const _AgencyTeamRow({
    required this.invite,
    required this.accent,
    required this.onChanged,
  });
  @override
  State<_AgencyTeamRow> createState() => _AgencyTeamRowState();
}

class _AgencyTeamRowState extends State<_AgencyTeamRow> {
  late final _nameCtrl  = TextEditingController(text: widget.invite.name);
  late final _emailCtrl = TextEditingController(text: widget.invite.email);

  static const _roles = [
    ('Manager',     'manager'),
    ('Maintenance', 'maintenance'),
    ('Accounts',    'accounts'),
    ('Admin',       'admin'),
    ('Viewer',      'viewer'),
  ];

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = AbodePalette.of(context);
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: p.card,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: p.border),
      ),
      child: Column(children: [
        TextField(
          controller: _nameCtrl,
          textCapitalization: TextCapitalization.words,
          style: TextStyle(color: p.text, fontSize: 14),
          onChanged: (v) { widget.invite.name = v; widget.onChanged(); },
          decoration: InputDecoration(
            hintText: 'Team member name',
            hintStyle: TextStyle(color: p.muted, fontSize: 14),
            border: InputBorder.none, isDense: true,
          ),
        ),
        Divider(color: p.border, height: 16),
        TextField(
          controller: _emailCtrl,
          keyboardType: TextInputType.emailAddress,
          style: TextStyle(color: p.text, fontSize: 14),
          onChanged: (v) { widget.invite.email = v; widget.onChanged(); },
          decoration: InputDecoration(
            hintText: 'their@agency.com',
            hintStyle: TextStyle(color: p.muted, fontSize: 14),
            border: InputBorder.none, isDense: true,
          ),
        ),
        Divider(color: p.border, height: 16),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: _roles.map((r) {
              final sel = widget.invite.role == r.$2;
              return GestureDetector(
                onTap: () => setState(() {
                  widget.invite.role = r.$2;
                  widget.onChanged();
                }),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 120),
                  margin: const EdgeInsets.only(right: 6),
                  padding: const EdgeInsets.symmetric(
                      horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: sel
                        ? widget.accent.withValues(alpha: 0.12)
                        : p.surface,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                        color: sel ? widget.accent : p.border),
                  ),
                  child: Text(r.$1,
                      style: TextStyle(
                          color: sel ? widget.accent : p.sub,
                          fontSize: 12,
                          fontWeight: sel
                              ? FontWeight.w600
                              : FontWeight.w400)),
                ),
              );
            }).toList(),
          ),
        ),
      ]),
    );
  }
}
