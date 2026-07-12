import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/app_router.dart';
import '../widgets/marketing_kit.dart';

// ═══════════════════════════════════════════════════════════════════════════
//  ABODE — LANDING PAGE
//  Fully responsive (one code path, web + mobile web). Built on marketing_kit.
// ═══════════════════════════════════════════════════════════════════════════

class LandingScreen extends StatefulWidget {
  const LandingScreen({super.key});

  @override
  State<LandingScreen> createState() => _LandingScreenState();
}

class _LandingScreenState extends State<LandingScreen> {
  final _scroll = ScrollController();
  final _howKey = GlobalKey();
  bool _solid = false;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(() {
      final s = _scroll.offset > 40;
      if (s != _solid) setState(() => _solid = s);
    });
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _scrollToHow() {
    final ctx = _howKey.currentContext;
    if (ctx != null) {
      Scrollable.ensureVisible(ctx,
          duration: const Duration(milliseconds: 450), curve: Curves.easeInOut, alignment: 0.05);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kBg,
      body: Stack(
        children: [
          SingleChildScrollView(
            controller: _scroll,
            child: Column(
              children: [
                const SizedBox(height: 72),
                // Each section isolated in its own layer so canvaskit composites
                // cached layers on scroll instead of repainting the whole page.
                for (final s in <Widget>[
                  _Hero(onSeeHow: _scrollToHow),
                  const _TrustBar(),
                  const _Manifesto(),
                  const _BeforeAfter(),
                  const _FeatureRows(),
                  const _PhoneShowcase(),
                  const _Roles(),
                  _HowItWorks(key: _howKey),
                  const _DownloadBand(),
                  const _Cta(),
                  const MarketingFooter(),
                ])
                  RepaintBoundary(child: s),
              ],
            ),
          ),
          Positioned(top: 0, left: 0, right: 0, child: MarketingNav(solid: _solid)),
        ],
      ),
    );
  }
}

// ── Hero ────────────────────────────────────────────────────────────────────
class _Hero extends StatelessWidget {
  final VoidCallback onSeeHow;
  const _Hero({required this.onSeeHow});

  @override
  Widget build(BuildContext context) {
    final mobile = kIsMobile(context);

    final pill = Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      decoration: BoxDecoration(
        color: kGreen.withOpacity(0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: kGreen.withOpacity(0.25)),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: const [
        SizedBox(width: 6, height: 6, child: DecoratedBox(decoration: BoxDecoration(color: kGreen, shape: BoxShape.circle))),
        SizedBox(width: 8),
        Text('Now in beta · Free while we grow',
            style: TextStyle(fontSize: 13, color: kGreen, fontWeight: FontWeight.w500)),
      ]),
    );

    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        gradient: RadialGradient(center: Alignment(0, -0.7), radius: 1.2, colors: [Color(0x1422C55E), Colors.transparent]),
      ),
      padding: EdgeInsets.fromLTRB(0, mobile ? 56 : 104, 0, mobile ? 64 : 96),
      child: MaxWidthBox(
        child: Column(children: [
          pill,
          SizedBox(height: mobile ? 26 : 36),
          Text.rich(
            const TextSpan(children: [
              TextSpan(text: 'Stop running your\nrentals from '),
              TextSpan(text: 'WhatsApp.', style: TextStyle(color: kGreen)),
            ]),
            textAlign: TextAlign.center,
            style: TextStyle(
                fontSize: mobile ? 38 : 64, fontWeight: FontWeight.w700, color: kText, letterSpacing: -2.0, height: 1.06),
          ),
          SizedBox(height: mobile ? 18 : 22),
          Text(
            mobile
                ? 'Maintenance, compliance, documents and messages — in one place instead of scattered across texts and spreadsheets.'
                : 'Maintenance, compliance, documents and messages —\nscattered across texts, emails and spreadsheets.\nAbode puts every property, tenant and job in one place.',
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 18, color: kSub, height: 1.55, letterSpacing: -0.2),
          ),
          SizedBox(height: mobile ? 28 : 40),
          Wrap(
            spacing: 14,
            runSpacing: 12,
            alignment: WrapAlignment.center,
            children: [
              CtaButton(label: 'Get started free', onTap: () => context.go(AppRoutes.auth)),
              CtaButton(label: 'See how it works', filled: false, trailingIcon: Icons.arrow_forward, onTap: onSeeHow),
            ],
          ),
          const SizedBox(height: 18),
          const Text(
            'Free forever for tenants · First property free, then from £3.50/mo each · No setup fees',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 13, color: kMuted),
          ),
          SizedBox(height: mobile ? 44 : 64),
          // Product preview — browser-framed dashboard on every width
          // (the phone showcase below is the dedicated mobile-app moment).
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 880),
              child: const BrowserFrame(child: _DashboardPreview()),
            ),
          ),
        ]),
      ),
    );
  }
}

