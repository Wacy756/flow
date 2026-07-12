import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/app_router.dart';
import '../widgets/marketing_kit.dart';

const _accent = kGreen; // tenant accent

class TenantsScreen extends StatelessWidget {
  const TenantsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const MarketingPage(
      sections: [
        _Hero(),
        _RepairsRow(),
        _DocumentsRow(),
        _RightsRow(),
        _FreeBand(),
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
            Icon(Icons.person_outline_rounded, size: 13, color: _accent),
            SizedBox(width: 7),
            Text('Tenants · Free forever',
                style: TextStyle(fontSize: 13, color: _accent, fontWeight: FontWeight.w600, letterSpacing: -0.1)),
          ]),
        ),
        const SizedBox(height: 28),
        Text(
          'Renting, without\nthe runaround.',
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
          'Report repairs and track every fix, keep your tenancy documents in one '
          'place, and know exactly where you stand on rent, deposit and your rights — '
          'all in one free app.',
          textAlign: mobile ? TextAlign.center : TextAlign.start,
          style: const TextStyle(fontSize: 17, color: kSub, height: 1.55),
        ),
        const SizedBox(height: 32),
        Wrap(
          spacing: 14,
          runSpacing: 12,
          alignment: mobile ? WrapAlignment.center : WrapAlignment.start,
          children: [
            CtaButton(label: 'Get started free', onTap: () => context.go('${AppRoutes.auth}?role=tenant')),
          ],
        ),
        const SizedBox(height: 18),
        const Text('Free forever · No card needed · Join in two minutes',
            style: TextStyle(fontSize: 13, color: kMuted)),
        const SizedBox(height: 22),
        const AppStoreButtons(),
      ],
    );

    final visual = PhoneFrame(child: const TenantHomeScreenMock());

    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        gradient: RadialGradient(center: Alignment(0.3, -0.6), radius: 1.1, colors: [Color(0x1422C55E), Colors.transparent]),
      ),
      padding: EdgeInsets.fromLTRB(0, mobile ? 60 : 88, 0, mobile ? 60 : 88),
      child: MaxWidthBox(
        child: mobile
            ? Column(children: [copy, const SizedBox(height: 48), visual])
            : Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
                Expanded(flex: 6, child: copy),
                const SizedBox(width: 56),
                Expanded(flex: 5, child: Center(child: visual)),
              ]),
      ),
    );
  }
}

// ── Repairs ─────────────────────────────────────────────────────────────────
class _RepairsRow extends StatelessWidget {
  const _RepairsRow();

  @override
  Widget build(BuildContext context) {
    return RevealOnScroll(
      child: FeatureRow(
        accent: _accent,
        eyebrow: 'REPAIRS',
        title: 'Report a repair in seconds.',
        body: 'Snap a photo, describe the problem, send. Your landlord sees it '
            'straight away — and you can follow every step without a single phone call '
            'or “just chasing this up” text.',
        points: const [
          'Photo, description, done — reported in under a minute',
          'See when it’s approved, booked and fixed',
          'A record of everything, in case anyone forgets',
        ],
        visual: Column(children: const [
          ProductRowMock(
              icon: Icons.water_drop_outlined, iconColor: kBlue,
              title: 'Leaking kitchen tap', subtitle: 'Reported · landlord notified',
              statusLabel: 'Sent', statusColor: kAmber),
          SizedBox(height: 10),
          ProductRowMock(
              icon: Icons.build_outlined, iconColor: kOrange,
              title: 'Plumber confirmed', subtitle: 'Tuesday 9am · Tom’s Plumbing',
              statusLabel: 'Booked', statusColor: kOrange),
          SizedBox(height: 10),
          ProductRowMock(
              icon: Icons.check_circle_outline, iconColor: kGreen,
              title: 'Fixed', subtitle: 'You confirmed it’s sorted',
              statusLabel: 'Done', statusColor: kGreen),
        ]),
      ),
    );
  }
}

// ── Documents ───────────────────────────────────────────────────────────────
class _DocumentsRow extends StatelessWidget {
  const _DocumentsRow();

  @override
  Widget build(BuildContext context) {
    return RevealOnScroll(
      child: FeatureRow(
        accent: _accent,
        flip: true,
        eyebrow: 'YOUR TENANCY',
        title: 'Everything, in one place.',
        body: 'Your agreement, deposit protection, gas safety certificate and '
            'inventory — all in your pocket. No more digging through emails when '
            'you need to find something.',
        points: const [
          'Tenancy agreement and inventory, always to hand',
          'See your deposit is protected, and in which scheme',
          'Safety certificates your landlord has filed',
        ],
        visual: Column(children: const [
          ComplianceRowMock(
              icon: Icons.description_outlined, label: 'Tenancy agreement',
              detail: 'Signed · 12 Jan 2026', chip: 'Filed', color: kGreen),
          ComplianceRowMock(
              icon: Icons.account_balance_outlined, label: 'Deposit protected',
              detail: 'DPS · £1,400', chip: 'Valid', color: kGreen),
          ComplianceRowMock(
              icon: Icons.local_fire_department_outlined, label: 'Gas Safety (CP12)',
              detail: '8 Carter Street', chip: 'Valid', color: kGreen),
          ComplianceRowMock(
              icon: Icons.checklist_outlined, label: 'Move-in inventory',
              detail: 'Agreed · 12 photos', chip: 'Filed', color: kGreen),
        ]),
      ),
    );
  }
}

// ── Rights ──────────────────────────────────────────────────────────────────
class _RightsRow extends StatelessWidget {
  const _RightsRow();

