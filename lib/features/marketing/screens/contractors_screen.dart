import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/app_router.dart';
import '../../dashboard/models/payment_state.dart';
import '../widgets/marketing_kit.dart';

const _accent = kAmber; // contractor accent

class ContractorsScreen extends StatelessWidget {
  const ContractorsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return MarketingPage(
      sections: const [
        _Hero(),
        _JobsRow(),
        _PaidRow(),
        _MoneyBand(),
        _ReputationRow(),
        _PipelineBand(),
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
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            const Icon(Icons.construction_rounded, size: 13, color: _accent),
            const SizedBox(width: 7),
            const Text('Contractors',
                style: TextStyle(fontSize: 13, color: _accent, fontWeight: FontWeight.w600, letterSpacing: -0.1)),
          ]),
        ),
        const SizedBox(height: 28),
        // Abode does not pay contractors — landlords do, directly. The promise
        // here is a clear record of what was agreed and what was paid, not a
        // payment rail we do not have.
        Text(
          'Work that finds you.\nInvoices nobody can ignore.',
          textAlign: mobile ? TextAlign.center : TextAlign.start,
          style: TextStyle(
            fontSize: mobile ? 40 : 54,
            fontWeight: FontWeight.w700,
            color: kText,
            letterSpacing: -1.8,
            height: 1.07,
          ),
        ),
        const SizedBox(height: 20),
        Text(
          'Abode sends you jobs in your trade and your area, and keeps the quote, '
          'the work and the payment record in one place. The landlord pays you '
          'directly — we hold the dated proof of what they approved and what '
          'they paid. No lead fees.',
          textAlign: mobile ? TextAlign.center : TextAlign.start,
          style: const TextStyle(fontSize: 17, color: kSub, height: 1.55),
        ),
        const SizedBox(height: 32),
        Wrap(
          spacing: 14,
          runSpacing: 12,
          alignment: mobile ? WrapAlignment.center : WrapAlignment.start,
          children: [
            CtaButton(label: 'Start taking jobs', onTap: () => context.go('${AppRoutes.auth}?role=contractor')),
            CtaButton(label: 'See pricing', filled: false, trailingIcon: Icons.arrow_forward, onTap: () => context.go(AppRoutes.pricing)),
          ],
        ),
        const SizedBox(height: 18),
        Text(
          kPlatformFeeLive
              ? '4% per completed job · No subscription · Paid direct by the landlord'
              : 'No fees during beta · No subscription · Paid direct by the landlord',
            style: TextStyle(fontSize: 13, color: kMuted)),
      ],
    );

    final visual = ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 420),
      child: const EarningsCardMock(),
    );

    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        gradient: RadialGradient(
          center: Alignment(0.4, -0.5),
          radius: 1.1,
          colors: [Color(0x14F59E0B), Colors.transparent],
        ),
      ),
      padding: EdgeInsets.fromLTRB(0, mobile ? 60 : 96, 0, mobile ? 60 : 96),
      child: MaxWidthBox(
        child: mobile
            ? Column(children: [copy, const SizedBox(height: 48), visual])
            : Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(flex: 6, child: copy),
                  const SizedBox(width: 56),
                  Expanded(flex: 5, child: Center(child: visual)),
                ],
              ),
      ),
    );
  }
}

// ── Jobs reach you ────────────────────────────────────────────────────────────
class _JobsRow extends StatelessWidget {
  const _JobsRow();

  @override
  Widget build(BuildContext context) {
    return RevealOnScroll(
      child: FeatureRow(
        accent: _accent,
        eyebrow: 'JOBS THAT FIT',
        title: 'Only the jobs you actually want.',
        body: 'Set your trade and the postcodes you cover. Abode matches you to '
            'maintenance jobs from landlords and agents nearby — so you stop '
            'scrolling job boards and start quoting work that suits you.',
        points: const [
          'Matched by trade and service area — no irrelevant leads',
          'See the property, the issue and photos before you quote',
          'Accept, decline or ask a question in a tap',
        ],
        visual: Column(children: const [
          ProductRowMock(
            icon: Icons.water_drop_outlined, iconColor: kBlue,
            title: 'Leaking tap — 14 Mossley Rd, LS6',
            subtitle: 'Plumbing · 1.2 miles away',
            statusLabel: 'New', statusColor: kAmber,
          ),
          SizedBox(height: 10),
          ProductRowMock(
            icon: Icons.bolt_outlined, iconColor: kAmber,
            title: 'Consumer unit replacement — Flat 2B',
            subtitle: 'Electrical · 3.0 miles away',
            statusLabel: 'New', statusColor: kAmber,
          ),
          SizedBox(height: 10),
          ProductRowMock(
            icon: Icons.local_fire_department_outlined, iconColor: kOrange,
            title: 'Boiler service — 8 Carter Street',
            subtitle: 'Gas · 2.1 miles away',
            statusLabel: 'Quoted', statusColor: kPurple,
          ),
        ]),
      ),
    );
  }
}

