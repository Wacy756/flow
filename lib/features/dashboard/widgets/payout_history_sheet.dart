import 'package:flow_app/core/widgets/adaptive_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/theme/app_colors.dart';
import '../models/incident.dart';
import '../models/payment_state.dart';
import '../providers/contractor_providers.dart';

void showPayoutHistorySheet(
  BuildContext context, {
  required List<Incident> jobs,
}) {
  showAdaptiveSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _PayoutHistorySheet(jobs: jobs),
  );
}

class _PayoutHistorySheet extends ConsumerStatefulWidget {
  final List<Incident> jobs;
  const _PayoutHistorySheet({required this.jobs});

  @override
  ConsumerState<_PayoutHistorySheet> createState() => _PayoutHistorySheetState();
}

class _PayoutHistorySheetState extends ConsumerState<_PayoutHistorySheet> {
  _Filter _filter = _Filter.all;

  @override
  Widget build(BuildContext context) {
    final p   = AbodePalette.of(context);
    final fmt = NumberFormat.currency(symbol: '£', decimalDigits: 2);

    final allJobs = _sortedJobs();
    final filtered = _applyFilter(allJobs);

    final settlements =
        ref.watch(jobSettlementsProvider).valueOrNull
            ?? const <String, JobSettlement>{};

    // Money actually received vs money the landlord has approved but not yet
    // sent. These are different numbers and must never be merged.
    final totalPaid = allJobs
        .where((j) => PaymentState.of(j).isPaid)
        .fold(0.0, (s, j) => s + (j.contractorPayout ?? 0));
    final totalOutstanding = allJobs
        .where((j) => PaymentState.of(j).isOutstanding)
        .fold(0.0, (s, j) => s + (j.contractorPayout ?? 0));

    return DraggableScrollableSheet(
      initialChildSize: 0.88,
      minChildSize: 0.5,
      maxChildSize: 0.97,
      expand: false,
      builder: (_, scrollCtrl) => Container(
        decoration: BoxDecoration(
          color: p.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(children: [
          const SizedBox(height: 12),

          // Header
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(children: [
              Text('Payments',
                style: TextStyle(color: p.text, fontSize: 18, fontWeight: FontWeight.w700)),
              const Spacer(),
              GestureDetector(
                onTap: () => Navigator.of(context).pop(),
                child: Icon(Icons.close_rounded, color: p.muted, size: 20),
              ),
            ]),
          ),
          const SizedBox(height: 14),

          // Summary strip
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(children: [
              _SummaryChip(
                label: 'Paid to you',
                amount: fmt.format(totalPaid),
                color: p.green,
                p: p,
              ),
              const SizedBox(width: 10),
              _SummaryChip(
                label: 'Approved, awaiting payment',
                amount: fmt.format(totalOutstanding),
                color: p.amber,
                p: p,
              ),
            ]),
          ),
          const SizedBox(height: 10),

          // The honest disclaimer. This is the whole point of the screen.
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
              decoration: BoxDecoration(
                color: p.card,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: p.border),
              ),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Icon(Icons.info_outline_rounded, size: 14, color: p.muted),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Landlords pay you directly. Abode records what has been '
                    'approved and what the landlord has confirmed paying — it '
                    'does not hold or transfer the money.',
                    style: TextStyle(color: p.sub, fontSize: 11, height: 1.45),
                  ),
                ),
              ]),
            ),
          ),
          const SizedBox(height: 14),

          // Filter tabs
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(children: [
              _FilterTab(label: 'All', selected: _filter == _Filter.all,
                  p: p, onTap: () => setState(() => _filter = _Filter.all)),
              const SizedBox(width: 8),
              _FilterTab(label: 'Paid', selected: _filter == _Filter.paid,
                  p: p, onTap: () => setState(() => _filter = _Filter.paid)),
              const SizedBox(width: 8),
              _FilterTab(label: 'Approved', selected: _filter == _Filter.approved,
                  p: p, onTap: () => setState(() => _filter = _Filter.approved)),
              const SizedBox(width: 8),
              _FilterTab(label: 'Disputed', selected: _filter == _Filter.disputed,
                  p: p, onTap: () => setState(() => _filter = _Filter.disputed)),
            ]),
          ),

          Divider(color: p.border, height: 24),

          // List
          Expanded(
            child: filtered.isEmpty
                ? Center(child: Text('Nothing in this category.',
                    style: TextStyle(color: p.muted)))
                : ListView.separated(
                    controller: scrollCtrl,
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 40),
                    itemCount: filtered.length,
                    separatorBuilder: (_, __) => Divider(color: p.border, height: 1),
                    itemBuilder: (ctx, i) => _PayoutRow(
                      job: filtered[i],
                      settlement: settlements[filtered[i].id],
                      p: p,
                      fmt: fmt,
                    ),
                  ),
          ),
        ]),
      ),
    );
  }

  List<Incident> _sortedJobs() {
    final list = List<Incident>.from(widget.jobs);
    list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return list;
  }

  List<Incident> _applyFilter(List<Incident> jobs) {
    return switch (_filter) {
      _Filter.all      => jobs,
      _Filter.paid     => jobs.where((j) => PaymentState.of(j).isPaid).toList(),
      _Filter.approved => jobs.where((j) => PaymentState.of(j).isApproved).toList(),
      _Filter.disputed => jobs
          .where((j) => PaymentState.of(j) == PaymentState.withheld).toList(),
    };
  }
}

