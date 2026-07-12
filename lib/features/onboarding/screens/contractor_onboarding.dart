import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/supabase/supabase_client.dart';
import '../../../core/theme/app_colors.dart';
import '../../dashboard/providers/dashboard_providers.dart';
import 'onboarding_flow.dart';

const _accent = kContractorAccent;
const _steps  = 5;

class ContractorOnboarding extends ConsumerStatefulWidget {
  final UserProfile profile;
  final VoidCallback onComplete;
  const ContractorOnboarding({
    super.key,
    required this.profile,
    required this.onComplete,
  });

  @override
  ConsumerState<ContractorOnboarding> createState() =>
      _ContractorOnboardingState();
}

class _ContractorOnboardingState
    extends ConsumerState<ContractorOnboarding> {
  final _pageCtrl = PageController();
  int _step = 0;

  // ── Data ───────────────────────────────────────────────────────
  final _companyCtrl  = TextEditingController();
  final _trades       = <String>{};
  final _postcodeCtrl = TextEditingController();
  int   _radius       = 10; // miles
  final _gasSafeCtrl  = TextEditingController();
  final _niceicCtrl   = TextEditingController();
  final _insuranceCtrl= TextEditingController();
  bool  _saving       = false;

  @override
  void dispose() {
    _pageCtrl.dispose();
    _companyCtrl.dispose();
    _postcodeCtrl.dispose();
    _gasSafeCtrl.dispose();
    _niceicCtrl.dispose();
    _insuranceCtrl.dispose();
    super.dispose();
  }

  void _go(int delta) {
    final next = _step + delta;
    if (next < 0 || next >= _steps) return;
    setState(() => _step = next);
    _pageCtrl.animateToPage(
      next,
      duration: const Duration(milliseconds: 350),
      curve: Curves.easeOutCubic,
    );
  }

  bool get _canContinue => switch (_step) {
    0 => true, // company name optional
    1 => _trades.isNotEmpty,
    2 => _postcodeCtrl.text.trim().isNotEmpty,
    3 => true, // certs optional
    _ => false,
  };

  Future<void> _finish() async {
    if (_saving) return;
    setState(() => _saving = true);
    try {
      final userId = widget.profile.id;
      // Upsert contractor details
      await supabase.from('contractor_details').upsert({
        'contractor_id': userId,
        'work_types': _trades.toList(),
        'service_areas': [
          {
            'postcode_prefix':
                _postcodeCtrl.text.trim().toUpperCase().split(' ').first,
          }
        ],
        'is_setup_completed': true,
        if (_gasSafeCtrl.text.trim().isNotEmpty)
          'gas_safe_number': _gasSafeCtrl.text.trim(),
        if (_niceicCtrl.text.trim().isNotEmpty)
          'niceic_number': _niceicCtrl.text.trim(),
      }, onConflict: 'contractor_id');
      await saveOnboardingComplete(
        userId: userId,
        plan: 'contractor_free',
      );
      if (mounted) widget.onComplete();
    } catch (_) {
      setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ObScaffold(
      step: _step,
      totalSteps: _steps,
      accent: _accent,
      onBack: _step > 0 && _step < _steps - 1 ? () => _go(-1) : null,
      child: PageView(
        controller: _pageCtrl,
        physics: const NeverScrollableScrollPhysics(),
        children: [
          _step0(),
          _step1(),
          _step2(),
          _step3(),
          _step4(),
        ],
      ),
    );
  }

  // ── Step 0: Company name ───────────────────────────────────────
  Widget _step0() => ObStep(
    title: "What's your\nbusiness called?",
    subtitle: "Use your company name or your own name — either works.",
    accent: _accent,
    canContinue: true,
    onContinue: () => _go(1),
    content: ObTextField(
      controller: _companyCtrl,
      hint: 'e.g. Smith Plumbing Ltd',
      label: 'TRADING NAME (OPTIONAL)',
      accent: _accent,
      autofocus: true,
      textCapitalization: TextCapitalization.words,
    ),
  );

  // ── Step 1: Trades ─────────────────────────────────────────────
  Widget _step1() => ObStep(
    title: 'What trades\ndo you offer?',
    subtitle: 'Select everything that applies. This determines which jobs you see.',
    accent: _accent,
    canContinue: _canContinue,
    onContinue: () => _go(1),
    content: Wrap(
      spacing: 8,
      runSpacing: 8,
      children: _tradeOptions.map((t) => ObChip(
        label: t.$1,
        icon: t.$2,
        selected: _trades.contains(t.$3),
        accent: _accent,
        onTap: () => setState(() {
          _trades.contains(t.$3)
              ? _trades.remove(t.$3)
              : _trades.add(t.$3);
        }),
      )).toList(),
    ),
  );

  static const _tradeOptions = [
    ('Plumbing',             Icons.plumbing_rounded,           'plumbing'),
    ('Electrical',           Icons.electric_bolt_rounded,      'electrical'),
    ('Gas Engineer',         Icons.local_fire_department_rounded,'gas'),
    ('Carpentry',            Icons.carpenter_rounded,          'carpentry'),
    ('Painting & Decorating',Icons.format_paint_rounded,       'painting'),
    ('Roofing',              Icons.roofing_rounded,            'roofing'),
    ('Landscaping',          Icons.grass_rounded,              'landscaping'),
    ('Plastering',           Icons.handyman_rounded,           'plastering'),
    ('Tiling',               Icons.grid_on_rounded,            'tiling'),
    ('General Maintenance',  Icons.build_rounded,              'general'),
    ('Locksmith',            Icons.lock_outline_rounded,       'locksmith'),
    ('Cleaning',             Icons.cleaning_services_rounded,  'cleaning'),
  ];

  // ── Step 2: Service area ───────────────────────────────────────
  Widget _step2() {
    final p = AbodePalette.of(context);
    return ObStep(
      title: 'Where do you work?',
      subtitle: 'Jobs within your area will be sent to you to quote on.',
      accent: _accent,
      canContinue: _canContinue,
      onContinue: () => _go(1),
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ObTextField(
            controller: _postcodeCtrl,
            hint: 'E1 6FQ',
            label: 'YOUR BASE POSTCODE',
            accent: _accent,
            keyboardType: TextInputType.text,
            textCapitalization: TextCapitalization.characters,
          ),
          const SizedBox(height: 24),
          Text('RADIUS',
              style: TextStyle(
                  color: p.sub,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.3)),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [5, 10, 20, 50].map((r) {
              final sel = _radius == r;
              return GestureDetector(
                onTap: () => setState(() => _radius = r),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 130),
                  width: 68,
                  height: 52,
                  decoration: BoxDecoration(
                    color: sel
                        ? _accent.withValues(alpha: 0.12)
                        : p.card,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: sel ? _accent : p.border,
                      width: sel ? 2 : 1,
                    ),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text('$r',
                          style: TextStyle(
                              color: sel ? _accent : p.text,
                              fontSize: 18,
                              fontWeight: FontWeight.w700)),
                      Text('miles',
                          style: TextStyle(
                              color: sel ? _accent : p.muted,
                              fontSize: 10)),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  // ── Step 3: Certifications ─────────────────────────────────────
  Widget _step3() => ObStep(
    title: 'Any certifications?',
    subtitle: 'These build trust with landlords and agents. All optional.',
    accent: _accent,
    canContinue: true,
    onContinue: () => _go(1),
    skipLabel: "I'll add these later",
    onSkip: () => _go(1),
    content: Column(children: [
      ObTextField(
        controller: _gasSafeCtrl,
        hint: '123456',
        label: 'GAS SAFE REGISTRATION NUMBER',
        accent: _accent,
        keyboardType: TextInputType.number,
        textCapitalization: TextCapitalization.none,
      ),
      const SizedBox(height: 14),
      ObTextField(
        controller: _niceicCtrl,
        hint: 'N12345',
        label: 'NICEIC / NAPIT NUMBER',
        accent: _accent,
        textCapitalization: TextCapitalization.characters,
      ),
      const SizedBox(height: 14),
      ObTextField(
        controller: _insuranceCtrl,
        hint: 'INS-2026-XXXXX',
        label: 'PUBLIC LIABILITY POLICY REF',
        accent: _accent,
        textCapitalization: TextCapitalization.characters,
      ),
    ]),
  );

  // ── Step 4: Done ───────────────────────────────────────────────
  Widget _step4() {
    final p = AbodePalette.of(context);
    return Column(
      children: [
        Expanded(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 32),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 80,
                    height: 80,
                    decoration: BoxDecoration(
                      color: _accent.withValues(alpha: 0.12),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(Icons.check_circle_rounded,
                        color: _accent, size: 44),
                  ),
                  const SizedBox(height: 24),
                  Text('You\'re ready to go',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                          color: p.text,
                          fontSize: 28,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.5)),
                  const SizedBox(height: 12),
                  Text(
                    'Jobs in your area will appear in your dashboard. Landlords and agents can now find you.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        color: p.sub, fontSize: 15, height: 1.5),
                  ),
                  const SizedBox(height: 32),
                  _FeatureRow(
                      icon: Icons.notifications_outlined,
                      label: 'Get notified the moment a job is posted',
                      accent: _accent),
                  const SizedBox(height: 12),
                  _FeatureRow(
                      icon: Icons.request_quote_outlined,
                      label: 'Submit quotes and track your jobs',
                      accent: _accent),
                  const SizedBox(height: 12),
                  _FeatureRow(
                      icon: Icons.star_outline_rounded,
                      label: 'Build your rating with every completed job',
                      accent: _accent),
                ],
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
          child: SizedBox(
            width: double.infinity,
            height: 52,
            child: GestureDetector(
              onTap: _finish,
              child: Container(
                decoration: BoxDecoration(
                  color: _accent,
                  borderRadius: BorderRadius.circular(14),
                  boxShadow: [
                    BoxShadow(
                      color: _accent.withValues(alpha: 0.3),
                      blurRadius: 16,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                alignment: Alignment.center,
                child: Text(
                  _saving ? 'Setting up…' : 'Go to Dashboard',
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.w700),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _FeatureRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color accent;
  const _FeatureRow({
    required this.icon,
    required this.label,
    required this.accent,
  });

  @override
  Widget build(BuildContext context) {
    final p = AbodePalette.of(context);
    return Row(
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: accent.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: accent, size: 18),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(label,
              style: TextStyle(
                  color: p.sub, fontSize: 14, height: 1.3)),
        ),
      ],
    );
  }
}
