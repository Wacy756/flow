import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/app_router.dart';
import '../widgets/marketing_kit.dart';

const _accent = kBlue; // landlord accent

class LandlordsScreen extends StatelessWidget {
  const LandlordsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const MarketingPage(
      sections: [
        _Hero(),
        _MaintenanceRow(),
        _ComplianceRow(),
        _MoneyRow(),
        _LawBand(),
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
            Icon(Icons.home_work_outlined, size: 13, color: _accent),
            SizedBox(width: 7),
            Text('Landlords',
                style: TextStyle(fontSize: 13, color: _accent, fontWeight: FontWeight.w600, letterSpacing: -0.1)),
          ]),
        ),
        const SizedBox(height: 28),
        Text(
          'Every property, tenant\nand deadline — handled.',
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
          'One dashboard for maintenance, compliance, documents and rent — '
          'with alerts before anything slips. Swap the spreadsheets and WhatsApp '
          'threads for a system that keeps up with you.',
          textAlign: mobile ? TextAlign.center : TextAlign.start,
          style: const TextStyle(fontSize: 17, color: kSub, height: 1.55),
        ),
        const SizedBox(height: 32),
        Wrap(
          spacing: 14,
          runSpacing: 12,
          alignment: mobile ? WrapAlignment.center : WrapAlignment.start,
          children: [
            CtaButton(label: 'Get started free', onTap: () => context.go('${AppRoutes.auth}?role=landlord')),
            CtaButton(label: 'See pricing', filled: false, trailingIcon: Icons.arrow_forward, onTap: () => context.go(AppRoutes.pricing)),
          ],
        ),
        const SizedBox(height: 18),
        const Text('30 days free, then from £9.99/mo · Free for your tenants · Cancel any time',
            style: TextStyle(fontSize: 13, color: kMuted)),
      ],
    );

    final visual = ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 480),
      child: const BrowserFrame(child: _PortfolioPreview()),
    );

    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        gradient: RadialGradient(center: Alignment(0.3, -0.6), radius: 1.1, colors: [Color(0x143B82F6), Colors.transparent]),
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

class _PortfolioPreview extends StatelessWidget {
  const _PortfolioPreview();

