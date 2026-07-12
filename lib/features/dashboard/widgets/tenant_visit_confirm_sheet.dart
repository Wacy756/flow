import 'package:flow_app/core/widgets/abode_toast.dart';
import 'package:flow_app/core/widgets/adaptive_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../models/incident.dart';
import '../providers/dashboard_providers.dart';

void showTenantVisitConfirmSheet(BuildContext context,
    {required Incident incident}) {
  showAdaptiveSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _TenantVisitConfirmSheet(incident: incident),
  );
}

class _TenantVisitConfirmSheet extends ConsumerStatefulWidget {
  final Incident incident;
  const _TenantVisitConfirmSheet({required this.incident});

  @override
  ConsumerState<_TenantVisitConfirmSheet> createState() =>
      _TenantVisitConfirmSheetState();
}

class _TenantVisitConfirmSheetState
    extends ConsumerState<_TenantVisitConfirmSheet> {
  int? _selectedIdx;
  bool _submitting = false;

  Future<void> _confirm() async {
    if (_selectedIdx == null) return;
    setState(() => _submitting = true);

    final slot = widget.incident.visitSlots[_selectedIdx!];
    final ok = await ref
        .read(confirmVisitProvider.notifier)
        .confirm(widget.incident.id, slot);

    if (!mounted) return;
    setState(() => _submitting = false);

    if (ok) {
      Navigator.of(context).pop();
      showAbodeToast(context, 'Visit confirmed! The contractor will be notified.');
    } else {
      showAbodeToast(context, 'Failed to confirm visit.', isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = AbodePalette.of(context);
    final slots = widget.incident.visitSlots;

    return Container(
      margin: const EdgeInsets.only(top: 80),
      decoration: BoxDecoration(
        color: p.bg,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(children: [

        // Header
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: p.blue.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(Icons.calendar_today_outlined,
                    size: 18, color: p.blue),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('Confirm a visit time',
                      style: TextStyle(
                          color: p.text,
                          fontSize: 18,
                          fontWeight: FontWeight.w700)),
                  Text(widget.incident.title,
                      style: TextStyle(color: p.sub, fontSize: 13)),
                ]),
              ),
            ]),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: p.blue.withValues(alpha: 0.05),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: p.blue.withValues(alpha: 0.15)),
              ),
              child: Row(children: [
                Icon(Icons.info_outline, size: 14, color: p.blue),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'A contractor wants to visit and assess this issue before quoting. Choose a time that works for you.',
                    style: TextStyle(color: p.sub, fontSize: 12, height: 1.4),
                  ),
                ),
              ]),
            ),
          ]),
        ),

        const Divider(height: 1),

        // Slot list
        Expanded(
          child: slots.isEmpty
              ? Center(
                  child: Text('No slots proposed yet.',
                      style: TextStyle(color: p.muted)),
                )
              : ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: slots.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (context, i) {
                    final slot = slots[i];
                    final label = slot['label'] as String? ?? 'Slot ${i + 1}';
                    final isSelected = _selectedIdx == i;
                    return GestureDetector(
                      onTap: () => setState(() => _selectedIdx = i),
                      child: Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? p.blue.withValues(alpha: 0.06)
                              : p.card,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                              color: isSelected
                                  ? p.blue.withValues(alpha: 0.35)
                                  : p.border),
                          boxShadow: isSelected ? null : p.cardShadow,
                        ),
                        child: Row(children: [
                          Container(
                            width: 22,
                            height: 22,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: isSelected ? p.blue : Colors.transparent,
                              border: Border.all(
                                  color: isSelected ? p.blue : p.border,
                                  width: 1.5),
                            ),
                            child: isSelected
                                ? const Icon(Icons.check,
                                    size: 13, color: Colors.white)
                                : null,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(label,
                                      style: TextStyle(
                                          color: isSelected ? p.blue : p.text,
                                          fontSize: 14,
                                          fontWeight: FontWeight.w600)),
                                  const SizedBox(height: 2),
                                  Text(
                                    _windowDescription(
                                        slot['time_window'] as String? ?? ''),
                                    style:
                                        TextStyle(color: p.muted, fontSize: 12),
                                  ),
                                ]),
                          ),
                          if (isSelected)
                            Icon(Icons.check_circle_rounded,
                                color: p.blue, size: 20),
                        ]),
                      ),
                    );
                  },
                ),
        ),

        // Bottom CTA
        SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
            child: _selectedIdx == null
                ? Container(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    decoration: BoxDecoration(
                        color: p.border.withValues(alpha: 0.5),
                        borderRadius: BorderRadius.circular(12)),
                    child: Center(
                      child: Text('Tap a slot to select it',
                          style: TextStyle(color: p.muted, fontSize: 14)),
                    ),
                  )
                : GestureDetector(
                    onTap: _submitting ? null : _confirm,
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      decoration: BoxDecoration(
                          color: p.blue,
                          borderRadius: BorderRadius.circular(12)),
                      child: Center(
                        child: _submitting
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                    strokeWidth: 2, color: Colors.white))
                            : const Text('Confirm this visit time',
                                style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 15,
                                    fontWeight: FontWeight.w600)),
                      ),
                    ),
                  ),
          ),
        ),
      ]),
    );
  }

  String _windowDescription(String window) => switch (window) {
        'morning' => 'Morning · 8am – 12pm',
        'afternoon' => 'Afternoon · 12pm – 5pm',
        'evening' => 'Evening · 5pm – 8pm',
        'anytime' => 'Any time during the day',
        _ => '',
      };
}
