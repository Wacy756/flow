import 'package:flow_app/core/widgets/adaptive_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../providers/contractor_providers.dart';

Future<void> showRateJobSheet(
  BuildContext context, {
  required String incidentId,
  required String contractorId,
  required String contractorName,
}) {
  return showAdaptiveSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _RateJobSheet(
      incidentId: incidentId,
      contractorId: contractorId,
      contractorName: contractorName,
    ),
  );
}

class _RateJobSheet extends ConsumerStatefulWidget {
  final String incidentId;
  final String contractorId;
  final String contractorName;

  const _RateJobSheet({
    required this.incidentId,
    required this.contractorId,
    required this.contractorName,
  });

  @override
  ConsumerState<_RateJobSheet> createState() => _RateJobSheetState();
}

class _RateJobSheetState extends ConsumerState<_RateJobSheet> {
  int _stars = 0;
  final _noteCtrl = TextEditingController();

  @override
  void dispose() {
    _noteCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_stars == 0) return;
    await ref.read(submitContractorRatingProvider.notifier).submit(
      contractorId: widget.contractorId,
      jobId:        widget.incidentId,
      stars:        _stars,
      comment:      _noteCtrl.text.trim().isEmpty ? null : _noteCtrl.text.trim(),
    );
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final c       = AbodePalette.of(context);
    final saving  = ref.watch(submitContractorRatingProvider).isLoading;
    return Container(
      decoration: BoxDecoration(
        color: c.card,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
      ),
      padding: EdgeInsets.only(
        left: 24, right: 24, top: 20,
        bottom: MediaQuery.of(context).viewInsets.bottom + 32,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Rate ${widget.contractorName}',
              style: TextStyle(color: c.text, fontSize: 18, fontWeight: FontWeight.w600)),
          const SizedBox(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(5, (i) => GestureDetector(
              onTap: () => setState(() => _stars = i + 1),
              child: Icon(
                i < _stars ? Icons.star_rounded : Icons.star_outline_rounded,
                color: c.amber,
                size: 40,
              ),
            )),
          ),
          const SizedBox(height: 20),
          TextField(
            controller: _noteCtrl,
            style: TextStyle(color: c.text),
            maxLines: 3,
            decoration: InputDecoration(
              hintText: 'Leave a note (optional)',
              hintStyle: TextStyle(color: c.sub),
              filled: true,
              fillColor: c.surface,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: BorderSide(color: c.border),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: BorderSide(color: c.border),
              ),
            ),
          ),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: _stars > 0 && !saving ? _submit : null,
              child: saving
                  ? const SizedBox(width: 20, height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2))
                  : const Text('Submit rating'),
            ),
          ),
        ],
      ),
    );
  }
}
