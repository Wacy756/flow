import 'package:flow_app/core/widgets/adaptive_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

import '../models/tenancy.dart';
import '../../../core/theme/app_colors.dart';
import 'package:flow_app/core/widgets/abode_toast.dart';

// ─── Entry point ──────────────────────────────────────────────────────────────
void showDepositDisputeSheet(BuildContext context, {required Tenancy tenancy}) {
  showAdaptiveSheet(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (_) => _DepositDisputeSheet(tenancy: tenancy),
  );
}

// ─── Palette (neutral dark) ────────────────────────────────────────────────────

const _teal    = Color(0xFF14B8A6);
const _green   = Color(0xFF22C55E);
const _amber   = Color(0xFFFBBF24);
const _red     = Color(0xFFEF4444);
const _blue    = Color(0xFF3B82F6);

// ─── Sheet ────────────────────────────────────────────────────────────────────
class _DepositDisputeSheet extends StatefulWidget {
  final Tenancy tenancy;
  const _DepositDisputeSheet({required this.tenancy});
  @override State<_DepositDisputeSheet> createState() => _DepositDisputeSheetState();
}
class _DepositDisputeSheetState extends State<_DepositDisputeSheet> {
  AbodePalette get p => AbodePalette.of(context);

  int _step = 0;

  static const _steps = [
    'Overview',
    'Evidence Checklist',
    'Dispute Process',
    'Templates',
  ];