// ── Get paid ──────────────────────────────────────────────────────────────────
class _PaidRow extends StatelessWidget {
  const _PaidRow();

  @override
  Widget build(BuildContext context) {
    return RevealOnScroll(
      child: FeatureRow(
        accent: _accent,
        flip: true,
        eyebrow: 'GET PAID',
        title: 'Quote, invoice and chase nothing — in one thread.',
        body: 'No more “did you get my invoice?” Submit your quote in the app, '
            'do the work, mark it complete. The landlord approves the amount and '
            'pays you directly — Abode keeps the record of what was approved and '
            'what has been paid, so nobody argues about where things stand.',
        points: const [
          'Submit quotes and invoices without leaving the job',
          'A dated record of what the landlord approved, and what they paid',
          'Every message and photo kept against the job, for disputes',
        ],
        visual: Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: kCard,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: kBorder),
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              const Text('Boiler service — 8 Carter Street',
                  style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700, color: kText)),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                decoration: BoxDecoration(color: kGreen.withOpacity(0.12), borderRadius: BorderRadius.circular(20)),
                child: const Text('Paid', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: kGreen)),
              ),
            ]),
            const SizedBox(height: 16),
            const _PayStep(icon: Icons.request_quote_outlined, color: kBlue, label: 'Quote submitted', detail: '£140 · accepted by landlord', done: true),
            const _PayStep(icon: Icons.build_outlined, color: kOrange, label: 'Work completed', detail: 'Marked done · photos attached', done: true),
            _PayStep(
              icon: Icons.account_balance_wallet_outlined, color: kGreen,
              label: 'Landlord paid you direct',
              detail: kPlatformFeeLive
                  ? 'You keep £134.40 · 4% fee £5.60'
                  : 'You keep £140.00 · no fee during beta',
              done: true, last: true),
          ]),
        ),
      ),
    );
  }
}

class _PayStep extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String label, detail;
  final bool done, last;
  const _PayStep({
    required this.icon,
    required this.color,
    required this.label,
    required this.detail,
    this.done = false,
    this.last = false,
  });

  @override
  Widget build(BuildContext context) {
    return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Column(children: [
        Container(
          width: 34, height: 34,
          decoration: BoxDecoration(color: color.withOpacity(0.14), borderRadius: BorderRadius.circular(9)),
          child: Icon(icon, color: color, size: 17),
        ),
        if (!last) Container(width: 2, height: 26, margin: const EdgeInsets.symmetric(vertical: 4), color: kBorder),
      ]),
      const SizedBox(width: 13),
      Expanded(
        child: Padding(
          padding: EdgeInsets.only(bottom: last ? 0 : 18, top: 6),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Text(label, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: kText)),
              if (done) ...[
                const SizedBox(width: 7),
                const Icon(Icons.check_circle, size: 14, color: kGreen),
              ],
            ]),
            const SizedBox(height: 2),
            Text(detail, style: const TextStyle(fontSize: 12.5, color: kSub)),
          ]),
        ),
      ),
    ]);
  }
}

