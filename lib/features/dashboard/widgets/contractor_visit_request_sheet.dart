import 'package:flow_app/core/widgets/adaptive_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../models/incident.dart';
import '../providers/dashboard_providers.dart';
import 'package:flow_app/core/widgets/abode_toast.dart';

void showContractorVisitRequestSheet(BuildContext context,
    {required Incident job}) {
  showAdaptiveSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _ContractorVisitRequestSheet(job: job),
  );
}

class _ContractorVisitRequestSheet extends ConsumerStatefulWidget {
  final Incident job;
  const _ContractorVisitRequestSheet({required this.job});

  @override
  ConsumerState<_ContractorVisitRequestSheet> createState() =>
      _ContractorVisitRequestSheetState();
}

class _ContractorVisitRequestSheetState
    extends ConsumerState<_ContractorVisitRequestSheet> {
  // Selected slot indices (0-based across the full slot list)
  final Set<int> _selected = {};
  bool _submitting = false;

  // Generate slots: next 7 days × 4 time windows
  static const _windows = [
    ('Morning', '8am–12pm', 'morning'),
    ('Afternoon', '12pm–5pm', 'afternoon'),
    ('Evening', '5pm–8pm', 'evening'),
    ('Anytime', 'All day', 'anytime'),
  ];

  late final List<_Slot> _slots;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _slots = [];
    for (var d = 1; d <= 7; d++) {
      final date = now.add(Duration(days: d));
      final dayLabel = _dayLabel(date);
      final dateStr =
          '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
      for (final (windowLabel, timeRange, windowKey) in _windows) {
        _slots.add(_Slot(
          id: '${dateStr}_$windowKey',
          label: '$dayLabel, $windowLabel ($timeRange)',
          date: dateStr,
          timeWindow: windowKey,
          dayLabel: dayLabel,
          windowLabel: windowLabel,
          timeRange: timeRange,
        ));
      }
    }
  }

  String _dayLabel(DateTime d) {
    const days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
    ];
    return '${days[d.weekday - 1]} ${d.day} ${months[d.month - 1]}';
  }

  Future<void> _submit() async {
    if (_selected.isEmpty || _selected.length < 2) return;
    setState(() => _submitting = true);

    final slots = _selected
        .map((i) => {
              'id': _slots[i].id,
              'label': _slots[i].label,
              'date': _slots[i].date,
              'time_window': _slots[i].timeWindow,
            })
        .toList();

    final ok =
        await ref.read(requestVisitProvider.notifier).request(widget.job.id, slots);

    if (!mounted) return;
    setState(() => _submitting = false);

    if (ok) {
      Navigator.of(context).pop();
      showAbodeToast(context, 'Visit request sent to tenant.');
    } else {
      showAbodeToast(context, 'Failed to send request — try again.', isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = AbodePalette.of(context);
    final byDay = <String, List<(int, _Slot)>>{};
    for (var i = 0; i < _slots.length; i++) {
      byDay.putIfAbsent(_slots[i].date, () => []).add((i, _slots[i]));
    }

    return Container(
      margin: const EdgeInsets.only(top: 60),
      decoration: BoxDecoration(
        color: p.bg,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(children: [

        // Header
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Request a visit',
                style: TextStyle(
                    color: p.text, fontSize: 20, fontWeight: FontWeight.w700)),
            const SizedBox(height: 4),
            Text(
              'Select 2–3 time slots that work for you. The tenant will confirm one.',
              style: TextStyle(color: p.sub, fontSize: 13, height: 1.4),
            ),
            if (_selected.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  '${_selected.length} slot${_selected.length == 1 ? '' : 's'} selected',
                  style: TextStyle(
                      color: p.orange, fontSize: 13, fontWeight: FontWeight.w600),
                ),
              ),
          ]),
        ),

        const Divider(height: 1),

        // Slot list
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
            children: byDay.entries.map((entry) {
              final slots = entry.value;
              final dayLabel = slots.first.$2.dayLabel;
              return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Text(dayLabel,
                          style: TextStyle(
                              color: p.text,
                              fontSize: 13,
                              fontWeight: FontWeight.w600)),
                    ),
                    ...slots.map((record) {
                      final idx = record.$1;
                      final slot = record.$2;
                      final isSelected = _selected.contains(idx);
                      return _SlotTile(
                        slot: slot,
                        isSelected: isSelected,
                        onTap: () => setState(() {
                          if (isSelected) {
                            _selected.remove(idx);
                          } else {
                            _selected.add(idx);
                          }
                        }),
                        p: p,
                      );
                    }),
                  ]);
            }).toList(),
          ),
        ),

        // Bottom CTA
        SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
            child: _selected.length < 2
                ? Container(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    decoration: BoxDecoration(
                        color: p.border.withValues(alpha: 0.5),
                        borderRadius: BorderRadius.circular(12)),
                    child: Center(
                      child: Text(
                        'Select at least 2 slots',
                        style: TextStyle(color: p.muted, fontSize: 14),
                      ),
                    ),
                  )
                : GestureDetector(
                    onTap: _submitting ? null : _submit,
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      decoration: BoxDecoration(
                          color: p.orange,
                          borderRadius: BorderRadius.circular(12)),
                      child: Center(
                        child: _submitting
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white))
                            : Text(
                                'Send visit request (${_selected.length} slots)',
                                style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 15,
                                    fontWeight: FontWeight.w600),
                              ),
                      ),
                    ),
                  ),
          ),
        ),
      ]),
    );
  }
}

// ─── Slot data ────────────────────────────────────────────────────────────────

class _Slot {
  final String id;
  final String label;
  final String date;
  final String timeWindow;
  final String dayLabel;
  final String windowLabel;
  final String timeRange;

  const _Slot({
    required this.id,
    required this.label,
    required this.date,
    required this.timeWindow,
    required this.dayLabel,
    required this.windowLabel,
    required this.timeRange,
  });
}

// ─── Slot tile ────────────────────────────────────────────────────────────────

class _SlotTile extends StatelessWidget {
  final _Slot slot;
  final bool isSelected;
  final VoidCallback onTap;
  final AbodePalette p;

  const _SlotTile({
    required this.slot,
    required this.isSelected,
    required this.onTap,
    required this.p,
  });

  @override
  Widget build(BuildContext context) {
    final color = isSelected ? p.orange : p.sub;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: isSelected ? p.orange.withValues(alpha: 0.06) : p.card,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
              color: isSelected
                  ? p.orange.withValues(alpha: 0.35)
                  : p.border),
        ),
        child: Row(children: [
          Container(
            width: 20,
            height: 20,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: isSelected ? p.orange : Colors.transparent,
              border: Border.all(
                  color: isSelected ? p.orange : p.border, width: 1.5),
            ),
            child: isSelected
                ? const Icon(Icons.check, size: 12, color: Colors.white)
                : null,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(slot.windowLabel,
                  style: TextStyle(
                      color: color,
                      fontSize: 13,
                      fontWeight: FontWeight.w600)),
              Text(slot.timeRange,
                  style: TextStyle(color: p.muted, fontSize: 12)),
            ]),
          ),
        ]),
      ),
    );
  }
}
