import 'package:flow_app/core/widgets/adaptive_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/theme/app_colors.dart';
import '../providers/agent_providers.dart';

class AgentInspectionScreen extends ConsumerStatefulWidget {
  const AgentInspectionScreen({super.key});

  @override
  ConsumerState<AgentInspectionScreen> createState() =>
      _AgentInspectionScreenState();
}

class _AgentInspectionScreenState
    extends ConsumerState<AgentInspectionScreen> {
  String _filter = 'all';
  static const _filters = ['all', 'checkin', 'routine', 'checkout'];

  @override
  Widget build(BuildContext context) {
    final p = AbodePalette.of(context);
    final inspAsync = ref.watch(agentInspectionsProvider);

    return Scaffold(
      backgroundColor: p.bg,
      appBar: AppBar(
        backgroundColor: p.surface,
        elevation: 0,
        title: Text('Inspections',
          style: TextStyle(color: p.text, fontWeight: FontWeight.w700)),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(height: 1, color: p.border)),
      ),
      body: Column(children: [
        // Filter chips
        Container(
          color: p.surface,
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: _filters.map((f) {
                final active = _filter == f;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: GestureDetector(
                    onTap: () => setState(() => _filter = f),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 150),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 7),
                      decoration: BoxDecoration(
                        color: active ? p.blue : p.card,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: active ? p.blue : p.border),
                      ),
                      child: Text(_filterLabel(f),
                        style: TextStyle(
                          color: active ? Colors.white : p.sub,
                          fontSize: 13, fontWeight: FontWeight.w600)),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
        ),

        Expanded(
          child: RefreshIndicator(
            color: p.blue,
            backgroundColor: p.card,
            onRefresh: () async => ref.invalidate(agentInspectionsProvider),
            child: inspAsync.when(
              loading: () => Center(
                child: CircularProgressIndicator(
                  color: p.blue, strokeWidth: 2)),
              error: (e, _) => Center(
                child: Text('Error: $e',
                  style: TextStyle(color: p.red, fontSize: 14))),
              data: (rows) {
                final filtered = _filter == 'all'
                    ? rows
                    : rows.where((r) =>
                        r['inspection_type'] == _filter).toList();

                if (filtered.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.home_work_outlined,
                          color: p.muted, size: 48),
                        const SizedBox(height: 16),
                        Text('No inspections',
                          style: TextStyle(
                            color: p.text, fontSize: 18,
                            fontWeight: FontWeight.w700)),
                        const SizedBox(height: 6),
                        Text('Completed inspections will appear here.',
                          style: TextStyle(
                            color: p.muted, fontSize: 13)),
                      ],
                    ),
                  );
                }

                return ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: filtered.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (_, i) => _InspectionCard(
                    data: filtered[i], palette: p),
                );
              },
            ),
          ),
        ),
      ]),
    );
  }

  String _filterLabel(String f) => switch (f) {
    'all'      => 'All',
    'checkin'  => 'Check-in',
    'routine'  => 'Routine',
    'checkout' => 'Checkout',
    _          => f,
  };
}

class _InspectionCard extends StatelessWidget {
  final Map<String, dynamic> data;
  final AbodePalette palette;
  const _InspectionCard({required this.data, required this.palette});

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final tenancy = data['tenancy'] as Map<String, dynamic>? ?? {};
    final address = '${tenancy['address_line_1'] ?? ''}${tenancy['postcode'] != null ? ', ${tenancy['postcode']}' : ''}';
    final type      = data['inspection_type'] as String? ?? 'routine';
    final condition = data['overall_condition'] as String? ?? 'good';
    final dateStr   = data['inspection_date'] as String?;
    final date      = dateStr != null ? DateTime.tryParse(dateStr) : null;
    final depositRec = data['deposit_recommendation'] as String?;

    final condColor = condition == 'good'
        ? p.green
        : condition == 'fair'
            ? p.amber
            : p.red;
    final typeColor = type == 'checkin'
        ? p.blue
        : type == 'checkout'
            ? p.red
            : p.muted;