  @override
  Widget build(BuildContext context) {
    final p = AbodePalette.of(context);    return DraggableScrollableSheet(
      initialChildSize: 0.92,
      minChildSize: 0.5,
      maxChildSize: 0.95,
      builder: (_, scrollCtrl) => Container(
        decoration:  BoxDecoration(
          color: p.bg,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
        child: Column(children: [

          // Header
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(children: [
              Container(
                width: 40, height: 40,
                decoration: BoxDecoration(color: _amber.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(10)),
                child: const Icon(Icons.account_balance_outlined, color: _amber, size: 20)),
              const SizedBox(width: 12),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Deposit Dispute Helper', style: TextStyle(color: p.text, fontSize: 16, fontWeight: FontWeight.w700)),
                if (widget.tenancy.depositScheme != null)
                  Text('Scheme: ${widget.tenancy.depositScheme}',
                    style: TextStyle(color: p.sub, fontSize: 12)),
              ])),
              GestureDetector(
                onTap: () => Navigator.pop(context),
                child: Container(
                  width: 30, height: 30,
                  decoration: BoxDecoration(color: p.surface, borderRadius: BorderRadius.circular(8)),
                  child: Icon(Icons.close, color: p.sub, size: 16))),
            ]),
          ),
          const SizedBox(height: 16),

          // Tab bar
          SizedBox(
            height: 36,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 20),
              itemCount: _steps.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (_, i) => GestureDetector(
                onTap: () => setState(() => _step = i),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 150),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                  decoration: BoxDecoration(
                    color: _step == i ? _amber.withValues(alpha: 0.15) : p.surface,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: _step == i ? _amber.withValues(alpha: 0.35) : p.border)),
                  child: Text(_steps[i], style: TextStyle(
                    color: _step == i ? _amber : p.sub,
                    fontSize: 12, fontWeight: FontWeight.w600))),
              ),
            ),
          ),
          const SizedBox(height: 4),

          Expanded(child: SingleChildScrollView(
            controller: scrollCtrl,
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 40),
            child: _buildStep(),
          )),
        ]),
      ),
    );
  }

  Widget _buildStep() {
    switch (_step) {
      case 0: return _buildOverview();
      case 1: return _buildEvidenceChecklist();
      case 2: return _buildDisputeProcess();
      case 3: return _buildTemplates();
      default: return const SizedBox.shrink();
    }
  }

  // ─── Overview ───────────────────────────────────────────────────────────────
  Widget _buildOverview() {
    // Pence, not rounded pounds — this screen is used to build a case about an
    // exact sum, and £2,307.69 rendering as "£2,308" undermines it.
    final fmt = NumberFormat.currency(symbol: '£', decimalDigits: 2);
    final deposit   = widget.tenancy.depositAmount;
    final scheme    = widget.tenancy.depositScheme;
    final ref       = widget.tenancy.depositRef;
    final protected = widget.tenancy.depositProtected;

    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      // Deposit summary card
      Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(color: p.surface, borderRadius: BorderRadius.circular(16), border: Border.all(color: p.border)),
        child: Column(children: [
          Row(children: [
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Deposit held', style: TextStyle(color: p.sub, fontSize: 12)),
              Text(deposit != null ? fmt.format(deposit) : 'Unknown',
                style: TextStyle(color: p.text, fontSize: 26, fontWeight: FontWeight.w800, letterSpacing: -0.5)),
            ])),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: (protected ? _green : _amber).withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(10)),
              child: Column(children: [
                Icon(protected ? Icons.verified_outlined : Icons.error_outline,
                    color: protected ? _green : _amber, size: 16),
                const SizedBox(height: 2),
                Text(protected ? 'Protected' : 'Not protected',
                    style: TextStyle(
                        color: protected ? _green : _amber,
                        fontSize: 10, fontWeight: FontWeight.w700)),
              ])),
          ]),

          // An unprotected deposit is the single most valuable thing a tenant
          // can know here, so say what it means rather than just flagging it.
          if (!protected) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: _amber.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: _amber.withValues(alpha: 0.25)),
              ),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Icon(Icons.gavel_outlined, size: 15, color: _amber),
                const SizedBox(width: 10),
                Expanded(child: Text(
                  scheme != null
                      ? 'Your landlord has recorded $scheme as the intended scheme, '
                        'but no registration reference has been provided — so this '
                        'deposit is not yet evidenced as protected. Ask them for the '
                        'scheme reference and the Prescribed Information.'
                      : 'No deposit protection has been recorded. Deposits for assured '
                        'shorthold tenancies must be placed in a government-approved '
                        'scheme, and you should receive the Prescribed Information.',
                  style: TextStyle(color: p.sub, fontSize: 12.5, height: 1.45),
                )),
              ]),
            ),
          ],

          if (scheme != null || ref != null) ...[
            const SizedBox(height: 12),
            Divider(color: p.border, height: 1),
            const SizedBox(height: 12),
            if (scheme != null) Row(children: [
              Icon(Icons.shield_outlined, size: 14, color: p.sub), SizedBox(width: 8),
              Text(scheme, style: TextStyle(color: p.sub, fontSize: 13)),
            ]),
            if (ref != null) ...[
              const SizedBox(height: 6),
              Row(children: [
                Icon(Icons.tag, size: 14, color: p.muted), SizedBox(width: 8),
                Text(ref, style: TextStyle(color: p.muted, fontSize: 12)),
              ]),
            ],
          ],
        ]),
      ),
      const SizedBox(height: 20),

      // When to dispute
      Text('When can I dispute?', style: TextStyle(color: p.text, fontSize: 15, fontWeight: FontWeight.w700)),
      const SizedBox(height: 10),
      // Abode knows the end date, so use it rather than saying "your tenancy
      // end date" at a tenant who then has to go and look it up.
      _InfoCard(
        icon: Icons.info_outline,
        color: _blue,
        text: () {
          final end = widget.tenancy.endDate;
          if (end == null) {
            return 'You generally have 3 months from your tenancy end date to raise a '
                   'dispute with the deposit scheme. Once you raise it, an independent '
                   'adjudicator will review both sides.';
          }
          const m = ['Jan','Feb','Mar','Apr','May','Jun',
                     'Jul','Aug','Sep','Oct','Nov','Dec'];
          final d = DateTime(end.year, end.month + 3, end.day);
          return 'Your tenancy ends ${end.day} ${m[end.month - 1]} ${end.year}, so you '
                 'generally have until about ${d.day} ${m[d.month - 1]} ${d.year} to raise '
                 'a dispute with the scheme. Once you raise it, an independent adjudicator '
                 'reviews both sides. Confirm exact deadlines with your scheme.';
        }()),
      const SizedBox(height: 10),
      _InfoCard(
        icon: Icons.gavel_outlined,
        color: _amber,
        text: 'Landlords can only deduct for: unpaid rent, damage beyond fair wear and tear, '
              'cleaning if property left dirtier than it started, and costs agreed in your tenancy agreement.'),
      const SizedBox(height: 10),
      _InfoCard(
        icon: Icons.check_circle_outline,
        color: _green,
        text: '"Fair wear and tear" means normal use over time — minor scuffs, faded carpets, and worn fixtures cannot be charged to you.'),
      const SizedBox(height: 20),

      // Quick actions
      Text('Quick Actions', style: TextStyle(color: p.text, fontSize: 15, fontWeight: FontWeight.w700)),
      const SizedBox(height: 10),
      _ActionCard(
        icon: Icons.list_alt_outlined, label: 'Build evidence checklist',
        subtitle: 'See what to gather before raising a dispute',
        color: _teal, onTap: () => setState(() => _step = 1)),
      const SizedBox(height: 8),
      _ActionCard(
        icon: Icons.route_outlined, label: 'See step-by-step process',
        subtitle: 'How to formally raise a dispute',
        color: _blue, onTap: () => setState(() => _step = 2)),
      const SizedBox(height: 8),
      _ActionCard(
        icon: Icons.edit_note_outlined, label: 'Use a letter template',
        subtitle: 'Draft your dispute communication',
        color: _amber, onTap: () => setState(() => _step = 3)),
    ]);
  }

  // ─── Evidence checklist ─────────────────────────────────────────────────────
  Widget _buildEvidenceChecklist() {
    const items = [
      (icon: Icons.camera_alt_outlined, label: 'Check-in photos', detail: 'Date-stamped photos taken at move-in showing property condition'),
      (icon: Icons.camera_alt_outlined, label: 'Check-out photos', detail: 'Photos taken at move-out from the same angles for comparison'),
      (icon: Icons.description_outlined, label: 'Inventory / check-in report', detail: 'Signed copy of the original check-in report'),
      (icon: Icons.receipt_long_outlined, label: 'Tenancy agreement', detail: 'Your signed contract showing your obligations'),
      (icon: Icons.payments_outlined, label: 'Rent payment records', detail: 'Bank statements or receipts showing rent paid on time'),
      (icon: Icons.email_outlined, label: 'Communications', detail: 'Emails, texts, or messages about property condition or maintenance'),
      (icon: Icons.receipt_outlined, label: 'Repair receipts (if applicable)', detail: 'Proof you arranged or paid for any repairs'),
      (icon: Icons.person_outline, label: 'Witness statements', detail: 'Statements from anyone who can confirm property condition'),
    ];

    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('Evidence to Gather', style: TextStyle(color: p.text, fontSize: 15, fontWeight: FontWeight.w700)),
      const SizedBox(height: 4),
       Text('Collect as much of this as possible before raising your dispute.',
        style: TextStyle(color: p.sub, fontSize: 13, height: 1.4)),
      const SizedBox(height: 16),
      ...items.map((item) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(color: p.surface, borderRadius: BorderRadius.circular(12), border: Border.all(color: p.border)),
          child: Row(children: [
            Container(
              width: 36, height: 36,
              decoration: BoxDecoration(color: _teal.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(9)),
              child: Icon(item.icon, color: _teal, size: 18)),
            const SizedBox(width: 12),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(item.label, style: TextStyle(color: p.text, fontSize: 13, fontWeight: FontWeight.w600)),
              const SizedBox(height: 2),
              Text(item.detail, style: TextStyle(color: p.sub, fontSize: 11, height: 1.4)),
            ])),
          ]),
        ),
      )),
      const SizedBox(height: 16),
      _InfoCard(
        icon: Icons.lightbulb_outline,
        color: _amber,
        text: 'Tip: The more evidence you have, the stronger your case. '
              'An adjudicator will typically split disputes unless one party clearly has stronger evidence.'),
    ]);
  }

  // ─── Dispute process ────────────────────────────────────────────────────────
  Widget _buildDisputeProcess() {
    const steps = [
      (step: '1', title: 'Attempt to resolve directly',
        detail: 'Contact your landlord or agent in writing (email preferred) stating clearly what deductions you disagree with and why.'),
      (step: '2', title: 'Raise with the scheme',
        detail: 'If not resolved within 14 days, log into your deposit scheme\'s website (TDS, DPS, or mydeposits) and raise a formal dispute.'),
      (step: '3', title: 'Submit your evidence',
        detail: 'Upload all your evidence to the scheme\'s portal. Both parties typically have 14 days to respond.'),
      (step: '4', title: 'Adjudication',
        detail: 'An independent adjudicator reviews both sides and makes a legally binding decision, usually within 28 days.'),
      (step: '5', title: 'Funds released',
        detail: 'The scheme releases the deposit according to the adjudicator\'s decision. This cannot be appealed (though court remains an option).'),
    ];

    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('How to Raise a Dispute', style: TextStyle(color: p.text, fontSize: 15, fontWeight: FontWeight.w700)),
      const SizedBox(height: 4),
       Text('The process is free and you don\'t need a lawyer.',
        style: TextStyle(color: p.sub, fontSize: 13)),
      const SizedBox(height: 16),
      ...steps.asMap().entries.map((e) {
        final i = e.key;
        final s = e.value;
        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Column(children: [
              Container(
                width: 30, height: 30,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(colors: [Color(0xFF38BDF8), Color(0xFF0284C7)]),
                  borderRadius: BorderRadius.circular(15)),
                child: Center(child: Text(s.step,
                  style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w800)))),
              if (i < steps.length - 1) Container(
                width: 2, height: 30,
                color: p.border),
            ]),
            const SizedBox(width: 14),
            Expanded(child: Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(s.title, style: TextStyle(color: p.text, fontSize: 14, fontWeight: FontWeight.w700)),
                const SizedBox(height: 4),
                Text(s.detail, style: TextStyle(color: p.sub, fontSize: 13, height: 1.4)),
                const SizedBox(height: 8),
              ]),
            )),
          ]),
        );
      }),

      const SizedBox(height: 8),
      // Scheme links
      Text('Scheme Contact Details', style: TextStyle(color: p.text, fontSize: 15, fontWeight: FontWeight.w700)),
      const SizedBox(height: 10),
      ...['TDS (Tenancy Deposit Scheme)', 'DPS (Deposit Protection Service)', 'mydeposits'].map((s) =>
        Padding(padding: const EdgeInsets.only(bottom: 8),
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: p.surface, borderRadius: BorderRadius.circular(12), border: Border.all(color: p.border)),
            child: Row(children: [
              Icon(Icons.account_balance_outlined, color: p.sub, size: 16),
              const SizedBox(width: 10),
              Expanded(child: Text(s, style: TextStyle(color: p.text, fontSize: 13, fontWeight: FontWeight.w500))),
              Icon(Icons.open_in_new, color: p.muted, size: 14),
            ]),
          ))),
    ]);
  }

  // ─── Templates ──────────────────────────────────────────────────────────────
  Widget _buildTemplates() {    final scheme = widget.tenancy.depositScheme ?? '[Scheme name]';
    final ref    = widget.tenancy.depositRef ?? '[Reference number]';
    final addr   = widget.tenancy.addressOneLiner;

    final template = '''Dear [Landlord/Agent name],

I am writing regarding the proposed deductions from my deposit for $addr.

Deposit scheme: $scheme
Reference: $ref

I dispute the following deductions:
• [Describe each deduction you dispute]

My reasons are:
• [Explain why each deduction is unreasonable]
• [Reference the check-in report / photos / fair wear and tear]

I am happy to discuss this further and reach an amicable resolution. If we cannot agree within 14 days, I will formally raise a dispute through $scheme.

Yours sincerely,
[Your name]
[Date]''';

    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('Letter Templates', style: TextStyle(color: p.text, fontSize: 15, fontWeight: FontWeight.w700)),
      const SizedBox(height: 4),
       Text('Copy and personalise these templates.',
        style: TextStyle(color: p.sub, fontSize: 13)),
      const SizedBox(height: 16),

      Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(color: p.surface, borderRadius: BorderRadius.circular(14), border: Border.all(color: p.border)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            const Icon(Icons.email_outlined, size: 16, color: _amber),
            const SizedBox(width: 8),
            Text('Dispute letter to landlord', style: TextStyle(color: p.text, fontSize: 14, fontWeight: FontWeight.w700)),
            const Spacer(),
            GestureDetector(
              onTap: () {
                Clipboard.setData(ClipboardData(text: template));
                HapticFeedback.lightImpact();
                showAbodeToast(context, 'Letter template copied');
              },
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(color: _amber.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(8)),
                child: const Row(mainAxisSize: MainAxisSize.min, children: [
                  Icon(Icons.copy_outlined, color: _amber, size: 13),
                  SizedBox(width: 4),
                  Text('Copy', style: TextStyle(color: _amber, fontSize: 12, fontWeight: FontWeight.w600)),
                ])),
            ),
          ]),
          const SizedBox(height: 12),
          SelectableText(template,
            style: TextStyle(color: p.sub, fontSize: 12, height: 1.6, fontFamily: 'monospace')),
        ]),
      ),
      const SizedBox(height: 20),
      _InfoCard(
        icon: Icons.info_outline, color: _blue,
        text: 'Replace all items in [brackets] before sending. '
              'Keep a copy of all correspondence — you\'ll need it as evidence if the dispute escalates.'),
    ]);
  }
}

