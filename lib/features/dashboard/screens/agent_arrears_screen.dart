import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/theme/app_colors.dart';
import '../providers/agent_providers.dart';

class AgentArrearsScreen extends ConsumerWidget {
  const AgentArrearsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = AbodePalette.of(context);
    final arrearsAsync = ref.watch(agentArrearsProvider);

    return Scaffold(
      backgroundColor: p.bg,
      appBar: AppBar(
        backgroundColor: p.surface,
        elevation: 0,
        title: Text('Arrears',
          style: TextStyle(color: p.text, fontWeight: FontWeight.w700)),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(height: 1, color: p.border)),
      ),
      body: RefreshIndicator(
        color: p.red,
        backgroundColor: p.card,
        onRefresh: () async => ref.invalidate(agentArrearsProvider),
        child: arrearsAsync.when(
          loading: () => Center(
            child: CircularProgressIndicator(color: p.blue, strokeWidth: 2)),
          error: (e, _) => Center(
            child: Text('Error: $e',
              style: TextStyle(color: p.red, fontSize: 14))),
          data: (rows) {
            if (rows.isEmpty) {
              return Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      width: 64, height: 64,
                      decoration: BoxDecoration(
                        color: p.green.withValues(alpha: 0.1),
                        shape: BoxShape.circle),
                      child: Icon(Icons.check_circle_outline_rounded,
                        color: p.green, size: 32)),
                    const SizedBox(height: 16),
                    Text('No arrears',
                      style: TextStyle(
                        color: p.text, fontSize: 20,
                        fontWeight: FontWeight.w800)),
                    const SizedBox(height: 6),
                    Text('All rent payments are up to date.',
                      style: TextStyle(color: p.muted, fontSize: 14)),
                  ],
                ),
              );
            }

            final totalArrears = rows.fold<double>(0, (sum, r) {
              final due = double.tryParse(r['amount_due']?.toString() ?? '0') ?? 0;
              final paid = double.tryParse(r['amount_paid']?.toString() ?? '0') ?? 0;
              return sum + (due - paid);
            });

            return CustomScrollView(
              slivers: [
                // Summary card
                SliverToBoxAdapter(
                  child: Container(
                    margin: const EdgeInsets.all(16),
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: p.red.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: p.red.withValues(alpha: 0.18)),
                    ),
                    child: Row(children: [
                      Container(
                        width: 44, height: 44,
                        decoration: BoxDecoration(
                          color: p.red.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(12)),
                        child: Icon(Icons.warning_amber_rounded,
                          color: p.red, size: 22)),
                      const SizedBox(width: 14),
                      Column(crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Total arrears',
                            style: TextStyle(color: p.muted, fontSize: 12)),
                          Text('£${totalArrears.toStringAsFixed(2)}',
                            style: TextStyle(
                              color: p.red, fontSize: 26,
                              fontWeight: FontWeight.w900,
                              letterSpacing: -0.8)),
                        ]),
                      const Spacer(),
                      Column(crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text('Overdue', style: TextStyle(
                            color: p.muted, fontSize: 12)),
                          Text('${rows.length}',
                            style: TextStyle(
                              color: p.text, fontSize: 26,
                              fontWeight: FontWeight.w900)),
                        ]),
                    ]),
                  ),
                ),

                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
                  sliver: SliverList(
                    delegate: SliverChildBuilderDelegate(
                      (_, i) => _ArrearsRow(data: rows[i], palette: p),
                      childCount: rows.length,
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _ArrearsRow extends StatelessWidget {
  final Map<String, dynamic> data;
  final AbodePalette palette;
  const _ArrearsRow({required this.data, required this.palette});

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final tenancy = data['tenancy'] as Map<String, dynamic>? ?? {};
    final tenant  = tenancy['tenant'] as Map<String, dynamic>? ?? {};
    final address = '${tenancy['address_line_1'] ?? ''}${tenancy['postcode'] != null ? ', ${tenancy['postcode']}' : ''}';
    final tenantName = tenant['full_name'] as String? ?? 'Unknown tenant';
    final amountDue  = double.tryParse(data['amount_due']?.toString() ?? '0') ?? 0;
    final amountPaid = double.tryParse(data['amount_paid']?.toString() ?? '0') ?? 0;
    final outstanding = amountDue - amountPaid;
    final status = data['status'] as String? ?? 'late';
    final dueDateStr = data['due_date'] as String?;
    final dueDate = dueDateStr != null ? DateTime.tryParse(dueDateStr) : null;
    final statusColor = status == 'missed' ? p.red : p.amber;
    final statusLabel = status == 'missed' ? 'Missed' : status == 'late' ? 'Late' : 'Partial';

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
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
            color: statusColor.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(10)),
          child: Icon(Icons.receipt_outlined, color: statusColor, size: 18)),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(tenantName,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: p.text, fontSize: 14,
                  fontWeight: FontWeight.w700)),
              const SizedBox(height: 2),
              Text(address,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: p.sub, fontSize: 11)),
              if (dueDate != null) ...[
                const SizedBox(height: 2),
                Text('Due: ${DateFormat('d MMM y').format(dueDate)}',
                  style: TextStyle(color: p.muted, fontSize: 10)),
              ],
            ]),
        ),
        const SizedBox(width: 8),
        Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Text('£${outstanding.toStringAsFixed(2)}',
            style: TextStyle(
              color: statusColor, fontSize: 15,
              fontWeight: FontWeight.w800)),
          const SizedBox(height: 4),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(
              color: statusColor.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(20)),
            child: Text(statusLabel,
              style: TextStyle(
                color: statusColor, fontSize: 10,
                fontWeight: FontWeight.w700)),
          ),
        ]),
      ]),
    );
  }
}