  @override
  Widget build(BuildContext context) {
    return RevealOnScroll(
      child: FeatureRow(
        accent: _accent,
        eyebrow: 'KNOW YOUR RIGHTS',
        title: 'Know exactly where you stand.',
        body: 'Renting can feel like the rules are hidden. Abode shows you the things '
            'that matter — in plain English — so you’re never caught out.',
        points: const [
          'Your deposit must be protected — see that it is',
          'Clear notice periods under the Renters’ Rights Act',
          'Plain-English guidance, and where to get free help',
        ],
        visual: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(color: kCard, borderRadius: BorderRadius.circular(16), border: Border.all(color: kBorder)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: const [
            _RightRow(icon: Icons.shield_outlined, title: 'Deposit protected', detail: 'Held in DPS — you can’t lose it unfairly'),
            _RightRow(icon: Icons.event_outlined, title: 'Notice period', detail: 'You’re entitled to proper written notice'),
            _RightRow(icon: Icons.gavel_outlined, title: 'No illegal eviction', detail: 'You can only be evicted by the correct process'),
            _RightRow(icon: Icons.support_agent_outlined, title: 'Free help', detail: 'Links to Shelter & Citizens Advice', last: true),
          ]),
        ),
      ),
    );
  }
}

class _RightRow extends StatelessWidget {
  final IconData icon;
  final String title, detail;
  final bool last;
  const _RightRow({required this.icon, required this.title, required this.detail, this.last = false});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: last ? 0 : 16),
      child: Row(children: [
        Container(
          width: 36, height: 36,
          decoration: BoxDecoration(color: kGreen.withOpacity(0.12), borderRadius: BorderRadius.circular(10)),
          child: Icon(icon, color: kGreen, size: 18)),
        const SizedBox(width: 13),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: kText)),
            const SizedBox(height: 2),
            Text(detail, style: const TextStyle(fontSize: 12.5, color: kSub, height: 1.4)),
          ])),
      ]),
    );
  }
}

// ── Free band ─────────────────────────────────────────────────────────────────
class _FreeBand extends StatelessWidget {
  const _FreeBand();

  @override
  Widget build(BuildContext context) {
    final mobile = kIsMobile(context);
    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(vertical: mobile ? 64 : 96),
      decoration: BoxDecoration(
        color: kSurface.withOpacity(0.4),
        border: const Border(top: BorderSide(color: kBorder), bottom: BorderSide(color: kBorder)),
      ),
      child: MaxWidthBox(
        child: Column(children: [
          Container(
            width: 56, height: 56,
            decoration: BoxDecoration(color: kGreen.withOpacity(0.12), borderRadius: BorderRadius.circular(16)),
            child: const Icon(Icons.volunteer_activism_outlined, color: kGreen, size: 28)),
          const SizedBox(height: 20),
          Text('Free for tenants. Always.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: mobile ? 30 : 42, fontWeight: FontWeight.w700, color: kText, letterSpacing: -1.2, height: 1.1)),
          const SizedBox(height: 14),
          const Text(
            'No subscription, no fees, no catch. You’ll never be charged to report a '
            'repair, store your documents or message your landlord. That’s a promise.',
            textAlign: TextAlign.center, style: TextStyle(fontSize: 15.5, color: kSub, height: 1.6)),
          const SizedBox(height: 28),
          const Center(child: AppStoreButtons()),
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
        icon: Icons.water_drop_outlined, accent: kBlue,
        who: 'A tenant with a Sunday-night leak',
        scenario: 'A pipe started dripping at the weekend — and texting the landlord meant waiting and hoping.',
        outcome: 'Reported it in the app on Sunday, watched a plumber get confirmed for Tuesday.'),
      ScenarioCard(
        icon: Icons.account_balance_outlined, accent: kGreen,
        who: 'A tenant worried about their deposit',
        scenario: 'Wasn’t sure if their £1,400 deposit was even protected, or where.',
        outcome: 'Opened the app and saw it logged in the DPS scheme, with the reference, in one tap.'),
      ScenarioCard(
        icon: Icons.move_to_inbox_outlined, accent: kPurple,
        who: 'A tenant who received notice',
        scenario: 'Got a letter to leave and didn’t know what was and wasn’t allowed.',
        outcome: 'Saw their rights in plain English, plus links to Shelter and Citizens Advice for free help.'),
    ];

    return Padding(
      padding: EdgeInsets.symmetric(vertical: mobile ? 64 : 100),
      child: MaxWidthBox(
        child: Column(children: [
          const SplitHeader(
            accent: _accent,
            eyebrow: 'REAL SITUATIONS',
            title: 'Built around how\nrenting actually feels.',
            supporting: 'The small moments where renting normally means waiting, chasing or quietly worrying.'),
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
        gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFF0E1A12), kBg]),
      ),
      child: MaxWidthBox(
        child: Column(children: [
          Text('Your home, sorted.',
              textAlign: TextAlign.center,
              style: TextStyle(
                  fontSize: mobile ? 34 : 48, fontWeight: FontWeight.w700, color: kText, letterSpacing: -1.5, height: 1.1)),
          const SizedBox(height: 18),
          const Text('Free for tenants, forever. Join in two minutes — no card needed.',
              textAlign: TextAlign.center, style: TextStyle(fontSize: 17, color: kSub)),
          const SizedBox(height: 32),
          CtaButton(label: 'Get started free', onTap: () => context.go('${AppRoutes.auth}?role=tenant')),
          const SizedBox(height: 24),
          const Center(child: AppStoreButtons()),
        ]),
      ),
    );
  }
}
