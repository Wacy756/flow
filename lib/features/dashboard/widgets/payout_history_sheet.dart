import 'package:flow_app/core/widgets/adaptive_sheet.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../core/theme/app_colors.dart';
import '../models/incident.dart';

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

class _PayoutHistorySheet extends StatefulWidget {
  final List<Incident> jobs;
  const _PayoutHistorySheet({required this.jobs});

  @override
  State<_PayoutHistorySheet> createState() => _PayoutHistorySheetState();
}

class _PayoutHistorySheetState extends State<_PayoutHistorySheet> {
  _Filter _filter = _Filter.all;

  @override
  Widget build(BuildContext context) {
    final p   = AbodePalette.of(context);
    final fmt = NumberFormat.currency(symbol: '£', decimalDigits: 2);

    final allJobs = _sortedJobs();
    final filtered = _applyFilter(allJobs);

    final totalPaid    = allJobs.where((j) => j.paymentStatus == 'payout_sent')
        .fold(0.0, (s, j) => s + (j.contractorPayout ?? 0));
    final totalPending = allJobs.where((j) => j.paymentStatus != 'payout_sent')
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
          // Handle
          const SizedBox(height: 12),

          // Header
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(children: [
              Text('Payout History',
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
                label: 'Released',
                amount: fmt.format(totalPaid),
                color: p.green,
                p: p,
              ),
              const SizedBox(width: 10),
              _SummaryChip(
                label: 'Pending',
                amount: fmt.format(totalPending),
                color: const Color(0xFFF97316),
                p: p,
              ),
            ]),
          ),
          const SizedBox(height: 14),

          // Filter tabs
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(children: [
              _FilterTab(label: 'All', selected: _filter == _Filter.all,
                  p: p, onTap: () => setState(() => _filter = _Filter.all)),
              const SizedBox(width: 8),
              _FilterTab(label: 'Released', selected: _filter == _Filter.released,
                  p: p, onTap: () => setState(() => _filter = _Filter.released)),
              const SizedBox(width: 8),
              _FilterTab(label: 'Pending', selected: _filter == _Filter.pending,
                  p: p, onTap: () => setState(() => _filter = _Filter.pending)),
              const SizedBox(width: 8),
              _FilterTab(label: 'Disputed', selected: _filter == _Filter.disputed,
                  p: p, onTap: () => setState(() => _filter = _Filter.disputed)),
            ]),
          ),

          Divider(color: p.border, height: 24),

          // List
          Expanded(
            child: filtered.isEmpty
                ? Center(child: Text('No payouts in this category.',
                    style: TextStyle(color: p.muted)))
                : ListView.separated(
                    controller: scrollCtrl,
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 40),
                    itemCount: filtered.length,
                    separatorBuilder: (_, __) => Divider(color: p.border, height: 1),
                    itemBuilder: (ctx, i) => _PayoutRow(job: filtered[i], p: p, fmt: fmt),
                  ),
          ),
        ]),
      ),
    );
  }

  List<Incident> _sortedJobs() {
    final list = List<Incident>.from(widget.jobs);
    list.sort((a, b) {
      // Paid first (most recent), then pending
      final aDate = a.createdAt;
      final bDate = b.createdAt;
      return bDate.compareTo(aDate);
    });
    return list;
  }

  List<Incident> _applyFilter(List<Incident> jobs) {
    return switch (_filter) {
      _Filter.all      => jobs,
      _Filter.released => jobs.where((j) => j.paymentStatus == 'payout_sent').toList(),
      _Filter.pending  => jobs.where((j) =>
          j.paymentStatus != 'payout_sent' && j.status != 'disputed').toList(),
      _Filter.disputed => jobs.where((j) => j.status == 'disputed').toList(),
    };
  }
}

enum _Filter { all, released, pending, disputed }

// ─── Payout row ───────────────────────────────────────────────────────────────
class _PayoutRow extends StatelessWidget {
  final Incident job;
  final AbodePalette p;
  final NumberFormat fmt;

  const _PayoutRow({required this.job, required this.p, required this.fmt});

  @override
  Widget build(BuildContext context) {
    final net    = job.contractorPayout ?? 0.0;
    final gross  = job.quoteAmount ?? net;
    final isPaid = job.paymentStatus == 'payout_sent';
    final isDisputed = job.status == 'disputed';

    final statusColor = isDisputed ? p.red : isPaid ? p.green : const Color(0xFFF97316);
    final statusLabel = isDisputed ? 'Withheld' : isPaid ? 'Released' : 'Pending';
    final statusIcon  = isDisputed
        ? Icons.gavel_outlined
        : isPaid
            ? Icons.check_circle_outline_rounded
            : Icons.schedule_rounded;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 14),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        // Left: icon
        Container(
          width: 38, height: 38,
          decoration: BoxDecoration(
            color: statusColor.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(statusIcon, size: 17, color: statusColor),
        ),
        const SizedBox(width: 12),

        // Middle: title + address + date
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
                child: Text(statusLabel,
                  style: TextStyle(
                    color: statusColor, fontSize: 10, fontWeight: FontWeight.w700)),
              ),
              const SizedBox(width: 6),
              Text(_formatDate(job.createdAt),
                style: TextStyle(color: p.muted, fontSize: 11)),
            ]),
          ]),
        ),
        const SizedBox(width: 12),

        // Right: amounts
        Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Text(fmt.format(net),
            style: TextStyle(
              color: isPaid ? p.green : p.text,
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

  String _formatDate(DateTime dt) {
    final now = DateTime.now();
    final diff = now.difference(dt);
    if (diff.inDays == 0) return 'Today';
    if (diff.inDays == 1) return 'Yesterday';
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
            style: TextStyle(color: color.withValues(alpha: 0.7), fontSize: 10,
                fontWeight: FontWeight.w700, letterSpacing: 0.6)),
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
