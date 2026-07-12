import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/app_router.dart';

const _bg     = Color(0xFF0C0C0E);
const _surface= Color(0xFF141416);
const _card   = Color(0xFF1A1A1E);
const _border = Color(0xFF2A2A2E);
const _text   = Color(0xFFF0F0EE);
const _sub    = Color(0xFF888888);
const _green  = Color(0xFF22C55E);

class PricingScreen extends StatelessWidget {
  const PricingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: _bg,
        body: Column(
          children: [
            _Navbar(),
            Expanded(
              child: SingleChildScrollView(
                child: Column(
                  children: [
                    _HeroSection(),
                    _PlansSection(),
                    _FaqSection(),
                    _CtaBand(),
                    _Footer(),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Navbar ────────────────────────────────────────────────────────────────────

class _Navbar extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      height: 64,
      decoration: const BoxDecoration(
        color: _bg,
        border: Border(bottom: BorderSide(color: _border, width: 1)),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 32),
      child: Row(
        children: [
          GestureDetector(
            onTap: () => context.go('/'),
            child: Row(
              children: [
                Container(
                  width: 30, height: 30,
                  decoration: BoxDecoration(
                    color: _green,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const CustomPaint(painter: _LogoPainter()),
                ),
                const SizedBox(width: 8),
                const Text('Abode',
                    style: TextStyle(
                        fontSize: 17, fontWeight: FontWeight.w700, color: _text)),
              ],
            ),
          ),
          const Spacer(),
          TextButton(
            onPressed: () => context.go(AppRoutes.auth),
            child: const Text('Sign in', style: TextStyle(color: _sub)),
          ),
          const SizedBox(width: 8),
          _GreenBtn(
            label: 'Get started',
            onTap: () => context.go(AppRoutes.auth),
          ),
        ],
      ),
    );
  }
}

// ── Hero ──────────────────────────────────────────────────────────────────────

class _HeroSection extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 64),
      child: Column(
        children: [
          const Text(
            'Simple, transparent pricing.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 48,
              fontWeight: FontWeight.w800,
              color: _text,
              height: 1.1,
              letterSpacing: -1.2,
            ),
          ),
          const SizedBox(height: 20),
          const Text(
            'Start for free. Scale as you grow.\nNo hidden fees, ever.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 18, color: _sub, height: 1.6),
          ),
        ],
      ),
    );
  }
}

// ── Plans ─────────────────────────────────────────────────────────────────────

class _PlansSection extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      color: _surface,
      padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 64),
      child: Column(
        children: [
          Wrap(
            spacing: 24,
            runSpacing: 24,
            alignment: WrapAlignment.center,
            children: const [
              _PlanCard(
                name: 'Starter',
                price: '£0',
                period: 'forever',
                description: 'Your first property — free, forever.',
                features: [
                  '1 property, free',
                  'Tenant & tenancy management',
                  'Maintenance tracking',
                  'Rent tracking · messaging',
                  'Right to Rent check log',
                ],
                cta: 'Get started free',
                highlighted: false,
              ),
              _PlanCard(
                name: 'Abode',
                price: 'From £3.50',
                period: 'per property · mo',
                description: 'Per property — first one free, every feature included.',
                features: [
                  'Unlimited properties (billed per property)',
                  'First property always free',
                  'Contractor marketplace',
                  'Full compliance & document vault',
                  'Rent ledger, legal notices & analytics',
                  '1 team seat included (+£8/seat)',
                ],
                cta: 'Get started free',
                highlighted: true,
              ),
              _PlanCard(
                name: 'Professional',
                price: 'From £3.50',
                period: 'per property · mo',
                description: 'For agencies & 20+ portfolios.',
                features: [
                  'Everything in Abode',
                  'White-label & branding',
                  'API access',
                  'Priority support (same-day)',
                  'Auto-included at 20+ properties',
                ],
                cta: 'Talk to us',
                highlighted: false,
              ),
            ],
          ),
          const SizedBox(height: 32),
          const Text('Tenants always use Abode for free.',
              style: TextStyle(fontSize: 14, color: _sub)),
        ],
      ),
    );
  }
}