// Faithful dashboard slice for the hero browser frame.
class _DashboardPreview extends StatelessWidget {
  const _DashboardPreview();

  @override
  Widget build(BuildContext context) {
    const stats = [
      _MiniStat(value: '12', label: 'Properties', color: kBlue),
      _MiniStat(value: '3', label: 'Open jobs', color: kOrange),
      _MiniStat(value: '✓', label: 'Compliant', color: kGreen),
      _MiniStat(value: '£8,400', label: 'Rent / mo', color: kText),
    ];
    return Column(children: [
      LayoutBuilder(builder: (context, c) {
        // 4-across on wide frames, 2×2 on narrow ones so figures never cramp.
        final twoUp = c.maxWidth < 460;
        if (twoUp) {
          return Column(children: [
            Row(children: [Expanded(child: stats[0]), const SizedBox(width: 12), Expanded(child: stats[1])]),
            const SizedBox(height: 12),
            Row(children: [Expanded(child: stats[2]), const SizedBox(width: 12), Expanded(child: stats[3])]),
          ]);
        }
        return Row(children: [
          for (var i = 0; i < stats.length; i++) ...[
            if (i > 0) const SizedBox(width: 12),
            Expanded(child: stats[i]),
          ],
        ]);
      }),
      const SizedBox(height: 12),
      const ProductRowMock(
        icon: Icons.build_outlined, iconColor: kOrange,
        title: 'Leaking tap — 14 Mossley Rd',
        subtitle: 'Quote accepted · plumber confirmed Tue',
        statusLabel: 'In progress', statusColor: kOrange,
      ),
      const SizedBox(height: 10),
      const ProductRowMock(
        icon: Icons.verified_user_outlined, iconColor: kGreen,
        title: 'Gas safety certificate — Flat 2B',
        subtitle: 'Renewed · valid until 03 May 2027',
        statusLabel: 'Valid', statusColor: kGreen,
      ),
      const SizedBox(height: 10),
      const ProductRowMock(
        icon: Icons.payments_outlined, iconColor: kGreen,
        title: 'Rent received — 8 Carter Street',
        subtitle: 'Paid on time · £1,250',
        statusLabel: 'Received', statusColor: kGreen,
      ),
    ]);
  }
}

class _MiniStat extends StatelessWidget {
  final String value, label;
  final Color color;
  const _MiniStat({required this.value, required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      decoration: BoxDecoration(color: kSurface, borderRadius: BorderRadius.circular(12), border: Border.all(color: kBorder)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(value, style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: color, letterSpacing: -0.8)),
        const SizedBox(height: 2),
        Text(label, style: const TextStyle(fontSize: 12, color: kMuted)),
      ]),
    );
  }
}

// ── Trust bar ─────────────────────────────────────────────────────────────────
class _TrustBar extends StatelessWidget {
  const _TrustBar();

  static const _items = [
    (Icons.gpp_good_outlined, "Renters' Rights Act ready"),
    (Icons.local_fire_department_outlined, "Awaab's Law tracking built in"),
    (Icons.account_balance_outlined, 'Deposit scheme aware'),
    (Icons.lock_outline, 'UK-hosted · GDPR compliant'),
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 32),
      decoration: BoxDecoration(
        color: kSurface.withOpacity(0.4),
        border: const Border(top: BorderSide(color: kBorder), bottom: BorderSide(color: kBorder)),
      ),
      child: MaxWidthBox(
        child: Wrap(
          alignment: WrapAlignment.center,
          spacing: 36,
          runSpacing: 16,
          children: _items
              .map((i) => Row(mainAxisSize: MainAxisSize.min, children: [
                    Icon(i.$1, size: 16, color: kGreen),
                    const SizedBox(width: 9),
                    Text(i.$2, style: const TextStyle(fontSize: 12.5, color: kSub)),
                  ]))
              .toList(),
        ),
      ),
    );
  }
}