  @override
  Widget build(BuildContext context) {
    return Column(children: [
      Row(children: [
        Expanded(child: _Stat(value: '12', label: 'Properties', color: _accent)),
        const SizedBox(width: 10),
        Expanded(child: _Stat(value: '3', label: 'Open jobs', color: kOrange)),
        const SizedBox(width: 10),
        Expanded(child: _Stat(value: '£8,400', label: 'Rent / mo', color: kGreen)),
      ]),
      const SizedBox(height: 12),
      const ComplianceRowMock(
          icon: Icons.local_fire_department_outlined, label: 'Gas Safety (CP12)',
          detail: '14 Mossley Rd', chip: '12 days', color: kAmber),
      const ComplianceRowMock(
          icon: Icons.build_outlined, label: 'Leaking tap',
          detail: 'Plumber confirmed · Tue', chip: 'In progress', color: kOrange),
      const ComplianceRowMock(
          icon: Icons.payments_outlined, label: 'Rent received',
          detail: '8 Carter Street · £1,250', chip: 'On time', color: kGreen),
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

// ── Maintenance ───────────────────────────────────────────────────────────────
class _MaintenanceRow extends StatelessWidget {
  const _MaintenanceRow();

  @override
  Widget build(BuildContext context) {
    return RevealOnScroll(
      child: FeatureRow(
        accent: _accent,
        eyebrow: 'MAINTENANCE',
        title: 'Repairs handled, not chased.',
        body: 'Tenants report issues with photos. You approve in a tap. A vetted '
            'contractor quotes, does the work and gets paid — and you can see exactly '
            'where every job stands.',
        points: const [
          'Approve repairs and quotes without the back-and-forth',
          'Damp and mould response timers running automatically, ready for Awaab’s Law',
          'A full history against each property, for every dispute',
        ],
        visual: Column(children: const [
          ProductRowMock(
              icon: Icons.water_drop_outlined, iconColor: kBlue,
              title: 'Leaking tap — 14 Mossley Rd', subtitle: 'Reported by tenant · 2h ago',
              statusLabel: 'New', statusColor: kAmber),
          SizedBox(height: 10),
          ProductRowMock(
              icon: Icons.build_outlined, iconColor: kOrange,
              title: 'Boiler service — 8 Carter Street', subtitle: 'Plumber confirmed · Tue 9am',
              statusLabel: 'In progress', statusColor: kOrange),
          SizedBox(height: 10),
          ProductRowMock(
              icon: Icons.check_circle_outline, iconColor: kGreen,
              title: 'Window repair — Flat 2B', subtitle: 'Completed · rated 5★',
              statusLabel: 'Done', statusColor: kGreen),
        ]),
      ),
    );
  }
}

// ── Compliance ────────────────────────────────────────────────────────────────
class _ComplianceRow extends StatelessWidget {
  const _ComplianceRow();

  @override
  Widget build(BuildContext context) {
    return RevealOnScroll(
      child: FeatureRow(
        accent: _accent,
        flip: true,
        eyebrow: 'COMPLIANCE',
        title: 'Never miss a certificate again.',
        body: 'Gas, electrical, EPC and deposit protection — stored against each '
            'property, with countdowns that warn you weeks before anything lapses. '
            'The stuff that gets landlords fined, handled.',
        points: const [
          'Alerts 30 days before expiry, not after',
          'Every document filed against the right property',
          'Renters’ Rights Act-ready paperwork built in',
        ],
        visual: Column(children: const [
          ComplianceRowMock(
              icon: Icons.local_fire_department_outlined, label: 'Gas Safety (CP12)',
              detail: '14 Mossley Rd', chip: '12 days', color: kAmber),
          ComplianceRowMock(
              icon: Icons.bolt_outlined, label: 'EICR — Electrical', detail: 'Flat 2B', chip: 'Valid', color: kGreen),
          ComplianceRowMock(
              icon: Icons.energy_savings_leaf_outlined, label: 'EPC Rating', detail: '8 Carter Street', chip: 'Expired', color: kRed),
          ComplianceRowMock(
              icon: Icons.account_balance_outlined, label: 'Deposit protected', detail: 'DPS · £1,400', chip: 'Valid', color: kGreen),
        ]),
      ),
    );
  }
}

// ── Money ─────────────────────────────────────────────────────────────────────
class _MoneyRow extends StatelessWidget {
  const _MoneyRow();

  @override
  Widget build(BuildContext context) {
    return RevealOnScroll(
      child: FeatureRow(
        accent: _accent,
        eyebrow: 'RENT & MONEY',
        title: 'See the rent, not the chaos.',
        body: 'Know what’s due, what’s landed and what’s late across every property — '
            'and keep contractor payments and invoices in one tidy, auditable place.',
        points: const [
          'Rent due and received at a glance, per property',
          'Contractor invoices and payments tracked with an audit trail',
          'Rent-review reminders so you never leave money on the table',
        ],
        visual: Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(color: kCard, borderRadius: BorderRadius.circular(16), border: Border.all(color: kBorder)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('This month', style: TextStyle(fontSize: 12, color: kSub, fontWeight: FontWeight.w600, letterSpacing: 0.3)),
            const SizedBox(height: 4),
            const Text('£8,400', style: TextStyle(fontSize: 38, fontWeight: FontWeight.w800, color: kText, letterSpacing: -1.8, height: 1)),
            const SizedBox(height: 2),
            const Text('collected across 12 properties', style: TextStyle(fontSize: 12.5, color: kMuted)),
            const SizedBox(height: 16),
            const ProductRowMock(
                icon: Icons.payments_outlined, iconColor: kGreen,
                title: '8 Carter Street', subtitle: 'Paid on time · £1,250',
                statusLabel: 'Received', statusColor: kGreen),
            const SizedBox(height: 10),
            const ProductRowMock(
                icon: Icons.schedule_outlined, iconColor: kAmber,
                title: '14 Mossley Rd', subtitle: 'Due in 3 days · £1,100',
                statusLabel: 'Upcoming', statusColor: kAmber),
          ]),
        ),
      ),
    );
  }
}

// ── UK law band ───────────────────────────────────────────────────────────────
class _LawBand extends StatelessWidget {
  const _LawBand();

  static const _items = [
    (Icons.gpp_good_outlined, 'Renters’ Rights Act ready', 'Correct notice language and processes, kept current with the law.'),
    (Icons.local_fire_department_outlined, "Damp and mould timers", 'Response deadlines tracked on every repair, built for when Awaab’s Law reaches private rentals.'),
    (Icons.account_balance_outlined, 'Deposit scheme aware', 'Built around DPS, TDS and MyDeposits — protection logged and dated.'),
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
            eyebrow: 'BUILT FOR UK LETTINGS',
            title: 'Stay on the right\nside of the law.',
            supporting: 'Abode is built around the regulations UK landlords actually answer to — not bolted on as an afterthought.'),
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
        icon: Icons.apartment_outlined, accent: kBlue,
        who: 'A landlord with six properties',
        scenario: 'Juggled gas certs, EICRs and rent dates across three spreadsheets and a memory that occasionally failed.',
        outcome: 'Now sees every deadline counting down in one place — and hasn’t missed a renewal since.'),
      ScenarioCard(
        icon: Icons.vpn_key_outlined, accent: kGreen,
        who: 'An accidental landlord',
        scenario: 'Renting out an inherited flat with no idea what compliance they were on the hook for.',
        outcome: 'Gets told exactly what’s needed and when — and keeps the agreement and deposit details in one tap.'),
      ScenarioCard(
        icon: Icons.manage_accounts_outlined, accent: kPurple,
        who: 'A self-managing landlord',
        scenario: 'Wanted to drop their letting agent’s 10% fee but feared losing the structure.',
        outcome: 'Runs maintenance, compliance and rent themselves — for a few pounds per property instead of a cut of every rent.'),
    ];

    return Padding(
      padding: EdgeInsets.symmetric(vertical: mobile ? 64 : 100),
      child: MaxWidthBox(
        child: Column(children: [
          const SplitHeader(
            accent: _accent,
            eyebrow: 'REAL SITUATIONS',
            title: 'Built around how\nlandlords actually work.',
            supporting: 'Whether it’s one flat or a dozen doors, the day-to-day looks much the same.'),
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
        gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFF0A1426), kBg]),
      ),
      child: MaxWidthBox(
        child: Column(children: [
          Text('Stop managing rentals\nfrom your inbox.',
              textAlign: TextAlign.center,
              style: TextStyle(
                  fontSize: mobile ? 32 : 46, fontWeight: FontWeight.w700, color: kText, letterSpacing: -1.5, height: 1.1)),
          const SizedBox(height: 18),
          const Text('One dashboard for every property, tenant and deadline. Free to start.',
              textAlign: TextAlign.center, style: TextStyle(fontSize: 17, color: kSub)),
          const SizedBox(height: 32),
          CtaButton(label: 'Get started free', onTap: () => context.go('${AppRoutes.auth}?role=landlord')),
          const SizedBox(height: 16),
          const Text('30 days free, then from £9.99/mo · Free for your tenants · Cancel any time',
              textAlign: TextAlign.center, style: TextStyle(fontSize: 13, color: kMuted)),
        ]),
      ),
    );
  }
}
