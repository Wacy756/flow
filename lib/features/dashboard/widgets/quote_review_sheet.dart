import 'package:flow_app/core/widgets/adaptive_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../models/incident.dart';
import '../providers/dashboard_providers.dart';

void showQuoteReviewSheet(
  BuildContext context, {
  required Incident incident,
}) {
  showAdaptiveSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _QuoteReviewSheet(incident: incident),
  );
}

class _QuoteReviewSheet extends ConsumerStatefulWidget {
  final Incident incident;
  const _QuoteReviewSheet({required this.incident});

  @override
  ConsumerState<_QuoteReviewSheet> createState() => _QuoteReviewSheetState();
}

class _QuoteReviewSheetState extends ConsumerState<_QuoteReviewSheet> {
  bool _confirming = false; // true = showing decline confirmation

  @override
  Widget build(BuildContext context) {
    final p       = AbodePalette.of(context);
    final state   = ref.watch(incidentActionsProvider);
    final amount  = widget.incident.quoteAmount;
    final fee     = amount != null ? amount * 0.045 : null;
    final payout  = amount != null && fee != null ? amount - fee : null;
    final isEstimate = widget.incident.isTimeBased;

    final contractorName  = widget.incident.contractorName ?? 'Contractor';
    final contractorPhone = widget.incident.contractorPhone;

    return DraggableScrollableSheet(
      initialChildSize: 0.65,
      minChildSize: 0.4,
      maxChildSize: 0.9,
      expand: false,
      builder: (_, scrollCtrl) => Container(
        decoration: BoxDecoration(
          color: p.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(children: [

          // ── Header ─────────────────────────────────────────────────────
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
            child: Row(children: [
              Container(
                width: 40, height: 40,
                decoration: BoxDecoration(
                  color: p.purple.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(Icons.request_quote_outlined,
                    color: p.purple, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Quote Received',
                      style: TextStyle(color: p.text, fontSize: 17,
                          fontWeight: FontWeight.w700)),
                  Text(widget.incident.title,
                      style: TextStyle(color: p.sub, fontSize: 12),
                      maxLines: 1, overflow: TextOverflow.ellipsis),
                ],
              )),
            ]),
          ),
          Divider(color: p.border, height: 1),

          Expanded(
            child: ListView(
              controller: scrollCtrl,
              padding: const EdgeInsets.all(20),
              children: [
                // ── Quote amount hero ─────────────────────────────────────
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: p.card,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: p.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(isEstimate ? 'Estimated cost' : 'Quote amount',
                          style: TextStyle(color: p.sub, fontSize: 12,
                              fontWeight: FontWeight.w600, letterSpacing: 0.3)),
                      const SizedBox(height: 6),
                      Text(
                        widget.incident.priceLabel ?? '—',
                        style: TextStyle(
                            color: p.text, fontSize: 40,
                            fontWeight: FontWeight.w800, letterSpacing: -2),
                      ),
                      if (isEstimate) ...[
                        const SizedBox(height: 4),
                        Text(
                          'Time-based job — the contractor will confirm the '
                          'final charge once the work is complete.',
                          style: TextStyle(color: p.sub, fontSize: 12),
                        ),
                      ],
                      if (fee != null && payout != null) ...[
                        const SizedBox(height: 10),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 7),
                          decoration: BoxDecoration(
                            color: p.bg,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Row(children: [
                            Icon(Icons.info_outline, size: 13, color: p.muted),
                            const SizedBox(width: 6),
                            Text(
                              isEstimate
                                  ? '4.5% platform fee applies to the final '
                                    'charge on completion'
                                  : '4.5% platform fee (£${fee.toStringAsFixed(0)}) — '
                                    'contractor receives £${payout.toStringAsFixed(0)}',
                              style: TextStyle(color: p.muted, fontSize: 11),
                            ),
                          ]),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // ── Contractor info ───────────────────────────────────────
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: p.card,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: p.border),
                  ),
                  child: Row(children: [
                    Container(
                      width: 40, height: 40,
                      decoration: BoxDecoration(
                        color: const Color(0xFFF97316).withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Center(
                        child: Text(
                          contractorName.isNotEmpty
                              ? contractorName[0].toUpperCase() : '?',
                          style: const TextStyle(
                              color: Color(0xFFF97316),
                              fontSize: 16, fontWeight: FontWeight.w800),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(contractorName,
                            style: TextStyle(color: p.text, fontSize: 14,
                                fontWeight: FontWeight.w600)),
                        if (contractorPhone?.isNotEmpty == true)
                          Text(contractorPhone!,
                              style: TextStyle(color: p.sub, fontSize: 12)),
                      ],
                    )),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: p.amber.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Row(mainAxisSize: MainAxisSize.min, children: [
                        Icon(Icons.assignment_ind_outlined,
                            size: 11, color: p.amber),
                        const SizedBox(width: 3),
                        Text('Docs submitted',
                            style: TextStyle(color: p.amber, fontSize: 10,
                                fontWeight: FontWeight.w700)),
                      ]),
                    ),
                  ]),
                ),
                const SizedBox(height: 16),

                // ── Decline confirmation ──────────────────────────────────
                if (_confirming) ...[
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: p.red.withValues(alpha: 0.06),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: p.red.withValues(alpha: 0.2)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(children: [
                          Icon(Icons.warning_amber_rounded,
                              color: p.red, size: 16),
                          const SizedBox(width: 6),
                          Text('Decline this quote?',
                              style: TextStyle(color: p.red, fontSize: 14,
                                  fontWeight: FontWeight.w700)),
                        ]),
                        const SizedBox(height: 6),
                        Text(
                          'The job will return to the pool and other contractors can bid. '
                          'The contractor will be notified.',
                          style: TextStyle(color: p.sub, fontSize: 13,
                              height: 1.4),
                        ),
                        const SizedBox(height: 12),
                        Row(children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: () =>
                                  setState(() => _confirming = false),
                              style: OutlinedButton.styleFrom(
                                side: BorderSide(color: p.border),
                                shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10)),
                              ),
                              child: Text('Cancel',
                                  style: TextStyle(color: p.sub)),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: ElevatedButton(
                              onPressed: state.isLoading
                                  ? null
                                  : () => _decline(),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: p.red,
                                elevation: 0,
                                shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10)),
                              ),
                              child: Text(
                                state.isLoading ? 'Declining...' : 'Yes, decline',
                                style: const TextStyle(color: Colors.white,
                                    fontWeight: FontWeight.w700),
                              ),
                            ),
                          ),
                        ]),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                ],

                // ── What happens next ─────────────────────────────────────
                if (!_confirming)
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: p.card,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: p.border),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('If you accept',
                            style: TextStyle(color: p.text, fontSize: 13,
                                fontWeight: FontWeight.w700)),
                        const SizedBox(height: 8),
                        _Bullet(
                            text: 'Work begins — the contractor will coordinate access with you',
                            p: p),
                        _Bullet(
                            text: 'Payment is held by Abode until work is complete',
                            p: p),
                        _Bullet(
                            text: 'You can mark the job done once you\'re satisfied',
                            p: p),
                      ],
                    ),
                  ),
                const SizedBox(height: 24),

                // ── Primary actions ───────────────────────────────────────
                if (!_confirming) ...[
                  ElevatedButton.icon(
                    onPressed: state.isLoading ? null : () => _accept(),
                    icon: state.isLoading
                        ? const SizedBox(
                            width: 16, height: 16,
                            child: CircularProgressIndicator(
                                strokeWidth: 2, color: Colors.white))
                        : const Icon(Icons.check_circle_outline,
                            size: 18, color: Colors.white),
                    label: Text(
                      state.isLoading ? 'Accepting...' : 'Accept Quote',
                      style: const TextStyle(
                          color: Colors.white, fontSize: 15,
                          fontWeight: FontWeight.w700),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AbodePalette.of(context).green,
                      minimumSize: const Size(double.infinity, 52),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14)),
                      elevation: 0,
                    ),
                  ),
                  const SizedBox(height: 10),
                  OutlinedButton.icon(
                    onPressed: state.isLoading
                        ? null
                        : () => setState(() => _confirming = true),
                    icon: Icon(Icons.cancel_outlined,
                        size: 18, color: AbodePalette.of(context).red),
                    label: Text('Decline Quote',
                        style: TextStyle(
                            color: AbodePalette.of(context).red,
                            fontSize: 15, fontWeight: FontWeight.w700)),
                    style: OutlinedButton.styleFrom(
                      side: BorderSide(
                          color: AbodePalette.of(context).red
                              .withValues(alpha: 0.4)),
                      minimumSize: const Size(double.infinity, 52),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14)),
                    ),
                  ),
                ],
                const SizedBox(height: 16),
              ],
            ),
          ),
        ]),
      ),
    );
  }

  Future<void> _accept() async {
    await ref.read(incidentActionsProvider.notifier)
        .approveQuote(widget.incident.id, quoteAmount: widget.incident.quoteAmount);
    if (mounted) Navigator.of(context).pop();
  }

  Future<void> _decline() async {
    await ref.read(incidentActionsProvider.notifier)
        .declineQuote(widget.incident.id);
    if (mounted) Navigator.of(context).pop();
  }
}

class _Bullet extends StatelessWidget {
  final String text;
  final AbodePalette p;
  const _Bullet({required this.text, required this.p});

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 6),
    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Padding(
        padding: const EdgeInsets.only(top: 5),
        child: Container(
          width: 5, height: 5,
          decoration: BoxDecoration(color: p.sub, shape: BoxShape.circle),
        ),
      ),
      const SizedBox(width: 8),
      Expanded(child: Text(text,
          style: TextStyle(color: p.sub, fontSize: 12, height: 1.4))),
    ]),
  );
}
