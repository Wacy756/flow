import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/app_router.dart';
import '../widgets/marketing_kit.dart';

const _accent = kPurple; // agent accent

class AgentsScreen extends StatelessWidget {
  const AgentsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const MarketingPage(
      sections: [
        _Hero(),
        _PortfolioRow(),
        _ComplianceRow(),
        _IncidentsRow(),
        _ToolsBand(),
        _Scenarios(),
        _CtaBand(),
      ],
    );
  }
}

// ── Hero ────────────────────────────────────────────────────────────────────
class _Hero extends StatelessWidget {
  const _Hero();

  @override
  Widget build(BuildContext context) {
    final mobile = kIsMobile(context);

    final copy = Column(
      crossAxisAlignment: mobile ? CrossAxisAlignment.center : CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: _accent.withOpacity(0.1),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: _accent.withOpacity(0.25)),
          ),
          child: Row(mainAxisSize: MainAxisSize.min, children: const [
            Icon(Icons.shield_outlined, size: 13, color: _accent),
            SizedBox(width: 7),
            Text('Agents',
                style: TextStyle(fontSize: 13, color: _accent, fontWeight: FontWeight.w600, letterSpacing: -0.1)),
          ]),
        ),
        const SizedBox(height: 28),
        Text(
          'Every client’s portfolio,\nfrom one place.',
          textAlign: mobile ? TextAlign.center : TextAlign.start,
          style: TextStyle(
            fontSize: mobile ? 38 : 54,
            fontWeight: FontWeight.w700,
            color: kText,
            letterSpacing: -1.8,
            height: 1.07,
          ),
        ),
        const SizedBox(height: 20),
        Text(
          'Manage maintenance, compliance and tenancies across all your landlord '
          'clients in one portal — and spot the risk in a portfolio before it '
          'becomes a problem.',
          textAlign: mobile ? TextAlign.center : TextAlign.start,
          style: const TextStyle(fontSize: 17, color: kSub, height: 1.55),
        ),
        const SizedBox(height: 32),
        Wrap(
          spacing: 14,
          runSpacing: 12,
          alignment: mobile ? WrapAlignment.center : WrapAlignment.start,
          children: [
            CtaButton(label: 'Get started free', onTap: () => context.go('${AppRoutes.auth}?role=agent')),
            CtaButton(label: 'See pricing', filled: false, trailingIcon: Icons.arrow_forward, onTap: () => context.go(AppRoutes.pricing)),
          ],
        ),
        const SizedBox(height: 18),
        const Text('One subscription · Every client in one place · Cancel any time',
            style: TextStyle(fontSize: 13, color: kMuted)),
      ],
    );

    final visual = ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 480),
      child: const BrowserFrame(child: _AgentPreview()),
    );

    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        gradient: RadialGradient(center: Alignment(0.3, -0.6), radius: 1.1, colors: [Color(0x14A855F7), Colors.transparent]),
      ),
      padding: EdgeInsets.fromLTRB(0, mobile ? 60 : 96, 0, mobile ? 60 : 96),
      child: MaxWidthBox(
        child: mobile
            ? Column(children: [copy, const SizedBox(height: 44), visual])
            : Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
                Expanded(flex: 6, child: copy),
                const SizedBox(width: 56),
                Expanded(flex: 6, child: Center(child: visual)),
              ]),
      ),
    );
  }
}

class _AgentPreview extends StatelessWidget {
  const _AgentPreview();

  @override
  Widget build(BuildContext context) {
    return Column(children: [
      Row(children: [
        Expanded(child: _Stat(value: '8', label: 'Clients', color: _accent)),
        const SizedBox(width: 10),
        Expanded(child: _Stat(value: '46', label: 'Properties', color: kBlue)),
        const SizedBox(width: 10),
        Expanded(child: _Stat(value: '5', label: 'Open issues', color: kOrange)),
      ]),
      const SizedBox(height: 12),
      const ProductRowMock(
          icon: Icons.person_outline_rounded, iconColor: kBlue,
          title: 'J. Henderson', subtitle: '6 properties · all compliant',
          statusLabel: 'Healthy', statusColor: kGreen),
      const SizedBox(height: 10),
      const ProductRowMock(
          icon: Icons.person_outline_rounded, iconColor: kAmber,
          title: 'Priya Shah', subtitle: '3 properties · 1 cert expiring',
          statusLabel: 'Review', statusColor: kAmber),
      const SizedBox(height: 10),
      const ProductRowMock(
          icon: Icons.person_outline_rounded, iconColor: kRed,
          title: 'M. Okafor', subtitle: '9 properties · Damp and mould overdue',
          statusLabel: 'Urgent', statusColor: kRed),
    ]);
  }
}

class _Stat extends StatelessWidget {
  final String value, label;
  final Color color;
  const _Stat({required this.value, required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 13),
      decoration: BoxDecoration(color: kSurface, borderRadius: BorderRadius.circular(12), border: Border.all(color: kBorder)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(value, style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: color, letterSpacing: -0.6)),
        const SizedBox(height: 2),
        Text(label, style: const TextStyle(fontSize: 11.5, color: kMuted)),
      ]),
    );
  }
}