// ── Manifesto (signature editorial moment — left-aligned, oversized) ──────────
class _Manifesto extends StatelessWidget {
  const _Manifesto();

  @override
  Widget build(BuildContext context) {
    final mobile = kIsMobile(context);
    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(vertical: mobile ? 52 : 108),
      child: MaxWidthBox(
        child: RevealOnScroll(
          child: Align(
            alignment: Alignment.centerLeft,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 940),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Container(width: 34, height: 3, color: kGreen),
                SizedBox(height: mobile ? 24 : 38),
                Text.rich(
                  const TextSpan(children: [
                    TextSpan(
                        text: 'A tenancy has four sides — landlord, tenant, contractor, agent. '
                            'Today they’re scattered across group chats, inboxes and three '
                            'different spreadsheets. '),
                    TextSpan(text: 'Abode is the one place they finally meet.', style: TextStyle(color: kGreen)),
                  ]),
                  style: TextStyle(
                    fontSize: mobile ? 23 : 38,
                    fontWeight: FontWeight.w600,
                    color: kText,
                    height: 1.36,
                    letterSpacing: -0.6,
                  ),
                ),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}

// ── Before / After ────────────────────────────────────────────────────────────
class _BeforeAfter extends StatelessWidget {
  const _BeforeAfter();

  static const _before = [
    '"Did you sort that boiler?" lost in a WhatsApp thread',
    'Gas certificate expired — you found out from the tenant',
    'Three spreadsheets, none of them current',
    'Contractor quotes scattered across email and text',
    'No record of who said what when a dispute kicks off',
    'Chasing rent and repairs from your phone at 9pm',
  ];
  static const _after = [
    'Every repair logged, quoted and tracked to completion',
    'Automatic alerts before any certificate expires',
    'One live dashboard — properties, tenants, money, docs',
    'Quotes and invoices in one thread, per job',
    'A timestamped record of every message and decision',
    'Tenants self-serve, so your evenings are your own',
  ];

  @override
  Widget build(BuildContext context) {
    final mobile = kIsMobile(context);
    final before = _Col(
      bg: kCard, border: kBorder, headerIcon: Icons.sentiment_dissatisfied_outlined,
      headerColor: kRed, headerLabel: 'Without Abode', rowIcon: Icons.close_rounded,
      rowColor: kRed.withOpacity(0.7), items: _before,
    );
    final after = _Col(
      bg: const Color(0xFF0A1E12), border: kGreen.withOpacity(0.2), headerIcon: Icons.sentiment_satisfied_outlined,
      headerColor: kGreen, headerLabel: 'With Abode', rowIcon: Icons.check_rounded,
      rowColor: kGreen, items: _after, glow: true,
    );

    return Padding(
      padding: EdgeInsets.symmetric(vertical: mobile ? 64 : 100),
      child: MaxWidthBox(
        child: Column(children: [
          const Eyebrow('THE DIFFERENCE'),
          const SizedBox(height: 16),
          Text('Two ways to manage a rental.\nOne of them works.',
              textAlign: TextAlign.center,
              style: TextStyle(
                  fontSize: mobile ? 30 : 42, fontWeight: FontWeight.w700, color: kText, letterSpacing: -1.2, height: 1.1)),
          const SizedBox(height: 48),
          if (mobile)
            Column(children: [before, const SizedBox(height: 16), after])
          else
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(child: before),
              const SizedBox(width: 24),
              Expanded(child: after),
            ]),
        ]),
      ),
    );
  }
}

class _Col extends StatelessWidget {
  final Color bg, border, headerColor, rowColor;
  final IconData headerIcon, rowIcon;
  final String headerLabel;
  final List<String> items;
  final bool glow;
  const _Col({
    required this.bg, required this.border, required this.headerIcon, required this.headerColor,
    required this.headerLabel, required this.rowIcon, required this.rowColor, required this.items, this.glow = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(30),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: border),
        boxShadow: glow ? [BoxShadow(color: kGreen.withOpacity(0.06), blurRadius: 48, offset: const Offset(0, 16))] : null,
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Icon(headerIcon, size: 20, color: headerColor),
          const SizedBox(width: 10),
          Text(headerLabel, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: headerColor, letterSpacing: -0.2)),
        ]),
        const SizedBox(height: 22),
        ...items.map((t) => Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Padding(padding: const EdgeInsets.only(top: 1), child: Icon(rowIcon, size: 16, color: rowColor)),
                const SizedBox(width: 11),
                Expanded(child: Text(t, style: const TextStyle(fontSize: 14, color: kText, height: 1.45))),
              ]),
            )),
      ]),
    );
  }
}

