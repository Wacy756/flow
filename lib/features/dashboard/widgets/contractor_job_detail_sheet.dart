import 'package:flow_app/core/widgets/abode_toast.dart';
import 'package:flow_app/core/widgets/adaptive_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../models/incident.dart';
import '../providers/dashboard_providers.dart';
import 'contractor_visit_request_sheet.dart';
import 'incident_comments_sheet.dart';

// ─── Entry point ──────────────────────────────────────────────────────────────

void showContractorJobDetailSheet(
  BuildContext context, {
  required Incident job,
  bool isAvailable = false,
  bool openQuote = false,
}) {
  showAdaptiveSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) {
      final p = AbodePalette.of(ctx);
      return SafeArea(
        top: false,
        child: Container(
          margin: const EdgeInsets.fromLTRB(8, 0, 8, 8),
          decoration: BoxDecoration(
            color: p.surface,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: p.border),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(
                child: ContractorJobDetailPanel(
                  job: job,
                  isAvailable: isAvailable,
                  openQuote: openQuote,
                  onDismiss: () => Navigator.of(ctx).pop(),
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}

// ─── Sheet ────────────────────────────────────────────────────────────────────

class ContractorJobDetailPanel extends ConsumerStatefulWidget {
  final Incident job;
  final bool isAvailable;
  final bool openQuote;
  final VoidCallback? onDismiss;

  const ContractorJobDetailPanel({
    super.key,
    required this.job,
    required this.isAvailable,
    this.openQuote = false,
    this.onDismiss,
  });

  @override
  ConsumerState<ContractorJobDetailPanel> createState() => _ContractorJobDetailPanelState();
}

class _ContractorJobDetailPanelState extends ConsumerState<ContractorJobDetailPanel> {
  AbodePalette get p => AbodePalette.of(context);

  final _quoteController = TextEditingController();
  final _estimateHighController = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  bool _showQuoteForm = false;
  bool _timeBased = false;

  @override
  void initState() {
    super.initState();
    _showQuoteForm = widget.openQuote;
  }

  @override
  void dispose() {
    _quoteController.dispose();
    _estimateHighController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bottomPad = MediaQuery.of(context).viewInsets.bottom;

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(20, 20, 20, 20 + bottomPad),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildHeader(),
          const SizedBox(height: 16),
          if (widget.job.description.isNotEmpty) ...[
            _buildDescription(),
            const SizedBox(height: 16),
          ],
          if (widget.job.mediaUrls.isNotEmpty) ...[
            _buildPhotos(),
            const SizedBox(height: 16),
          ],
          _buildMetaCard(),
          const SizedBox(height: 16),
          if (widget.job.quoteAmount != null) ...[
            _buildPayoutCard(),
            const SizedBox(height: 16),
          ],
          _buildStatusTimeline(),
          const SizedBox(height: 20),
          _buildActions(),
        ],
      ),
    );
  }


  // ── Header ──────────────────────────────────────────────────────────────────

  Widget _buildHeader() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Row(children: [
        Expanded(
          child: Text(
            widget.job.title,
            style: TextStyle(
              color: p.text,
              fontSize: 20,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.4,
            ),
          ),
        ),
        const SizedBox(width: 10),
        _StatusBadge(status: widget.job.status),
      ]),
      const SizedBox(height: 6),
      if (widget.job.propertyAddress != null) ...[
        Row(children: [
          Icon(Icons.location_on_outlined, size: 13, color: p.sub),
          const SizedBox(width: 4),
          Expanded(
            child: Text(
              widget.job.propertyAddress! +
                  (widget.job.propertyPostcode != null
                      ? ', ${widget.job.propertyPostcode}'
                      : ''),
              style: TextStyle(color: p.sub, fontSize: 13),
            ),
          ),
        ]),
        const SizedBox(height: 4),
      ],
      if (widget.job.category != null) ...[
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          decoration: BoxDecoration(
            color: p.orange.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: p.orange.withValues(alpha: 0.25)),
          ),
          child: Text(
            widget.job.category!,
            style: TextStyle(
                color: p.orange, fontSize: 11, fontWeight: FontWeight.w600),
          ),
        ),
      ],
      if (widget.job.isAwaabsLaw) ...[
        const SizedBox(height: 6),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: p.red.withValues(alpha: 0.07),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: p.red.withValues(alpha: 0.2)),
          ),
          child: Row(children: [
            Icon(Icons.warning_amber_rounded, color: p.red, size: 14),
            const SizedBox(width: 6),
            Text("Awaab's Law — legal response deadlines apply",
                style: TextStyle(
                    color: p.red, fontSize: 12, fontWeight: FontWeight.w600)),
          ]),
        ),
      ],
    ],
  );

  // ── Description ─────────────────────────────────────────────────────────────

  Widget _buildDescription() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text('Description',
          style: TextStyle(
              color: p.sub, fontSize: 12, fontWeight: FontWeight.w600)),
      const SizedBox(height: 6),
      Text(
        widget.job.description,
        style: TextStyle(color: p.text, fontSize: 14, height: 1.5),
      ),
    ],
  );

  // ── Photos grid ─────────────────────────────────────────────────────────────

  Widget _buildPhotos() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text('Photos (${widget.job.mediaUrls.length})',
          style: TextStyle(
              color: p.sub, fontSize: 12, fontWeight: FontWeight.w600)),
      const SizedBox(height: 8),
      SizedBox(
        height: 90,
        child: ListView.builder(
          scrollDirection: Axis.horizontal,
          itemCount: widget.job.mediaUrls.length,
          itemBuilder: (context, i) => Container(
            width: 90,
            height: 90,
            margin: EdgeInsets.only(right: i < widget.job.mediaUrls.length - 1 ? 8 : 0),
            decoration: BoxDecoration(
              color: p.card,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: p.border),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(9),
              child: Image.network(
                widget.job.mediaUrls[i],
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => Center(
                  child: Icon(Icons.broken_image_outlined,
                      color: p.muted, size: 24),
                ),
              ),
            ),
          ),
        ),
      ),
    ],
  );

  // ── Meta card ────────────────────────────────────────────────────────────────

  Widget _buildMetaCard() => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: p.card,
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: p.border),
    ),
    child: Column(children: [
      _MetaRow(
        icon: Icons.person_outline,
        label: 'Reported by',
        value: widget.job.tenantName ?? 'Tenant',
        p: p,
      ),
      Divider(color: p.border, height: 20),
      _MetaRow(
        icon: Icons.calendar_today_outlined,
        label: 'Reported',
        value: _formatDate(widget.job.createdAt),
        p: p,
      ),
      if (widget.job.quoteAcceptedAt != null) ...[
        Divider(color: p.border, height: 20),
        _MetaRow(
          icon: Icons.check_circle_outline,
          label: 'Quote accepted',
          value: _formatDate(widget.job.quoteAcceptedAt!),
          p: p,
        ),
      ],
    ]),
  );

  // ── Payout card ──────────────────────────────────────────────────────────────

  Widget _buildPayoutCard() {
    final gross  = widget.job.billableAmount ?? 0;
    final fee    = widget.job.platformFee ?? (gross * 0.045);
    final net    = widget.job.contractorPayout ?? (gross - fee);
    final status = widget.job.paymentStatus; // unpaid | landlord_paid | payout_sent

    // ── Payment journey steps ────────────────────────────────────────────────
    final steps = [
      (
        label: 'Quote accepted',
        done: true,
        icon: Icons.check_circle_outline,
      ),
      (
        label: 'Awaiting landlord payment',
        done: status == 'landlord_paid' || status == 'payout_sent',
        icon: Icons.account_balance_outlined,
      ),
      (
        label: 'Payout sent to you',
        done: status == 'payout_sent',
        icon: Icons.payments_outlined,
      ),
    ];

    final borderColor = status == 'payout_sent'
        ? p.green.withValues(alpha: 0.35)
        : status == 'landlord_paid'
            ? p.amber.withValues(alpha: 0.35)
            : p.border;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: p.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: borderColor),
        boxShadow: p.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Payout amount ──────────────────────────────────────────────────
          Row(children: [
            Container(
              width: 30, height: 30,
              decoration: BoxDecoration(
                color: p.green.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(Icons.payments_outlined, color: p.green, size: 16),
            ),
            const SizedBox(width: 10),
            Text('Payment',
                style: TextStyle(color: p.text, fontSize: 14,
                    fontWeight: FontWeight.w700)),
            const Spacer(),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: status == 'payout_sent'
                    ? p.green.withValues(alpha: 0.12)
                    : status == 'landlord_paid'
                        ? p.amber.withValues(alpha: 0.12)
                        : p.muted.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                status == 'payout_sent' ? 'PAID'
                    : status == 'landlord_paid' ? 'PROCESSING'
                    : 'PENDING',
                style: TextStyle(
                  color: status == 'payout_sent' ? p.green
                      : status == 'landlord_paid' ? p.amber
                      : p.muted,
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.5,
                ),
              ),
            ),
          ]),
          const SizedBox(height: 14),
          if (widget.job.isTimeBased && widget.job.priceLabel != null &&
              widget.job.finalCharge == null) ...[
            _EarningsRow(label: 'Estimate',
                value: widget.job.priceLabel!, p: p),
            const SizedBox(height: 6),
          ],
          _EarningsRow(
              label: widget.job.finalCharge != null
                  ? 'Final charge'
                  : widget.job.isTimeBased ? 'Billing basis (low end)'
                                           : 'Quote total',
              value: '£${gross.toStringAsFixed(2)}', p: p),
          const SizedBox(height: 6),
          _EarningsRow(label: 'Platform fee (4.5%)',
              value: '−£${fee.toStringAsFixed(2)}',
              valueColor: p.muted, p: p),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: Divider(color: p.border, height: 1),
          ),
          _EarningsRow(
            label: 'Your payout',
            value: '£${net.toStringAsFixed(2)}',
            valueColor: p.green,
            bold: true,
            p: p,
          ),

          // ── Payment journey ────────────────────────────────────────────────
          const SizedBox(height: 16),
          ...steps.asMap().entries.map((entry) {
            final i    = entry.key;
            final step = entry.value;
            final isLast = i == steps.length - 1;
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Column(children: [
                  Container(
                    width: 22, height: 22,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: step.done
                          ? p.green.withValues(alpha: 0.15)
                          : p.bg,
                      border: Border.all(
                        color: step.done ? p.green : p.border,
                        width: step.done ? 1.5 : 1,
                      ),
                    ),
                    child: Icon(
                      step.done ? Icons.check_rounded : step.icon,
                      size: 12,
                      color: step.done ? p.green : p.muted,
                    ),
                  ),
                  if (!isLast)
                    Container(
                      width: 1, height: 18,
                      color: step.done
                          ? p.green.withValues(alpha: 0.3)
                          : p.border,
                    ),
                ]),
                const SizedBox(width: 10),
                Padding(
                  padding: EdgeInsets.only(
                      bottom: isLast ? 0 : 10, top: 2),
                  child: Text(
                    step.label,
                    style: TextStyle(
                      color: step.done ? p.text : p.muted,
                      fontSize: 12,
                      fontWeight: step.done
                          ? FontWeight.w600
                          : FontWeight.w400,
                    ),
                  ),
                ),
              ],
            );
          }),
        ],
      ),
    );
  }

  // ── Status timeline ──────────────────────────────────────────────────────────

  Widget _buildStatusTimeline() {
    const stages = [
      ('reported',         'Reported',          Icons.flag_outlined),
      ('approved',         'Approved',          Icons.thumb_up_outlined),
      ('visit_requested',  'Visit requested',   Icons.calendar_today_outlined),
      ('visit_confirmed',  'Visit confirmed',   Icons.event_available_outlined),
      ('quoted',           'Quote sent',        Icons.receipt_long_outlined),
      ('in_progress',      'Work in progress',  Icons.build_outlined),
      ('completed',        'Completed',         Icons.check_circle_outline),
    ];

    const order = {
      'reported':         0,
      'approved':         1,
      'visit_requested':  2,
      'visit_confirmed':  3,
      'quoted':           4,
      'in_progress':      5,
      'completed':        6,
    };

    final currentIdx = order[widget.job.status] ?? 0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Job Progress',
            style: TextStyle(
                color: p.sub, fontSize: 12, fontWeight: FontWeight.w600)),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: p.card,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: p.border),
          ),
          child: Column(
            children: stages.asMap().entries.map((entry) {
              final i     = entry.key;
              final (_, label, icon) = entry.value;
              final isDone   = i < currentIdx;
              final isCurrent = i == currentIdx;
              final isLast   = i == stages.length - 1;

              final color = isCurrent
                  ? p.orange
                  : isDone
                      ? p.green
                      : p.muted.withValues(alpha: 0.4);

              return Column(children: [
                Row(children: [
                  Container(
                    width: 28, height: 28,
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: isCurrent || isDone ? 0.12 : 0.06),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      isDone ? Icons.check_rounded : icon,
                      size: 14,
                      color: color,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    label,
                    style: TextStyle(
                      color: isCurrent ? p.text : isDone ? p.sub : p.muted,
                      fontSize: 13,
                      fontWeight: isCurrent ? FontWeight.w600 : FontWeight.w400,
                    ),
                  ),
                  if (isCurrent) ...[
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: p.orange.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text('Now',
                          style: TextStyle(
                              color: p.orange,
                              fontSize: 10,
                              fontWeight: FontWeight.w700)),
                    ),
                  ],
                ]),
                if (!isLast)
                  Padding(
                    padding: const EdgeInsets.only(left: 14),
                    child: Row(children: [
                      Container(
                          width: 1,
                          height: 16,
                          color: isDone
                              ? p.green.withValues(alpha: 0.3)
                              : p.border),
                    ]),
                  ),
              ]);
            }).toList(),
          ),
        ),
      ],
    );
  }

  // ── Actions ──────────────────────────────────────────────────────────────────

  Widget _buildActions() {
    if (widget.isAvailable && widget.job.status == 'approved') {
      return _buildRequestVisitActions();
    }

    if (widget.job.status == 'visit_requested') {
      return _buildVisitRequestedState();
    }

    if (widget.job.status == 'visit_confirmed') {
      return _showQuoteForm ? _buildQuoteForm() : _buildVisitConfirmedActions();
    }

    if (widget.job.status == 'in_progress') {
      return _buildInProgressActions();
    }

    if (widget.job.status == 'completed') {
      return Row(children: [
        Icon(Icons.check_circle_rounded, color: p.green, size: 16),
        const SizedBox(width: 6),
        Text('Job completed',
            style: TextStyle(
                color: p.green, fontSize: 14, fontWeight: FontWeight.w600)),
        const Spacer(),
        GestureDetector(
          onTap: () => showIncidentCommentsSheet(context,
              incidentId: widget.job.id,
              incidentTitle: widget.job.title,
              role: 'contractor'),
          child: Text('View thread',
              style: TextStyle(
                  color: p.sub, fontSize: 13, fontWeight: FontWeight.w500)),
        ),
      ]);
    }

    if (widget.job.status == 'quoted') {
      return Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: p.purple.withValues(alpha: 0.06),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
              color: p.purple.withValues(alpha: 0.2)),
        ),
        child: Row(children: [
          Icon(Icons.hourglass_top_rounded,
              color: p.purple, size: 18),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Quote sent — awaiting approval',
                    style: TextStyle(
                        color: p.text,
                        fontSize: 13,
                        fontWeight: FontWeight.w600)),
                const SizedBox(height: 2),
                Text(
                  widget.job.priceLabel != null
                      ? '${widget.job.isTimeBased ? 'Est. ' : ''}'
                        '${widget.job.priceLabel} submitted'
                      : 'Waiting for landlord to review',
                  style: TextStyle(color: p.sub, fontSize: 12),
                ),
              ],
            ),
          ),
        ]),
      );
    }

    return const SizedBox.shrink();
  }

  Widget _buildRequestVisitActions() => Row(children: [
    Expanded(
      child: OutlinedButton.icon(
        onPressed: _decline,
        icon: const Icon(Icons.close_rounded, size: 16),
        label: const Text('Pass on this'),
        style: OutlinedButton.styleFrom(
          foregroundColor: p.muted,
          side: BorderSide(color: p.border),
          minimumSize: const Size(0, 48),
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12)),
        ),
      ),
    ),
    const SizedBox(width: 12),
    Expanded(
      flex: 2,
      child: ElevatedButton.icon(
        onPressed: () {
          widget.onDismiss?.call();
          showContractorVisitRequestSheet(context, job: widget.job);
        },
        icon: const Icon(Icons.calendar_today_outlined,
            size: 16, color: Colors.white),
        label: const Text('Request Visit',
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
        style: ElevatedButton.styleFrom(
          backgroundColor: p.orange,
          minimumSize: const Size(0, 48),
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12)),
        ),
      ),
    ),
  ]);

  Widget _buildVisitRequestedState() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: p.amber.withValues(alpha: 0.06),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: p.amber.withValues(alpha: 0.2)),
        ),
        child: Row(children: [
          Icon(Icons.hourglass_top_rounded, color: p.amber, size: 18),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Waiting for tenant',
                  style: TextStyle(
                      color: p.text, fontSize: 13, fontWeight: FontWeight.w600)),
              const SizedBox(height: 2),
              Text('The tenant has been asked to confirm a visit time.',
                  style: TextStyle(color: p.sub, fontSize: 12)),
            ]),
          ),
        ]),
      ),
      const SizedBox(height: 10),
      _ReleaseJobButton(job: widget.job, onDismiss: widget.onDismiss),
    ],
  );

  Widget _buildVisitConfirmedActions() {
    final slot = widget.job.confirmedVisitSlot;
    final slotLabel = slot?['label'] as String?;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      if (slotLabel != null)
        Container(
          padding: const EdgeInsets.all(12),
          margin: const EdgeInsets.only(bottom: 12),
          decoration: BoxDecoration(
            color: p.green.withValues(alpha: 0.06),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: p.green.withValues(alpha: 0.2)),
          ),
          child: Row(children: [
            Icon(Icons.event_available_outlined, color: p.green, size: 16),
            const SizedBox(width: 10),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Visit confirmed',
                    style: TextStyle(
                        color: p.green, fontSize: 13, fontWeight: FontWeight.w600)),
                Text(slotLabel,
                    style: TextStyle(color: p.sub, fontSize: 12)),
              ]),
            ),
          ]),
        ),
      Row(children: [
        Expanded(
          child: OutlinedButton.icon(
            onPressed: () => showIncidentCommentsSheet(context,
                incidentId: widget.job.id,
                incidentTitle: widget.job.title,
                role: 'contractor'),
            icon: Icon(Icons.chat_bubble_outline_rounded, size: 16, color: p.sub),
            label: Text('Message', style: TextStyle(color: p.sub)),
            style: OutlinedButton.styleFrom(
              side: BorderSide(color: p.border),
              minimumSize: const Size(0, 48),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          flex: 2,
          child: ElevatedButton.icon(
            onPressed: () => setState(() => _showQuoteForm = true),
            icon: const Icon(Icons.receipt_long_outlined,
                size: 16, color: Colors.white),
            label: const Text('Submit Quote',
                style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
            style: ElevatedButton.styleFrom(
              backgroundColor: p.orange,
              minimumSize: const Size(0, 48),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
            ),
          ),
        ),
      ]),
      const SizedBox(height: 10),
      _ReleaseJobButton(job: widget.job, onDismiss: widget.onDismiss),
    ]);
  }

  Widget _buildQuoteForm() {
    final quoteState = ref.watch(submitQuoteProvider);
    final isLoading  = quoteState.isLoading;

    double? preview;
    final raw = double.tryParse(_quoteController.text.trim());
    if (raw != null && raw > 0) {
      preview = raw * 0.955;
    }

    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Your Quote',
              style: TextStyle(
                  color: p.text,
                  fontSize: 16,
                  fontWeight: FontWeight.w700)),
          const SizedBox(height: 12),
          // Pricing model toggle
          Row(children: [
            _PricingModeChip(
              label: 'Fixed price',
              selected: !_timeBased,
              p: p,
              onTap: () => setState(() => _timeBased = false),
            ),
            const SizedBox(width: 8),
            _PricingModeChip(
              label: 'Time-based estimate',
              selected: _timeBased,
              p: p,
              onTap: () => setState(() => _timeBased = true),
            ),
          ]),
          if (_timeBased) ...[
            const SizedBox(height: 8),
            Text(
              'Give a rough range now — you\'ll enter the final charge when '
              'the work is done.',
              style: TextStyle(color: p.sub, fontSize: 12),
            ),
          ],
          const SizedBox(height: 12),
          // Amount input
          TextFormField(
            controller: _quoteController,
            keyboardType:
                const TextInputType.numberWithOptions(decimal: true),
            autofocus: true,
            onChanged: (_) => setState(() {}),
            style: TextStyle(color: p.text, fontSize: 22, fontWeight: FontWeight.w700),
            decoration: InputDecoration(
              hintText: '0.00',
              hintStyle: TextStyle(color: p.muted),
              prefixText: '£ ',
              prefixStyle: TextStyle(
                  color: p.text, fontSize: 22, fontWeight: FontWeight.w700),
              filled: true,
              fillColor: p.card,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: p.border),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: p.border),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: p.orange, width: 1.5),
              ),
            ),
            validator: (v) {
              if (v == null || v.trim().isEmpty) {
                return _timeBased ? 'Enter the low end of your estimate'
                                  : 'Enter a quote amount';
              }
              if (double.tryParse(v.trim()) == null) return 'Invalid amount';
              if (double.parse(v.trim()) <= 0) return 'Must be greater than £0';
              return null;
            },
          ),
          if (_timeBased) ...[
            const SizedBox(height: 10),
            TextFormField(
              controller: _estimateHighController,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              onChanged: (_) => setState(() {}),
              style: TextStyle(
                  color: p.text, fontSize: 16, fontWeight: FontWeight.w600),
              decoration: InputDecoration(
                labelText: 'Up to (optional)',
                labelStyle: TextStyle(color: p.sub, fontSize: 13),
                hintText: '0.00',
                hintStyle: TextStyle(color: p.muted),
                prefixText: '£ ',
                prefixStyle: TextStyle(
                    color: p.text, fontSize: 16, fontWeight: FontWeight.w600),
                filled: true,
                fillColor: p.card,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: p.border),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: p.border),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: p.orange, width: 1.5),
                ),
              ),
              validator: (v) {
                if (v == null || v.trim().isEmpty) return null;
                final high = double.tryParse(v.trim());
                if (high == null) return 'Invalid amount';
                final low = double.tryParse(_quoteController.text.trim());
                if (low != null && high < low) {
                  return 'Must be at least the low end';
                }
                return null;
              },
            ),
          ],
          // Live payout preview
          if (preview != null) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
              decoration: BoxDecoration(
                color: p.green.withValues(alpha: 0.07),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: p.green.withValues(alpha: 0.2)),
              ),
              child: Row(children: [
                Icon(Icons.payments_outlined, color: p.green, size: 14),
                const SizedBox(width: 8),
                Text(
                  _timeBased
                      ? 'Est. payout from: £${preview.toStringAsFixed(2)}'
                      : 'Your payout: £${preview.toStringAsFixed(2)}',
                  style: TextStyle(
                      color: p.green,
                      fontSize: 13,
                      fontWeight: FontWeight.w600),
                ),
                const Spacer(),
                Text('after 4.5% fee',
                    style: TextStyle(color: p.sub, fontSize: 11)),
              ]),
            ),
          ],
          if (quoteState.hasError) ...[
            const SizedBox(height: 8),
            Text(quoteState.error.toString(),
                style: TextStyle(color: p.red, fontSize: 12)),
          ],
          const SizedBox(height: 16),
          Row(children: [
            // Cancel
            TextButton(
              onPressed: isLoading
                  ? null
                  : () => setState(() {
                        _showQuoteForm = false;
                        _quoteController.clear();
                      }),
              style: TextButton.styleFrom(foregroundColor: p.muted),
              child: const Text('Back'),
            ),
            const Spacer(),
            // Submit
            ElevatedButton(
              onPressed: isLoading ? null : _submitQuote,
              style: ElevatedButton.styleFrom(
                backgroundColor: p.orange,
                minimumSize: const Size(140, 48),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
              ),
              child: isLoading
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: Colors.white),
                    )
                  : Text(_timeBased ? 'Submit Estimate' : 'Submit Quote',
                      style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w700)),
            ),
          ]),
        ],
      ),
    );
  }

  Widget _buildInProgressActions() => Row(children: [
    Expanded(
      child: OutlinedButton.icon(
        onPressed: () => showIncidentCommentsSheet(context,
            incidentId: widget.job.id,
            incidentTitle: widget.job.title,
            role: 'contractor'),
        icon: Icon(Icons.chat_bubble_outline_rounded, size: 16, color: p.sub),
        label: Text('Message', style: TextStyle(color: p.sub)),
        style: OutlinedButton.styleFrom(
          side: BorderSide(color: p.border),
          minimumSize: const Size(0, 48),
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12)),
        ),
      ),
    ),
    const SizedBox(width: 12),
    Expanded(
      flex: 2,
      child: ElevatedButton.icon(
        onPressed: _markComplete,
        icon: const Icon(Icons.check_circle_outline_rounded,
            size: 16, color: Colors.white),
        label: const Text('Mark Complete',
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
        style: ElevatedButton.styleFrom(
          backgroundColor: p.green,
          minimumSize: const Size(0, 48),
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12)),
        ),
      ),
    ),
  ]);

  // ── Helpers ──────────────────────────────────────────────────────────────────

  Future<void> _submitQuote() async {
    if (!_formKey.currentState!.validate()) return;
    final amount = double.parse(_quoteController.text.trim());
    final high = double.tryParse(_estimateHighController.text.trim());
    final ok = await ref.read(submitQuoteProvider.notifier).submit(
          widget.job.id,
          amount,
          timeBased: _timeBased,
          estimateHigh: _timeBased ? high : null,
        );
    if (ok && mounted) widget.onDismiss?.call();
  }

  Future<void> _decline() async {
    final ok = await ref.read(declineJobProvider.notifier).decline(widget.job.id);
    if (mounted) widget.onDismiss?.call();
    if (!ok && mounted) {
      showAbodeToast(context, 'Failed to pass on job.', isError: true);
    }
  }

  Future<void> _markComplete() async {
    double? finalCharge;
    // Time-based jobs are billed off the actual charge, entered on completion
    if (widget.job.isTimeBased && widget.job.finalCharge == null) {
      finalCharge = await _promptFinalCharge();
      if (finalCharge == null) return; // cancelled
    }
    final ok = await ref
        .read(contractorMarkCompleteProvider.notifier)
        .markComplete(widget.job.id, finalCharge: finalCharge);
    if (mounted) widget.onDismiss?.call();
    if (!ok && mounted) {
      showAbodeToast(context, 'Failed to mark job complete.', isError: true);
    }
  }

  Future<double?> _promptFinalCharge() async {
    final controller = TextEditingController(
        text: widget.job.estimateLow?.toStringAsFixed(2) ?? '');
    final formKey = GlobalKey<FormState>();
    final result = await showDialog<double>(
      context: context,
      builder: (ctx) {
        final p = AbodePalette.of(ctx);
        return AlertDialog(
          backgroundColor: p.surface,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Text('Final charge',
              style: TextStyle(
                  color: p.text, fontSize: 18, fontWeight: FontWeight.w800)),
          content: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.job.priceLabel != null
                      ? 'Estimated ${widget.job.priceLabel}. Enter the amount '
                        'actually charged for this job.'
                      : 'Enter the amount actually charged for this job.',
                  style: TextStyle(color: p.sub, fontSize: 13),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: controller,
                  autofocus: true,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(
                    labelText: 'Final charge (£)',
                    prefixText: '£ ',
                  ),
                  validator: (v) {
                    if (v == null || v.trim().isEmpty) return 'Enter an amount';
                    final n = double.tryParse(v.trim());
                    if (n == null) return 'Invalid number';
                    if (n <= 0) return 'Must be > 0';
                    return null;
                  },
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              style: TextButton.styleFrom(foregroundColor: p.muted),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                if (!formKey.currentState!.validate()) return;
                Navigator.of(ctx).pop(double.parse(controller.text.trim()));
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: p.green,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10)),
              ),
              child: const Text('Confirm',
                  style: TextStyle(color: Colors.white)),
            ),
          ],
        );
      },
    );
    controller.dispose();
    return result;
  }

  String _formatDate(DateTime d) {
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
    ];
    return '${d.day} ${months[d.month - 1]} ${d.year}';
  }
}