// ── Portfolio oversight ─────────────────────────────────────────────────────
class _PortfolioRow extends StatelessWidget {
  const _PortfolioRow();

  @override
  Widget build(BuildContext context) {
    return RevealOnScroll(
      child: FeatureRow(
        accent: _accent,
        eyebrow: 'PORTFOLIO',
        title: 'Every landlord, in one portal.',
        body: 'Switch between clients without switching tools. Each landlord’s '
            'properties, tenancies and jobs live in one place — and you see the whole '
            'book at a glance.',
        points: const [
          'Unlimited landlord clients under one login',
          'Per-client view of properties, tenants and tenancies',
          'A portfolio-wide overview of what needs attention',
        ],
        visual: Column(children: const [
          ProductRowMock(
              icon: Icons.person_outline_rounded, iconColor: kBlue,
              title: 'J. Henderson', subtitle: '6 properties · Leeds',
              statusLabel: 'Healthy', statusColor: kGreen),
          SizedBox(height: 10),
          ProductRowMock(
              icon: Icons.person_outline_rounded, iconColor: kBlue,
              title: 'Priya Shah', subtitle: '3 properties · Manchester',
              statusLabel: 'Review', statusColor: kAmber),
          SizedBox(height: 10),
          ProductRowMock(
              icon: Icons.person_outline_rounded, iconColor: kBlue,
              title: 'M. Okafor', subtitle: '9 properties · Birmingham',
              statusLabel: 'Urgent', statusColor: kRed),
        ]),
      ),
    );
  }
}

// ── Compliance at scale ─────────────────────────────────────────────────────
class _ComplianceRow extends StatelessWidget {
  const _ComplianceRow();

  @override
  Widget build(BuildContext context) {
    return RevealOnScroll(
      child: FeatureRow(
        accent: _accent,
        flip: true,
        eyebrow: 'COMPLIANCE AT SCALE',
        title: 'Spot risk before it bites.',
        body: 'Compliance across dozens of properties is where things slip. Abode '
            'surfaces every expiring certificate and overdue hazard across the whole '
            'portfolio — so nothing lands on you by surprise.',
        points: const [
          'Expiring certs across every client, ranked by urgency',
          'Damp and mould response deadlines tracked on every property',
          'Know which landlord needs chasing, and why',
        ],
        visual: Column(children: const [
          ComplianceRowMock(
              icon: Icons.local_fire_department_outlined, label: 'Gas Safety — M. Okafor',
              detail: '12 Bridge St', chip: 'Expired', color: kRed),
          ComplianceRowMock(
              icon: Icons.bolt_outlined, label: 'EICR — Priya Shah',
              detail: 'Flat 2B', chip: '9 days', color: kAmber),
          ComplianceRowMock(
              icon: Icons.energy_savings_leaf_outlined, label: 'EPC — J. Henderson',
              detail: '14 Mossley Rd', chip: 'Valid', color: kGreen),
          ComplianceRowMock(
              icon: Icons.account_balance_outlined, label: 'Deposit — Priya Shah',
              detail: 'TDS · £1,200', chip: 'Valid', color: kGreen),
        ]),
      ),
    );
  }
}

// ── Incidents ─────────────────────────────────────────────────────────────────
class _IncidentsRow extends StatelessWidget {
  const _IncidentsRow();

  @override
  Widget build(BuildContext context) {
    return RevealOnScroll(
      child: FeatureRow(
        accent: _accent,
        eyebrow: 'MAINTENANCE',
        title: 'Maintenance across every property.',
        body: 'See every open job across all your clients, approve work, and keep '
            'vetted contractors moving — with the response clock visible so urgent '
            'hazards never sit idle.',
        points: const [
          'One queue of every open job across the portfolio',
          'Approve quotes and assign vetted contractors',
          'Urgent hazards flagged against their legal deadline',
        ],
        visual: Column(children: const [
          ProductRowMock(
              icon: Icons.warning_amber_rounded, iconColor: kRed,
              title: 'Damp & mould — 12 Bridge St', subtitle: 'Damp and mould · 2 days left',
              statusLabel: 'Urgent', statusColor: kRed),
          SizedBox(height: 10),
          ProductRowMock(
              icon: Icons.build_outlined, iconColor: kOrange,
              title: 'Boiler service — Flat 2B', subtitle: 'Quote received · £180',
              statusLabel: 'Review', statusColor: kPurple),
          SizedBox(height: 10),
          ProductRowMock(
              icon: Icons.check_circle_outline, iconColor: kGreen,
              title: 'Window repair — 14 Mossley Rd', subtitle: 'Completed · rated 5★',
              statusLabel: 'Done', statusColor: kGreen),
        ]),
      ),
    );
  }
}

// ── Tools band ────────────────────────────────────────────────────────────────
class _ToolsBand extends StatelessWidget {
  const _ToolsBand();

  static const _items = [
    (Icons.receipt_long_outlined, 'Arrears tracking', 'See who’s behind on rent across every client, and chase it from one screen.'),
    (Icons.fact_check_outlined, 'Inspections', 'Schedule and record property inspections with photos, kept against each tenancy.'),
    (Icons.handshake_outlined, 'Agreements & packs', 'Generate tenancy agreements and tenant welcome packs in a few taps.'),
  ];