// ── Feature rows (alternating, real product panels) ─────────────────────────
class _FeatureRows extends StatelessWidget {
  const _FeatureRows();

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: kSurface.withOpacity(0.4),
        border: const Border(top: BorderSide(color: kBorder), bottom: BorderSide(color: kBorder)),
      ),
      child: Column(children: [
        RevealOnScroll(
          child: FeatureRow(
            eyebrow: 'MAINTENANCE',
            title: 'Repairs that close themselves.',
            body: 'A tenant reports an issue, you approve it, a vetted contractor quotes, '
                'does the work and gets paid — every step tracked, nothing lost in a text.',
            points: const [
              'One tap from “reported” to “resolved”',
              'Quotes and invoices attached to the job',
              'Awaab’s Law response clocks running in the background',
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
        ),
        RevealOnScroll(
          child: FeatureRow(
            flip: true,
            eyebrow: 'COMPLIANCE',
            title: 'Never miss a certificate again.',
            body: 'Gas, electrical, EPC and deposit protection — stored per property with '
                'countdowns that warn you weeks before anything lapses.',
            points: const [
              'Alerts 30 days before expiry, not after',
              'Every certificate filed against the right property',
              'Renters’ Rights Act-ready paperwork built in',
            ],
            visual: Column(children: const [
              ComplianceRowMock(
                icon: Icons.local_fire_department_outlined, label: 'Gas Safety (CP12)',
                detail: '14 Mossley Rd', chip: '12 days', color: kAmber),
              ComplianceRowMock(
                icon: Icons.bolt_outlined, label: 'EICR — Electrical',
                detail: 'Flat 2B', chip: 'Valid', color: kGreen),
              ComplianceRowMock(
                icon: Icons.energy_savings_leaf_outlined, label: 'EPC Rating',
                detail: '8 Carter Street', chip: 'Expired', color: kRed),
              ComplianceRowMock(
                icon: Icons.account_balance_outlined, label: 'Deposit protected',
                detail: 'DPS · £1,400', chip: 'Valid', color: kGreen),
            ]),
          ),
        ),
        RevealOnScroll(
          child: FeatureRow(
            eyebrow: 'MESSAGES',
            title: 'One thread. Everyone on it.',
            body: 'Landlord, tenant, agent and contractor — talking in one place, against '
                'the actual property and job. Timestamped, searchable, and there when you need it.',
            points: const [
              'No more lost texts or forwarded email chains',
              'Every decision kept on the record',
              'Tenants and contractors loop in automatically',
            ],
            visual: const _ThreadMock(),
          ),
        ),
      ]),
    );
  }
}

class _ThreadMock extends StatelessWidget {
  const _ThreadMock();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(color: kCard, borderRadius: BorderRadius.circular(16), border: Border.all(color: kBorder)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: const [
        Text('14 Mossley Rd · Leaking tap', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: kText)),
        SizedBox(height: 16),
        _Bubble(who: 'Tenant', color: kGreen, text: 'Kitchen tap won’t stop dripping — sent a photo.', mine: false),
        _Bubble(who: 'You', color: kBlue, text: 'Thanks — approving a plumber now.', mine: true),
        _Bubble(who: 'Tom (Plumber)', color: kOrange, text: 'Can come Tuesday 9am. Quote £140.', mine: false),
        _Bubble(who: 'Tenant', color: kGreen, text: 'Tuesday works, thank you!', mine: false),
      ]),
    );
  }
}