// ─── Pricing mode chip ────────────────────────────────────────────────────────

class _PricingModeChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final AbodePalette p;

  const _PricingModeChip({
    required this.label,
    required this.selected,
    required this.onTap,
    required this.p,
  });

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: onTap,
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: selected ? p.orange.withValues(alpha: 0.12) : p.card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
            color: selected ? p.orange : p.border,
            width: selected ? 1.5 : 1),
      ),
      child: Text(label,
          style: TextStyle(
              color: selected ? p.orange : p.sub,
              fontSize: 12,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w500)),
    ),
  );
}

// ─── Status badge ─────────────────────────────────────────────────────────────

class _StatusBadge extends StatelessWidget {
  final String status;
  const _StatusBadge({required this.status});

  @override
  Widget build(BuildContext context) {
    final p = AbodePalette.of(context);
    final (label, color) = switch (status) {
      'approved'        => ('Open', p.blue),
      'visit_requested' => ('Visit requested', p.amber),
      'visit_confirmed' => ('Visit confirmed', p.green),
      'quoted'          => ('Quoted', p.purple),
      'in_progress'     => ('In Progress', p.orange),
      'completed'       => ('Completed', p.green),
      _                 => (status, p.sub),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Text(label,
          style: TextStyle(
              color: color,
              fontSize: 11,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.2)),
    );
  }
}