// ─── Shared widgets ───────────────────────────────────────────────────────────
class _InfoCard extends StatelessWidget {
  final IconData icon; final Color color; final String text;
  const _InfoCard({required this.icon, required this.color, required this.text});
  @override
  Widget build(BuildContext context) {
    final p = AbodePalette.of(context);
    return Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: color.withValues(alpha: 0.07),
      borderRadius: BorderRadius.circular(10),
      border: Border.all(color: color.withValues(alpha: 0.2))),
    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Padding(padding: const EdgeInsets.only(top: 1),
        child: Icon(icon, color: color, size: 15)),
      const SizedBox(width: 10),
      Expanded(child: Text(text,
        style: TextStyle(color: p.sub, fontSize: 12, height: 1.5))),
    ]),
  );
  }
}

class _ActionCard extends StatelessWidget {
  final IconData icon; final String label, subtitle; final Color color; final VoidCallback onTap;
  const _ActionCard({required this.icon, required this.label, required this.subtitle, required this.color, required this.onTap});
  @override
  Widget build(BuildContext context) {
    final p = AbodePalette.of(context);
    return GestureDetector(
    onTap: onTap,
    child: Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: p.surface, borderRadius: BorderRadius.circular(12), border: Border.all(color: p.border)),
      child: Row(children: [
        Container(width: 36, height: 36,
          decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(9)),
          child: Icon(icon, color: color, size: 18)),
        const SizedBox(width: 12),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label, style: TextStyle(color: p.text, fontSize: 14, fontWeight: FontWeight.w600)),
          Text(subtitle, style: TextStyle(color: p.sub, fontSize: 12)),
        ])),
        Icon(Icons.arrow_forward_ios_rounded, color: color.withValues(alpha: 0.5), size: 14),
      ]),
    ),
  );
  }
}