class _Bubble extends StatelessWidget {
  final String who, text;
  final Color color;
  final bool mine;
  const _Bubble({required this.who, required this.color, required this.text, required this.mine});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(
        crossAxisAlignment: mine ? CrossAxisAlignment.end : CrossAxisAlignment.start,
        children: [
          Text(who, style: TextStyle(fontSize: 10.5, color: color, fontWeight: FontWeight.w600)),
          const SizedBox(height: 3),
          Container(
            constraints: const BoxConstraints(maxWidth: 260),
            padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 9),
            decoration: BoxDecoration(
              color: mine ? kBlue.withOpacity(0.14) : kSurface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: mine ? kBlue.withOpacity(0.25) : kBorder),
            ),
            child: Text(text, style: const TextStyle(fontSize: 13, color: kText, height: 1.4)),
          ),
        ],
      ),
    );
  }
}

// ── Phone showcase (scroll-reveal) ─────────────────────────────────────────────
class _PhoneShowcase extends StatelessWidget {
  const _PhoneShowcase();

  static const _callouts = [
    (Icons.touch_app_outlined, 'Report a repair in three taps', 'Snap a photo, describe it, send. Your landlord sees it instantly.'),
    (Icons.schedule_outlined, 'See the engineer’s ETA', 'Track the visit and the fix without a single phone call.'),
    (Icons.notifications_active_outlined, 'Get notified at every step', 'Quote accepted, visit booked, job done — you always know.'),
  ];

  @override
  Widget build(BuildContext context) {
    final mobile = kIsMobile(context);

    final copy = Column(
      crossAxisAlignment: mobile ? CrossAxisAlignment.center : CrossAxisAlignment.start,
      children: [
        const Eyebrow('IN YOUR POCKET'),
        const SizedBox(height: 16),
        Text(
          'The whole tenancy,\nin one app.',
          textAlign: mobile ? TextAlign.center : TextAlign.start,
          style: TextStyle(
              fontSize: mobile ? 30 : 40, fontWeight: FontWeight.w700, color: kText, letterSpacing: -1.2, height: 1.1),
        ),
        const SizedBox(height: 14),
        Text(
          'Abode works in any browser, on any device — your phone included. Native apps are on the way.',
          textAlign: mobile ? TextAlign.center : TextAlign.start,
          style: const TextStyle(fontSize: 16, color: kSub, height: 1.55),
        ),
        const SizedBox(height: 28),
        ..._callouts.map((c) => Padding(
              padding: const EdgeInsets.only(bottom: 18),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Container(
                  width: 38, height: 38,
                  decoration: BoxDecoration(color: kGreen.withOpacity(0.12), borderRadius: BorderRadius.circular(10)),
                  child: Icon(c.$1, color: kGreen, size: 19),
                ),
                const SizedBox(width: 14),
                Flexible(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(c.$2, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: kText)),
                    const SizedBox(height: 3),
                    Text(c.$3, style: const TextStyle(fontSize: 13.5, color: kSub, height: 1.5)),
                  ]),
                ),
              ]),
            )),
        const SizedBox(height: 8),
        const AppStoreButtons(),
      ],
    );

    final phone = PhoneFrame(child: const TenantHomeScreenMock());

    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(vertical: mobile ? 64 : 100),
      child: MaxWidthBox(
        child: RevealOnScroll(
          child: mobile
              ? Column(children: [copy, const SizedBox(height: 44), phone])
              : Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
                  Expanded(flex: 6, child: copy),
                  const SizedBox(width: 64),
                  Expanded(flex: 5, child: Center(child: phone)),
                ]),
        ),
      ),
    );
  }
}

// ── Roles ───────────────────────────────────────────────────────────────────
class _Roles extends StatelessWidget {
  const _Roles();