  @override
  Widget build(BuildContext context) {
    final mobile = kIsMobile(context);
    final cards = _items
        .map((i) => Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(color: kCard, borderRadius: BorderRadius.circular(16), border: Border.all(color: kBorder)),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Container(
                  width: 42, height: 42,
                  decoration: BoxDecoration(color: _accent.withOpacity(0.12), borderRadius: BorderRadius.circular(11)),
                  child: Icon(i.$1, color: _accent, size: 21)),
                const SizedBox(height: 16),
                Text(i.$2, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: kText, letterSpacing: -0.2)),
                const SizedBox(height: 8),
                Text(i.$3, style: const TextStyle(fontSize: 13.5, color: kSub, height: 1.55)),
              ]),
            ))
        .toList();

    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(vertical: mobile ? 64 : 96),
      decoration: BoxDecoration(
        color: kSurface.withOpacity(0.4),
        border: const Border(top: BorderSide(color: kBorder), bottom: BorderSide(color: kBorder)),
      ),
      child: MaxWidthBox(
        child: Column(children: [
          const SplitHeader(
            accent: _accent,
            eyebrow: 'THE DAY-TO-DAY',
            title: 'The agency admin,\nhandled.',
            supporting: 'The recurring jobs that fill an agent’s week — arrears, inspections, agreements — in one place.'),
          const SizedBox(height: 44),
          if (mobile)
            Column(children: [for (final c in cards) Padding(padding: const EdgeInsets.only(bottom: 16), child: c)])
          else
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              for (var i = 0; i < cards.length; i++) ...[
                if (i > 0) const SizedBox(width: 16),
                Expanded(child: cards[i]),
              ],
            ]),
        ]),
      ),
    );
  }
}

// ── Scenarios ─────────────────────────────────────────────────────────────────
class _Scenarios extends StatelessWidget {
  const _Scenarios();

  @override
  Widget build(BuildContext context) {
    final mobile = kIsMobile(context);
    const cards = [
      ScenarioCard(
        icon: Icons.storefront_outlined, accent: kPurple,
        who: 'A small letting agency',
        scenario: 'Ran four landlord clients across email, a shared inbox and a wall planner.',
        outcome: 'Now manages every client in one portal — and reviews the whole book each Monday in minutes.'),
      ScenarioCard(
        icon: Icons.badge_outlined, accent: kBlue,
        who: 'A self-employed property manager',
        scenario: 'Took on more landlords than spreadsheets could handle, and started missing renewals.',
        outcome: 'Gets every expiring certificate ranked by urgency across all clients — nothing slips now.'),
      ScenarioCard(
        icon: Icons.trending_up_outlined, accent: kGreen,
        who: 'An agency scaling up',
        scenario: 'Wanted to add doors without adding headcount or chaos.',
        outcome: 'Adds new landlord clients in minutes and keeps the same calm, single-portal workflow.'),
    ];

    return Padding(
      padding: EdgeInsets.symmetric(vertical: mobile ? 64 : 100),
      child: MaxWidthBox(
        child: Column(children: [
          const SplitHeader(
            accent: _accent,
            eyebrow: 'REAL SITUATIONS',
            title: 'Built around how\nagents actually work.',
            supporting: 'From a single property manager to an agency adding doors every month.'),
          const SizedBox(height: 48),
          if (mobile)
            Column(children: [for (final c in cards) Padding(padding: const EdgeInsets.only(bottom: 16), child: c)])
          else
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              for (var i = 0; i < cards.length; i++) ...[
                if (i > 0) const SizedBox(width: 16),
                Expanded(child: cards[i]),
              ],
            ]),
        ]),
      ),
    );
  }
}

// ── CTA ─────────────────────────────────────────────────────────────────────
class _CtaBand extends StatelessWidget {
  const _CtaBand();

  @override
  Widget build(BuildContext context) {
    final mobile = kIsMobile(context);
    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(vertical: mobile ? 72 : 100),
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: kBorder)),
        gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFF15092A), kBg]),
      ),
      child: MaxWidthBox(
        child: Column(children: [
          Text('Run every client\nfrom one portal.',
              textAlign: TextAlign.center,
              style: TextStyle(
                  fontSize: mobile ? 32 : 46, fontWeight: FontWeight.w700, color: kText, letterSpacing: -1.5, height: 1.1)),
          const SizedBox(height: 18),
          const Text('Maintenance, compliance and tenancies across your whole book — in one place.',
              textAlign: TextAlign.center, style: TextStyle(fontSize: 17, color: kSub)),
          const SizedBox(height: 32),
          CtaButton(label: 'Get started free', onTap: () => context.go('${AppRoutes.auth}?role=agent')),
          const SizedBox(height: 16),
          const Text('One subscription · Every client in one place · Cancel any time',
              textAlign: TextAlign.center, style: TextStyle(fontSize: 13, color: kMuted)),
        ]),
      ),
    );
  }
}