enum _Filter { all, paid, approved, disputed }

// ─── Payout row ───────────────────────────────────────────────────────────────
class _PayoutRow extends StatelessWidget {
  final Incident job;
  final JobSettlement? settlement;
  final AbodePalette p;
  final NumberFormat fmt;

  const _PayoutRow({
    required this.job,
    required this.settlement,
    required this.p,
    required this.fmt,
  });

  @override
  Widget build(BuildContext context) {
    final net   = job.contractorPayout ?? 0.0;
    final gross = job.quoteAmount ?? net;
    final state = PaymentState.of(job);

    final statusColor = switch (state) {
      PaymentState.withheld           => p.red,
      PaymentState.paid               => p.green,
      PaymentState.approvedForPayment => p.amber,
      PaymentState.awaitingApproval   => p.muted,
    };
    final statusIcon = switch (state) {
      PaymentState.withheld           => Icons.gavel_outlined,
      PaymentState.paid               => Icons.check_circle_outline_rounded,
      PaymentState.approvedForPayment => Icons.schedule_rounded,
      PaymentState.awaitingApproval   => Icons.hourglass_empty_rounded,
    };

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 14),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Container(
          width: 38, height: 38,
          decoration: BoxDecoration(
            color: statusColor.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(statusIcon, size: 17, color: statusColor),
        ),
        const SizedBox(width: 12),

        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(job.title,
              style: TextStyle(color: p.text, fontSize: 13, fontWeight: FontWeight.w600),
              maxLines: 1, overflow: TextOverflow.ellipsis),
            const SizedBox(height: 2),
            if (job.propertyAddress != null)
              Text(job.propertyAddress!,
                style: TextStyle(color: p.muted, fontSize: 11),
                maxLines: 1, overflow: TextOverflow.ellipsis),
            const SizedBox(height: 4),
            Row(children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(4),
                  border: Border.all(color: statusColor.withValues(alpha: 0.25)),
                ),
                child: Text(state.label,
                  style: TextStyle(
                    color: statusColor, fontSize: 10, fontWeight: FontWeight.w700)),
              ),
              const SizedBox(width: 6),
              Flexible(
                child: Text(_subLine(state),
                  style: TextStyle(color: p.muted, fontSize: 11),
                  maxLines: 1, overflow: TextOverflow.ellipsis),
              ),
            ]),
          ]),
        ),
        const SizedBox(width: 12),

        Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Text(fmt.format(net),
            style: TextStyle(
              color: state.isPaid ? p.green : p.text,
              fontSize: 14,
              fontWeight: FontWeight.w700,
            )),
          if (gross != net)
            Text('(${fmt.format(gross)} quote)',
              style: TextStyle(color: p.muted, fontSize: 10)),
        ]),
      ]),
    );
  }

  /// Say how and when they were paid, not just that they were.
  String _subLine(PaymentState state) {
    if (state.isPaid) {
      final when = settlement?.settledAt ?? job.paymentConfirmedAt;
      final method = settlement?.methodLabel;
      if (when != null && method != null) {
        return '$method · ${DateFormat('d MMM yyyy').format(when)}';
      }
      if (when != null) return DateFormat('d MMM yyyy').format(when);
      return 'Confirmed by landlord';
    }
    if (state.isApproved) {
      final when = settlement?.approvedAt;
      return when == null
          ? 'Landlord pays you directly'
          : 'Approved ${_relative(when)} · landlord pays you directly';
    }
    return _relative(job.createdAt);
  }

  String _relative(DateTime dt) {
    final diff = DateTime.now().difference(dt);
    if (diff.inDays == 0) return 'today';
    if (diff.inDays == 1) return 'yesterday';
    if (diff.inDays < 7) return '${diff.inDays}d ago';
    return DateFormat('d MMM yyyy').format(dt);
  }
}

// ─── Summary chip ─────────────────────────────────────────────────────────────
class _SummaryChip extends StatelessWidget {
  final String label;
  final String amount;
  final Color color;
  final AbodePalette p;

  const _SummaryChip({
    required this.label,
    required this.amount,
    required this.color,
    required this.p,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.07),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withValues(alpha: 0.2)),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label.toUpperCase(),
            style: TextStyle(color: color.withValues(alpha: 0.7), fontSize: 9,
                fontWeight: FontWeight.w700, letterSpacing: 0.5),
            maxLines: 2),
          const SizedBox(height: 3),
          Text(amount,
            style: TextStyle(color: color, fontSize: 16, fontWeight: FontWeight.w700)),
        ]),
      ),
    );
  }
}

// ─── Filter tab ───────────────────────────────────────────────────────────────
class _FilterTab extends StatelessWidget {
  final String label;
  final bool selected;
  final AbodePalette p;
  final VoidCallback onTap;

  const _FilterTab({
    required this.label,
    required this.selected,
    required this.p,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: selected ? p.text.withValues(alpha: 0.1) : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected ? p.text.withValues(alpha: 0.25) : p.border),
        ),
        child: Text(label,
          style: TextStyle(
            color: selected ? p.text : p.muted,
            fontSize: 12,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w400,
          )),
      ),
    );
  }
}