  @override
  Widget build(BuildContext context) {
    final mobile = kIsMobile(context);
    const cards = [
      _RoleCard(bg: Color(0xFF0D1B33), glow: kBlue, icon: Icons.home_work_outlined, label: 'Landlord',
          bullets: ['Every property and document in one dashboard', 'Approve repairs and compliance in-app', 'Alerts before deadlines hit'], badge: 'First property free'),
      _RoleCard(bg: Color(0xFF0A1E12), glow: kGreen, icon: Icons.person_outline_rounded, label: 'Tenant',
          bullets: ['Report a repair in seconds, track it to done', 'Every tenancy document in your pocket', 'Know your rights, deposit and notice'], badge: 'Free forever', badgeFree: true),
      _RoleCard(bg: Color(0xFF221200), glow: kOrange, icon: Icons.build_outlined, label: 'Contractor',
          bullets: ['Get matched to jobs in your trade and area', 'Quote, invoice and get paid in-app', 'Keep 96% — no monthly fee'], badge: '4% per job'),
      _RoleCard(bg: Color(0xFF130A22), glow: kPurple, icon: Icons.shield_outlined, label: 'Agent',
          bullets: ['Manage portfolios across every client', 'Arrears, inspections and agreements', 'Spot compliance risk at a glance'], badge: 'Subscription'),
    ];

    return Padding(
      padding: EdgeInsets.symmetric(vertical: mobile ? 64 : 100),
      child: MaxWidthBox(
        child: Column(children: [
          const SplitHeader(
            eyebrow: 'WHO IT’S FOR',
            title: 'Everyone you rent with,\nin the same place.',
            supporting: 'Four roles, one shared source of truth — so the same repair, '
                'document or message never gets retyped four times.'),
          const SizedBox(height: 48),
          LayoutBuilder(builder: (context, c) {
            const gap = 16.0;
            final cols = c.maxWidth >= 900 ? 4 : (c.maxWidth >= 520 ? 2 : 1);
            final w = (c.maxWidth - gap * (cols - 1)) / cols;
            return Wrap(
              spacing: gap, runSpacing: gap,
              children: cards.map((card) => SizedBox(width: w, child: card)).toList(),
            );
          }),
        ]),
      ),
    );
  }
}

class _RoleCard extends StatelessWidget {
  final Color bg, glow;
  final IconData icon;
  final String label, badge;
  final List<String> bullets;
  final bool badgeFree;
  const _RoleCard({
    required this.bg, required this.glow, required this.icon, required this.label,
    required this.bullets, required this.badge, this.badgeFree = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(26),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(16), border: Border.all(color: glow.withOpacity(0.15))),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Container(
          width: 44, height: 44,
          decoration: BoxDecoration(color: glow.withOpacity(0.15), borderRadius: BorderRadius.circular(10)),
          child: Icon(icon, color: glow, size: 22)),
        const SizedBox(height: 18),
        Text(label, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: kText, letterSpacing: -0.3)),
        const SizedBox(height: 16),
        ...bullets.map((b) => Padding(
              padding: const EdgeInsets.only(bottom: 11),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Padding(padding: const EdgeInsets.only(top: 9), child: Container(width: 12, height: 2, color: glow)),
                const SizedBox(width: 10),
                Expanded(child: Text(b, style: const TextStyle(fontSize: 13.5, color: kSub, height: 1.5))),
              ]),
            )),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: badgeFree ? kGreen.withOpacity(0.15) : Colors.white.withOpacity(0.06),
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: badgeFree ? kGreen.withOpacity(0.3) : Colors.white.withOpacity(0.08))),
          child: Text(badge, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: badgeFree ? kGreen : kSub)),
        ),
      ]),
    );
  }
}

// ── How it works ──────────────────────────────────────────────────────────────
class _HowItWorks extends StatelessWidget {
  const _HowItWorks({super.key});

  @override
  Widget build(BuildContext context) {
    final mobile = kIsMobile(context);
    const steps = [
      ('01', 'Create your account', 'Sign up in under a minute and pick your role. No card, no setup call.'),
      ('02', 'Add your properties', 'Add a property and invite your tenant. Contractors and agents connect automatically.'),
      ('03', 'Run everything from one place', 'Repairs, compliance, documents, messages and payments — all in one dashboard.'),
    ];

    final stepWidgets = steps.map((s) => _Step(n: s.$1, title: s.$2, desc: s.$3)).toList();

    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(vertical: mobile ? 64 : 100),
      decoration: BoxDecoration(
        color: kSurface.withOpacity(0.4),
        border: const Border(top: BorderSide(color: kBorder), bottom: BorderSide(color: kBorder)),
      ),
      child: MaxWidthBox(
        child: Column(children: [
          const SplitHeader(
            eyebrow: 'HOW IT WORKS',
            title: 'Set up in minutes,\nnot weekends.',
            supporting: 'No card, no setup call, nothing to migrate. Add a property, '
                'invite your tenant, and the rest connects itself.'),
          const SizedBox(height: 56),
          if (mobile)
            Column(children: [
              for (var i = 0; i < stepWidgets.length; i++)
                Padding(padding: const EdgeInsets.only(bottom: 32), child: stepWidgets[i]),
            ])
          else
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              for (var i = 0; i < stepWidgets.length; i++) ...[
                if (i > 0) const SizedBox(width: 40),
                Expanded(child: stepWidgets[i]),
              ],
            ]),
        ]),
      ),
    );
  }
}