class _PlanCard extends StatelessWidget {
  final String name;
  final String price;
  final String period;
  final String description;
  final List<String> features;
  final String cta;
  final bool highlighted;

  const _PlanCard({
    required this.name,
    required this.price,
    required this.period,
    required this.description,
    required this.features,
    required this.cta,
    required this.highlighted,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 300,
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        color: highlighted ? _green.withValues(alpha: 0.06) : _card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: highlighted ? _green : _border,
          width: highlighted ? 1.5 : 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (highlighted)
            Container(
              margin: const EdgeInsets.only(bottom: 16),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: _green.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Text('Most popular',
                  style: TextStyle(
                      fontSize: 11, fontWeight: FontWeight.w600, color: _green)),
            ),
          Text(name,
              style: const TextStyle(
                  fontSize: 18, fontWeight: FontWeight.w700, color: _text)),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(price,
                  style: const TextStyle(
                      fontSize: 40,
                      fontWeight: FontWeight.w800,
                      color: _text,
                      letterSpacing: -1)),
              const SizedBox(width: 6),
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Text(period,
                    style: const TextStyle(fontSize: 14, color: _sub)),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(description,
              style: const TextStyle(fontSize: 13, color: _sub, height: 1.5)),
          const SizedBox(height: 24),
          const Divider(color: _border, height: 1),
          const SizedBox(height: 20),
          ...features.map((f) => Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Row(
              children: [
                const Icon(Icons.check_circle_outline, size: 16, color: _green),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(f,
                      style: const TextStyle(fontSize: 13, color: _text)),
                ),
              ],
            ),
          )),
          const SizedBox(height: 24),
          GestureDetector(
            onTap: () => context.go(AppRoutes.auth),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 14),
              decoration: BoxDecoration(
                color: highlighted ? _green : Colors.transparent,
                borderRadius: BorderRadius.circular(12),
                border: highlighted ? null : Border.all(color: _border, width: 1.5),
              ),
              alignment: Alignment.center,
              child: Text(cta,
                  style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: highlighted ? Colors.white : _text)),
            ),
          ),
        ],
      ),
    );
  }
}

// ── FAQ ───────────────────────────────────────────────────────────────────────

class _FaqSection extends StatelessWidget {
  static const _faqs = [
    ('Is it really free to start?',
        'Yes. Your first property is free forever — no time limit, no card required.'),
    ('Can tenants use Abode for free?',
        'Always. Tenants never pay to use Abode — pay rent, report maintenance, and access documents at no cost.'),
    ('How much does it cost beyond the first property?',
        'You pay per property per month, billed marginally: £3.50 each for properties 2–10, £2.50 for 11–50, £1.75 for 51–150, then £1.25 above that, with a £10/mo minimum once you hold 2+. Annual billing saves ~20%.'),
    ('Is it the same price for letting agents?',
        'Yes — the per-property rate is identical whether you are a landlord or an agency. Agencies just add team seats (£8/seat/mo) and unlock the Professional pack at 20+ properties.'),
    ('Can I cancel at any time?',
        'Yes. Paid plans are billed with no contracts — add or remove properties any time and your bill follows your portfolio.'),
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 72),
      child: Column(
        children: [
          const Text('Frequently asked questions',
              style: TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.w800,
                  color: _text,
                  letterSpacing: -0.8)),
          const SizedBox(height: 48),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 680),
            child: Column(
              children: _faqs
                  .map((faq) => _FaqItem(question: faq.$1, answer: faq.$2))
                  .toList(),
            ),
          ),
        ],
      ),
    );
  }
}

class _FaqItem extends StatefulWidget {
  final String question;
  final String answer;
  const _FaqItem({required this.question, required this.answer});