// ── Money band ────────────────────────────────────────────────────────────────
class _MoneyBand extends StatelessWidget {
  const _MoneyBand();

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
          const Eyebrow('STRAIGHT TALK ON MONEY', color: _accent),
          const SizedBox(height: 16),
          Text(
            kPlatformFeeLive
                ? 'You keep 96%. That’s the whole deal.'
                : 'You keep 100% during beta.',
            textAlign: TextAlign.center,
            style: TextStyle(
                fontSize: mobile ? 32 : 42, fontWeight: FontWeight.w700, color: kText, letterSpacing: -1.2, height: 1.1),
          ),
          const SizedBox(height: 40),
          Wrap(
            spacing: 16,
            runSpacing: 16,
            alignment: WrapAlignment.center,
            children: kPlatformFeeLive
                ? [
                    _MoneyTile(big: '96%', label: 'You keep', detail: 'of every completed job', accent: kGreen, mobile: mobile),
                    _MoneyTile(big: '4%', label: 'Platform fee', detail: 'only on completed work', accent: _accent, mobile: mobile),
                    _MoneyTile(big: '£0', label: 'To join', detail: 'no subscription, no lead fees', accent: kText, mobile: mobile),
                  ]
                : [
                    _MoneyTile(big: '100%', label: 'You keep', detail: 'during beta — no fee taken', accent: kGreen, mobile: mobile),
                    _MoneyTile(big: '4%', label: 'Fee lands', detail: 'when in-app payment launches', accent: _accent, mobile: mobile),
                    _MoneyTile(big: '£0', label: 'To join', detail: 'no subscription, no lead fees', accent: kText, mobile: mobile),
                  ],
          ),
          const SizedBox(height: 28),
          Text(
            kPlatformFeeLive
                ? 'No monthly subscription. No charge per lead. No listing fees. '
                  'You’re charged a flat 4% only when a job is completed and paid.'
                : 'No monthly subscription. No charge per lead. No listing fees. '
                  'During beta there’s no platform fee at all — the 4% starts '
                  'once in-app payment launches, taken automatically, never '
                  'billed separately.',
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 14.5, color: kSub, height: 1.6),
          ),
        ]),
      ),
    );
  }
}

class _MoneyTile extends StatelessWidget {
  final String big, label, detail;
  final Color accent;
  final bool mobile;
  const _MoneyTile({required this.big, required this.label, required this.detail, required this.accent, required this.mobile});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: mobile ? double.infinity : 300,
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(color: kCard, borderRadius: BorderRadius.circular(16), border: Border.all(color: kBorder)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(big,
            style: TextStyle(fontSize: 52, fontWeight: FontWeight.w800, color: accent, letterSpacing: -2.5, height: 1)),
        const SizedBox(height: 8),
        Text(label, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: kText)),
        const SizedBox(height: 3),
        Text(detail, style: const TextStyle(fontSize: 13.5, color: kSub)),
      ]),
    );
  }
}

// ── Reputation ────────────────────────────────────────────────────────────────
class _ReputationRow extends StatelessWidget {
  const _ReputationRow();

  @override
  Widget build(BuildContext context) {
    return RevealOnScroll(
      child: FeatureRow(
        accent: _accent,
        eyebrow: 'BUILD YOUR NAME',
        title: 'Every good job wins you the next one.',
        body: 'Landlords and agents rate your work after each job. Build a '
            'verified track record and a star rating that puts you at the front '
            'of the queue — backed by your certifications on file.',
        points: const [
          'Verified ratings from real, completed jobs',
          'Gas Safe, NICEIC and insurance certs shown as trust badges',
          'A higher rating means more jobs sent your way',
        ],
        visual: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(color: kCard, borderRadius: BorderRadius.circular(16), border: Border.all(color: kBorder)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Container(
                width: 46, height: 46,
                decoration: BoxDecoration(color: _accent.withOpacity(0.15), borderRadius: BorderRadius.circular(13)),
                child: const Center(
                    child: Text('TM', style: TextStyle(color: _accent, fontSize: 16, fontWeight: FontWeight.w800))),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: const [
                  Text('Tom — Plumbing & Heating',
                      style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: kText)),
                  SizedBox(height: 3),
                  Text('Leeds · 38 jobs completed', style: TextStyle(fontSize: 12.5, color: kSub)),
                ]),
              ),
              Row(children: const [
                Icon(Icons.star_rounded, size: 17, color: Color(0xFFFBBF24)),
                SizedBox(width: 3),
                Text('4.9', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: kText)),
              ]),
            ]),
            const SizedBox(height: 16),
            Wrap(spacing: 8, runSpacing: 8, children: const [
              _Badge('VERIFIED', kGreen, Icons.verified_rounded),
              _Badge('GAS SAFE', kOrange, null),
              _Badge('INSURED', kBlue, Icons.shield_outlined),
            ]),
          ]),
        ),
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  final String label;
  final Color color;
  final IconData? icon;
  const _Badge(this.label, this.color, this.icon);

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
        decoration: BoxDecoration(
          color: color.withOpacity(0.14),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: color.withOpacity(0.3)),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          if (icon != null) ...[Icon(icon, size: 11, color: color), const SizedBox(width: 4)],
          Text(label, style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: color, letterSpacing: 0.5)),
        ]),
      );
}