class _Step extends StatelessWidget {
  final String n, title, desc;
  const _Step({required this.n, required this.title, required this.desc});

  @override
  Widget build(BuildContext context) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(n, style: TextStyle(fontSize: 56, fontWeight: FontWeight.w800, color: kGreen.withOpacity(0.3), letterSpacing: -2, height: 1)),
      const SizedBox(height: 16),
      Container(height: 1, width: 40, color: kBorder),
      const SizedBox(height: 20),
      Text(title, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: kText, letterSpacing: -0.3)),
      const SizedBox(height: 10),
      Text(desc, style: const TextStyle(fontSize: 15, color: kSub, height: 1.6)),
    ]);
  }
}

// (Scenario cards intentionally omitted from the landing page — the
// before/after and manifesto are this page's distinctive beats. Scenarios
// still live on the individual role pages.)

// ── Download band ─────────────────────────────────────────────────────────────
class _DownloadBand extends StatelessWidget {
  const _DownloadBand();

  @override
  Widget build(BuildContext context) {
    final mobile = kIsMobile(context);
    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(vertical: mobile ? 56 : 80),
      decoration: BoxDecoration(
        color: kSurface.withOpacity(0.4),
        border: const Border(top: BorderSide(color: kBorder), bottom: BorderSide(color: kBorder)),
      ),
      child: MaxWidthBox(
        child: Column(children: [
          Container(
            width: 56, height: 56,
            decoration: BoxDecoration(color: kGreen.withOpacity(0.12), borderRadius: BorderRadius.circular(16)),
            child: const Icon(Icons.phone_iphone_rounded, color: kGreen, size: 28)),
          const SizedBox(height: 20),
          Text('Take Abode with you.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: mobile ? 28 : 36, fontWeight: FontWeight.w700, color: kText, letterSpacing: -1.0)),
          const SizedBox(height: 12),
          const Text('Open it on your phone\'s browser today — your whole tenancy in your pocket. Native apps are coming soon.',
              textAlign: TextAlign.center, style: TextStyle(fontSize: 15.5, color: kSub, height: 1.5)),
          const SizedBox(height: 28),
          const Center(child: AppStoreButtons()),
        ]),
      ),
    );
  }
}

// ── Final CTA ─────────────────────────────────────────────────────────────────
class _Cta extends StatelessWidget {
  const _Cta();

  @override
  Widget build(BuildContext context) {
    final mobile = kIsMobile(context);
    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(vertical: mobile ? 72 : 100),
      decoration: const BoxDecoration(
        gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFF0E1A12), kBg]),
      ),
      child: MaxWidthBox(
        child: Column(children: [
          Text('Your properties deserve\nbetter than a group chat.',
              textAlign: TextAlign.center,
              style: TextStyle(
                  fontSize: mobile ? 32 : 48, fontWeight: FontWeight.w700, color: kText, letterSpacing: -1.5, height: 1.1)),
          const SizedBox(height: 18),
          const Text(
            'Join the landlords, tenants and contractors already running\ntheir rentals the calm way. Free to start — no card required.',
            textAlign: TextAlign.center, style: TextStyle(fontSize: 17, color: kSub, height: 1.5)),
          const SizedBox(height: 32),
          CtaButton(label: 'Get started free', onTap: () => context.go(AppRoutes.auth)),
          const SizedBox(height: 16),
          const Text('Free forever for tenants · First property free, then from £3.50/mo each · Cancel any time',
              textAlign: TextAlign.center, style: TextStyle(fontSize: 13, color: kMuted)),
        ]),
      ),
    );
  }
}
