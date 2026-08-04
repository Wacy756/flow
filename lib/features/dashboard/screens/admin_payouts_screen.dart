import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/dashboard_providers.dart';
import 'admin_theme.dart';

class AdminPayoutsScreen extends ConsumerWidget {
  const AdminPayoutsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final logAsync = ref.watch(adminPayoutLogProvider);

    return Theme(
      data: AP.appBarTheme(context),
      child: Scaffold(
        backgroundColor: AP.bg,
        appBar: AppBar(
          title: const Text('Payout Audit'),
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(1),
            child: Container(height: 1, color: AP.el)),
        ),
        body: AdminConstraint(child: RefreshIndicator(
          color: AP.accent,
          backgroundColor: AP.card,
          onRefresh: () async => ref.invalidate(adminPayoutLogProvider),
          child: logAsync.when(
            loading: () => const Center(
              child: CircularProgressIndicator(
                color: AP.accent, strokeWidth: 2)),
            error: (e, _) => Center(
              child: Text('Error: $e',
                style: const TextStyle(color: AP.sub))),
            data: (releases) {
              if (releases.isEmpty) {
                return Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        width: 64, height: 64,
                        decoration: BoxDecoration(
                          color: AP.card,
                          shape: BoxShape.circle),
                        child: const Icon(Icons.receipt_long_outlined,
                          color: AP.muted, size: 30)),
                      const SizedBox(height: 16),
                      const Text('No approved payments yet',
                        style: TextStyle(
                          color: AP.text, fontSize: 20,
                          fontWeight: FontWeight.w800)),
                      const SizedBox(height: 6),
                      const Text('Payments approved by landlords will appear here.',
                        style: TextStyle(color: AP.sub, fontSize: 14)),
                    ]),
                );
              }

              final total = releases.fold<double>(0, (sum, r) =>
                  sum + (double.tryParse(r['amount']?.toString() ?? '0') ?? 0));

              return CustomScrollView(
                slivers: [

                  // Hero total
                  SliverToBoxAdapter(
                    child: Container(
                      margin: const EdgeInsets.all(16),
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        gradient: AP.heroGradient,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: AP.green.withValues(alpha: 0.12)),
                      ),
                      child: Row(children: [
                        Container(
                          width: 48, height: 48,
                          decoration: BoxDecoration(
                            color: AP.green.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(14)),
                          child: const Icon(Icons.payments_outlined,
                            color: AP.green, size: 24)),
                        const SizedBox(width: 16),
                        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          const Text('Total released',
                            style: TextStyle(color: AP.sub, fontSize: 12)),
                          Text('£${total.toStringAsFixed(2)}',
                            style: const TextStyle(
                              color: AP.text, fontSize: 30,
                              fontWeight: FontWeight.w900,
                              letterSpacing: -1)),
                        ]),
                        const Spacer(),
                        Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                          const Text('Transactions',
                            style: TextStyle(color: AP.sub, fontSize: 12)),
                          Text('${releases.length}',
                            style: const TextStyle(
                              color: AP.text, fontSize: 30,
                              fontWeight: FontWeight.w900)),
                        ]),
                      ]),
                    ),
                  ),

                  // Table header
                  const SliverToBoxAdapter(
                    child: Padding(
                      padding: EdgeInsets.fromLTRB(16, 0, 16, 8),
                      child: Text('TRANSACTIONS',
                        style: TextStyle(
                          color: AP.muted, fontSize: 11,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.9)),
                    ),
                  ),

                  // Grouped list in a single card
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
                    sliver: SliverToBoxAdapter(
                      child: Container(
                        decoration: BoxDecoration(
                          color: AP.card,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: AP.cardBorder),
                        ),
                        child: Column(
                          children: releases.asMap().entries.map((e) {
                            final isLast = e.key == releases.length - 1;
                            return Column(children: [
                              _PayoutRow(data: e.value),
                              if (!isLast)
                                Container(
                                  height: 1, color: AP.el,
                                  margin: const EdgeInsets.only(left: 66)),
                            ]);
                          }).toList(),
                        ),
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        )),
      ),
    );
  }
}

class _PayoutRow extends StatelessWidget {
  final Map<String, dynamic> data;
  const _PayoutRow({required this.data});

  @override
  Widget build(BuildContext context) {
    final job        = data['job']  as Map<String, dynamic>? ?? {};
    final contractor = job['contractor'] as Map<String, dynamic>? ?? {};
    final jobTitle   = job['title'] as String? ?? 'Job';
    final amount     = double.tryParse(data['amount']?.toString() ?? '0') ?? 0;
    final releasedAt = data['released_at'] as String?;
    final dt         = releasedAt != null ? DateTime.tryParse(releasedAt) : null;
    final dateStr    = dt != null
        ? '${dt.day}/${dt.month}/${dt.year}'
        : '—';
    final timeStr    = dt != null
        ? '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}'
        : '';

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(children: [
        Container(
          width: 38, height: 38,
          decoration: BoxDecoration(
            color: AP.green.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(10)),
          child: const Icon(Icons.check_rounded, color: AP.green, size: 18)),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(jobTitle,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: AP.text, fontSize: 14, fontWeight: FontWeight.w700)),
            const SizedBox(height: 2),
            Text(contractor['full_name'] as String? ?? 'Unknown',
              style: const TextStyle(color: AP.sub, fontSize: 12)),
          ]),
        ),
        Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Text('£${amount.toStringAsFixed(2)}',
            style: const TextStyle(
              color: AP.green, fontSize: 15, fontWeight: FontWeight.w800)),
          Text('$dateStr $timeStr'.trim(),
            style: const TextStyle(color: AP.muted, fontSize: 10)),
        ]),
      ]),
    );
  }
}