    return GestureDetector(
      onTap: () => _showDetail(context, p),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: p.card,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: p.border),
        ),
        child: Row(children: [
          Container(
            width: 42, height: 42,
            decoration: BoxDecoration(
              color: typeColor.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12)),
            child: Icon(Icons.home_work_outlined,
              color: typeColor, size: 20)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(address,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: p.text, fontSize: 14,
                    fontWeight: FontWeight.w700)),
                const SizedBox(height: 3),
                Row(children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7, vertical: 2),
                    decoration: BoxDecoration(
                      color: typeColor.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(20)),
                    child: Text(_typeLabel(type),
                      style: TextStyle(
                        color: typeColor, fontSize: 10,
                        fontWeight: FontWeight.w700))),
                  const SizedBox(width: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7, vertical: 2),
                    decoration: BoxDecoration(
                      color: condColor.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(20)),
                    child: Text(_condLabel(condition),
                      style: TextStyle(
                        color: condColor, fontSize: 10,
                        fontWeight: FontWeight.w700))),
                ]),
                if (depositRec != null && depositRec.isNotEmpty) ...[
                  const SizedBox(height: 3),
                  Text('Deposit: $depositRec',
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: p.sub, fontSize: 11)),
                ],
              ],
            ),
          ),
          Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
            if (date != null)
              Text(DateFormat('d MMM y').format(date),
                style: TextStyle(color: p.muted, fontSize: 11)),
            const SizedBox(height: 4),
            Icon(Icons.chevron_right_rounded,
              color: p.muted, size: 18),
          ]),
        ]),
      ),
    );
  }

  void _showDetail(BuildContext context, AbodePalette p) {
    final items = data['items'];
    final itemList = items is List ? items : [];
    final notes = data['notes'] as String?;

    showAdaptiveSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => DraggableScrollableSheet(
        initialChildSize: 0.6,
        minChildSize: 0.4,
        maxChildSize: 0.9,
        expand: false,
        builder: (_, ctrl) => Container(
          decoration: BoxDecoration(
            color: p.surface,
            borderRadius: const BorderRadius.vertical(
              top: Radius.circular(20))),
          child: Column(children: [
            const SizedBox(height: 12),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Text('Inspection Items',
                style: TextStyle(
                  color: p.text, fontSize: 16,
                  fontWeight: FontWeight.w700)),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: itemList.isEmpty && (notes == null || notes.isEmpty)
                  ? Center(
                      child: Text('No items recorded.',
                        style: TextStyle(color: p.muted)))
                  : ListView(
                      controller: ctrl,
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
                      children: [
                        if (notes != null && notes.isNotEmpty) ...[
                          Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: p.card,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: p.border)),
                            child: Text(notes,
                              style: TextStyle(
                                color: p.sub, fontSize: 13))),
                          const SizedBox(height: 12),
                        ],
                        ...itemList.map((item) {
                          final label = item is Map
                              ? (item['label'] ?? item['name'] ?? item.toString())
                              : item.toString();
                          final ok = item is Map
                              ? (item['ok'] ?? item['passed'] ?? true)
                              : true;
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: Row(children: [
                              Icon(
                                ok == true
                                    ? Icons.check_circle_rounded
                                    : Icons.cancel_rounded,
                                color: ok == true ? p.green : p.red,
                                size: 18),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(label.toString(),
                                  style: TextStyle(
                                    color: p.text, fontSize: 14))),
                            ]),
                          );
                        }),
                      ],
                    ),
            ),
          ]),
        ),
      ),
    );
  }

  String _typeLabel(String t) => switch (t) {
    'checkin'  => 'Check-in',
    'routine'  => 'Routine',
    'checkout' => 'Checkout',
    _          => t,
  };

  String _condLabel(String c) => switch (c) {
    'good' => 'Good',
    'fair' => 'Fair',
    'poor' => 'Poor',
    _      => c,
  };
}
