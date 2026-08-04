import 'package:flow_app/core/widgets/abode_toast.dart';
import 'package:flow_app/core/widgets/adaptive_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../models/incident.dart';
import '../providers/contractor_link_providers.dart';

/// Hand a job directly to one of the landlord's own contractors, rather than
/// leaving it in the open pool waiting for someone to claim it.
void showAssignContractorSheet(
  BuildContext context, {
  required Incident job,
  VoidCallback? onManageContractors,
}) {
  showAdaptiveSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _AssignContractorSheet(
      job: job,
      onManageContractors: onManageContractors,
    ),
  );
}

class _AssignContractorSheet extends ConsumerStatefulWidget {
  final Incident job;
  final VoidCallback? onManageContractors;
  const _AssignContractorSheet({required this.job, this.onManageContractors});

  @override
  ConsumerState<_AssignContractorSheet> createState() =>
      _AssignContractorSheetState();
}

class _AssignContractorSheetState extends ConsumerState<_AssignContractorSheet> {
  String? _busyId;

  @override
  Widget build(BuildContext context) {
    final p = AbodePalette.of(context);
    final linked = ref.watch(myContractorsProvider);

    return SafeArea(
      top: false,
      child: Container(
        margin: const EdgeInsets.fromLTRB(8, 0, 8, 8),
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.8),
        decoration: BoxDecoration(
          color: p.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: p.border),
        ),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Expanded(
                  child: Text('Assign a contractor',
                    style: TextStyle(
                      color: p.text, fontSize: 18, fontWeight: FontWeight.w700)),
                ),
                GestureDetector(
                  onTap: () => Navigator.of(context).pop(),
                  child: Icon(Icons.close_rounded, color: p.muted, size: 20),
                ),
              ]),
              const SizedBox(height: 5),
              Text(widget.job.title,
                style: TextStyle(color: p.sub, fontSize: 13),
                maxLines: 1, overflow: TextOverflow.ellipsis),
              const SizedBox(height: 14),
            ]),
          ),

          Flexible(
            child: linked.when(
              loading: () => const Padding(
                padding: EdgeInsets.all(40),
                child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
              ),
              error: (_, __) => Padding(
                padding: const EdgeInsets.all(28),
                child: Text('Could not load your contractors.',
                  style: TextStyle(color: p.muted, fontSize: 13)),
              ),
              data: (all) {
                final active = all.where((c) => c.isActive).toList();
                if (active.isEmpty) return _empty(p);
                return ListView.separated(
                  shrinkWrap: true,
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                  itemCount: active.length,
                  separatorBuilder: (_, __) => Divider(color: p.border, height: 1),
                  itemBuilder: (_, i) => _row(p, active[i]),
                );
              },
            ),
          ),
        ]),
      ),
    );
  }

  Widget _empty(AbodePalette p) => Padding(
    padding: const EdgeInsets.fromLTRB(24, 10, 24, 26),
    child: Column(children: [
      Container(
        width: 60, height: 60,
        decoration: BoxDecoration(
          color: p.green.withValues(alpha: 0.1), shape: BoxShape.circle),
        child: Icon(Icons.handyman_outlined, color: p.green, size: 26)),
      const SizedBox(height: 16),
      Text('No contractors on your list yet',
        style: TextStyle(color: p.text, fontSize: 15, fontWeight: FontWeight.w700)),
      const SizedBox(height: 7),
      Text(
        'Invite the trades you already use — your plumber, your electrician — '
        'and you can send jobs straight to them.',
        style: TextStyle(color: p.muted, fontSize: 12.5, height: 1.5),
        textAlign: TextAlign.center),
      if (widget.onManageContractors != null) ...[
        const SizedBox(height: 18),
        GestureDetector(
          onTap: () {
            Navigator.of(context).pop();
            widget.onManageContractors!();
          },
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            decoration: BoxDecoration(
              color: p.green, borderRadius: BorderRadius.circular(12)),
            child: const Text('Add a contractor',
              style: TextStyle(color: Colors.white, fontSize: 14,
                  fontWeight: FontWeight.w700)),
          ),
        ),
      ],
    ]),
  );

  Widget _row(AbodePalette p, LinkedContractor c) {
    final busy = _busyId == c.contractorId;
    return InkWell(
      onTap: busy ? null : () => _assign(c),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 13),
        child: Row(children: [
          Container(
            width: 38, height: 38,
            decoration: BoxDecoration(
              color: p.green.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(10)),
            child: Center(
              child: Text(
                c.displayName.characters.first.toUpperCase(),
                style: TextStyle(color: p.green, fontSize: 15,
                    fontWeight: FontWeight.w700)),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(c.displayName,
                style: TextStyle(color: p.text, fontSize: 14,
                    fontWeight: FontWeight.w600),
                maxLines: 1, overflow: TextOverflow.ellipsis),
              if (c.workTypes.isNotEmpty) ...[
                const SizedBox(height: 2),
                Text(c.workTypes.join(' · '),
                  style: TextStyle(color: p.muted, fontSize: 11.5),
                  maxLines: 1, overflow: TextOverflow.ellipsis),
              ],
            ]),
          ),
          if (busy)
            const SizedBox(width: 18, height: 18,
              child: CircularProgressIndicator(strokeWidth: 2))
          else
            Icon(Icons.arrow_forward_rounded, size: 17, color: p.muted),
        ]),
      ),
    );
  }

  Future<void> _assign(LinkedContractor c) async {
    if (c.contractorId == null) return;
    setState(() => _busyId = c.contractorId);
    final error = await ref.read(assignContractorProvider.notifier).assign(
      incidentId: widget.job.id,
      contractorId: c.contractorId!,
    );
    if (!mounted) return;
    setState(() => _busyId = null);
    if (error == null) {
      Navigator.of(context).pop();
      showAbodeToast(context, 'Job assigned to ${c.displayName}');
    } else {
      showAbodeToast(context, error, isError: true);
    }
  }
}