// ─── Meta row ─────────────────────────────────────────────────────────────────

class _MetaRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final AbodePalette p;

  const _MetaRow({
    required this.icon,
    required this.label,
    required this.value,
    required this.p,
  });

  @override
  Widget build(BuildContext context) => Row(children: [
    Icon(icon, size: 14, color: p.muted),
    const SizedBox(width: 8),
    Text(label, style: TextStyle(color: p.sub, fontSize: 13)),
    const Spacer(),
    Text(value,
        style: TextStyle(
            color: p.text, fontSize: 13, fontWeight: FontWeight.w600)),
  ]);
}

// ─── Earnings row ─────────────────────────────────────────────────────────────

class _EarningsRow extends StatelessWidget {
  final String label;
  final String value;
  final Color? valueColor;
  final bool bold;
  final AbodePalette p;

  const _EarningsRow({
    required this.label,
    required this.value,
    required this.p,
    this.valueColor,
    this.bold = false,
  });

  @override
  Widget build(BuildContext context) => Row(children: [
    Text(label,
        style: TextStyle(
            color: bold ? p.text : p.sub,
            fontSize: bold ? 14 : 13,
            fontWeight: bold ? FontWeight.w700 : FontWeight.w400)),
    const Spacer(),
    Text(value,
        style: TextStyle(
            color: valueColor ?? p.text,
            fontSize: bold ? 16 : 13,
            fontWeight: bold ? FontWeight.w800 : FontWeight.w600)),
  ]);
}