// ── Pipeline band ───────────────────────────────────────────────────────────
class _PipelineBand extends StatelessWidget {
  const _PipelineBand();

  @override
  Widget build(BuildContext context) {
    final mobile = kIsMobile(context);
    return Padding(
      padding: EdgeInsets.symmetric(vertical: mobile ? 44 : 72),
      child: MaxWidthBox(
        maxWidth: 760,
        child: RevealOnScroll(
          child: Column(children: [
            const Eyebrow('HOW A JOB FLOWS', color: _accent),
            const SizedBox(height: 16),
            Text('From request to paid — one clear track.',
                textAlign: TextAlign.center,
                style: TextStyle(
                    fontSize: mobile ? 28 : 36, fontWeight: FontWeight.w700, color: kText, letterSpacing: -1.0, height: 1.1)),
            const SizedBox(height: 12),
            const Text('You always know exactly where every job stands.',
                textAlign: TextAlign.center, style: TextStyle(fontSize: 15, color: kSub)),
            const SizedBox(height: 32),
            const JobPipelineMock(),
          ]),
        ),
      ),
    );
  }
}

// ── Scenarios (replaces testimonials) ─────────────────────────────────────────
class _Scenarios extends StatelessWidget {
  const _Scenarios();

  @override
  Widget build(BuildContext context) {
    final mobile = kIsMobile(context);
    final cards = [
      const ScenarioCard(
        icon: Icons.plumbing_outlined, accent: kBlue,
        who: 'A plumber covering three postcodes',
        scenario: 'Used to find work through a letting agent who paid late and '
            'haggled every invoice.',
        outcome: 'Now picks up nearby jobs in-app, with a dated record of every '
            'approval — no more month-end chasing.',
      ),
      const ScenarioCard(
        icon: Icons.electrical_services_outlined, accent: kAmber,
        who: 'A NICEIC electrician going solo',
        scenario: 'Starting out with no reputation and no steady stream of work.',
        outcome: 'Built a 4.9 rating over 30 jobs — and now gets matched to electrical '
            'work first in their area.',
      ),
      ScenarioCard(
        icon: Icons.handyman_outlined, accent: kGreen,
        who: 'A small maintenance firm',
        scenario: 'Two engineers, jobs and quotes scattered across texts and a notebook.',
        outcome: kPlatformFeeLive
            ? 'Runs every job, quote and payment from one pipeline — and keeps 96% '
              'of what they bill.'
            : 'Runs every job, quote and payment from one pipeline — and keeps '
              'every pound they bill during beta.',
      ),
    ];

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
            eyebrow: 'WHO IT’S FOR',
            title: 'Built for the people\ndoing the work.',
            supporting: 'Sole traders and small firms who’d rather be on the tools than chasing leads and invoices.'),
          const SizedBox(height: 48),
          if (mobile)
            Column(
              children: [
                for (final c in cards) Padding(padding: const EdgeInsets.only(bottom: 16), child: c),
              ],
            )
          else
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (var i = 0; i < cards.length; i++) ...[
                  if (i > 0) const SizedBox(width: 16),
                  Expanded(child: cards[i]),
                ],
              ],
            ),
        ]),
      ),
    );
  }
}

// ── CTA band ──────────────────────────────────────────────────────────────────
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
        gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFF1A1206), kBg]),
      ),
      child: MaxWidthBox(
        child: Column(children: [
          Text('Stop chasing work and invoices.',
              textAlign: TextAlign.center,
              style: TextStyle(
                  fontSize: mobile ? 32 : 46, fontWeight: FontWeight.w700, color: kText, letterSpacing: -1.5, height: 1.1)),
          const SizedBox(height: 18),
          const Text('Set your trade, set your area, and let the right jobs come to you.',
              textAlign: TextAlign.center, style: TextStyle(fontSize: 17, color: kSub)),
          const SizedBox(height: 32),
          CtaButton(label: 'Start taking jobs', onTap: () => context.go('${AppRoutes.auth}?role=contractor')),
          const SizedBox(height: 16),
          Text(
              kPlatformFeeLive
                  ? '4% per completed job · No subscription · Cancel any time'
                  : 'No fees during beta · No subscription · Cancel any time',
              textAlign: TextAlign.center, style: const TextStyle(fontSize: 13, color: kMuted)),
        ]),
      ),
    );
  }
}