  @override
  State<_FaqItem> createState() => _FaqItemState();
}

class _FaqItemState extends State<_FaqItem> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 2),
      decoration: BoxDecoration(
        color: _card,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _border),
      ),
      child: Column(
        children: [
          GestureDetector(
            onTap: () => setState(() => _expanded = !_expanded),
            behavior: HitTestBehavior.opaque,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              child: Row(
                children: [
                  Expanded(
                    child: Text(widget.question,
                        style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: _text)),
                  ),
                  Icon(
                    _expanded ? Icons.remove : Icons.add,
                    size: 18,
                    color: _sub,
                  ),
                ],
              ),
            ),
          ),
          if (_expanded)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
              child: Text(widget.answer,
                  style: const TextStyle(
                      fontSize: 13, color: _sub, height: 1.6)),
            ),
        ],
      ),
    );
  }
}

// ── CTA Band ──────────────────────────────────────────────────────────────────

class _CtaBand extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      color: _surface,
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 72),
      child: Column(
        children: [
          const Text('Start for free today.',
              textAlign: TextAlign.center,
              style: TextStyle(
                  fontSize: 36,
                  fontWeight: FontWeight.w800,
                  color: _text,
                  letterSpacing: -0.8)),
          const SizedBox(height: 16),
          const Text('No credit card required. Set up in minutes.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 16, color: _sub)),
          const SizedBox(height: 32),
          _GreenBtn(
            label: 'Get started for free',
            onTap: () => context.go(AppRoutes.auth),
            large: true,
          ),
        ],
      ),
    );
  }
}

// ── Footer ────────────────────────────────────────────────────────────────────

class _Footer extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      color: _bg,
      padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 24),
      child: Row(
        children: [
          const Text('© 2026 Abode',
              style: TextStyle(fontSize: 13, color: _sub)),
          const Spacer(),
          GestureDetector(
            onTap: () => context.go('/'),
            child: const Text('Home',
                style: TextStyle(fontSize: 13, color: _sub)),
          ),
          const SizedBox(width: 24),
          GestureDetector(
            onTap: () => context.go('/landlords'),
            child: const Text('For landlords',
                style: TextStyle(fontSize: 13, color: _sub)),
          ),
          const SizedBox(width: 24),
          GestureDetector(
            onTap: () => context.go('/tenants'),
            child: const Text('For tenants',
                style: TextStyle(fontSize: 13, color: _sub)),
          ),
        ],
      ),
    );
  }
}

// ── Shared ────────────────────────────────────────────────────────────────────

class _GreenBtn extends StatelessWidget {
  final String label;
  final VoidCallback onTap;
  final bool large;
  const _GreenBtn({required this.label, required this.onTap, this.large = false});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.symmetric(
            horizontal: large ? 28 : 20, vertical: large ? 14 : 11),
        decoration: BoxDecoration(
          color: _green,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(label,
            style: TextStyle(
                fontSize: large ? 15 : 14,
                fontWeight: FontWeight.w700,
                color: Colors.white)),
      ),
    );
  }
}

class _LogoPainter extends CustomPainter {
  const _LogoPainter();
  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width;
    final f = s / 48.0;
    final p = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = s * 0.055
      ..strokeCap = StrokeCap.round;
    for (final row in [
      [14.0, 24.0, 24.0, 18.0, 34.0, 24.0, 1.0],
      [14.0, 31.0, 24.0, 25.0, 34.0, 31.0, 0.45],
    ]) {
      p.color = Colors.white.withValues(alpha: row[6]);
      canvas.drawPath(
        Path()
          ..moveTo(row[0] * f, row[1] * f)
          ..cubicTo(row[0] * f, row[1] * f, row[2] * f, row[3] * f,
              row[4] * f, row[5] * f),
        p,
      );
    }
  }
  @override
  bool shouldRepaint(_) => false;
}