// ─── Release job button ───────────────────────────────────────────────────────
class _ReleaseJobButton extends ConsumerStatefulWidget {
  final Incident job;
  final VoidCallback? onDismiss;
  const _ReleaseJobButton({required this.job, this.onDismiss});

  @override
  ConsumerState<_ReleaseJobButton> createState() =>
      _ReleaseJobButtonState();
}

class _ReleaseJobButtonState extends ConsumerState<_ReleaseJobButton> {
  bool _confirming = false;

  @override
  Widget build(BuildContext context) {
    final p     = AbodePalette.of(context);
    final state = ref.watch(releaseJobProvider);

    if (!_confirming) {
      return GestureDetector(
        onTap: () => setState(() => _confirming = true),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(Icons.exit_to_app_rounded, size: 13, color: p.muted),
            const SizedBox(width: 6),
            Text('Release this job',
                style: TextStyle(color: p.muted, fontSize: 12,
                    fontWeight: FontWeight.w500)),
          ]),
        ),
      );
    }

    // Confirmation inline
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: p.red.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: p.red.withValues(alpha: 0.2)),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('Release this job?',
            style: TextStyle(color: p.red, fontSize: 13,
                fontWeight: FontWeight.w700)),
        const SizedBox(height: 4),
        Text(
          'The job returns to the available pool. '
          'The tenant will be notified.',
          style: TextStyle(color: p.sub, fontSize: 12, height: 1.4),
        ),
        const SizedBox(height: 10),
        Row(children: [
          Expanded(
            child: OutlinedButton(
              onPressed: () => setState(() => _confirming = false),
              style: OutlinedButton.styleFrom(
                side: BorderSide(color: p.border),
                minimumSize: const Size(0, 38),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10)),
              ),
              child: Text('Cancel', style: TextStyle(color: p.sub,
                  fontSize: 13)),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: ElevatedButton(
              onPressed: state.isLoading ? null : () async {
                final ok = await ref
                    .read(releaseJobProvider.notifier)
                    .release(widget.job.id);
                if (ok && context.mounted) widget.onDismiss?.call();
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: p.red,
                minimumSize: const Size(0, 38),
                elevation: 0,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10)),
              ),
              child: Text(
                state.isLoading ? 'Releasing…' : 'Yes, release',
                style: const TextStyle(color: Colors.white, fontSize: 13,
                    fontWeight: FontWeight.w700),
              ),
            ),
          ),
        ]),
      ]),
    );
  }
}
