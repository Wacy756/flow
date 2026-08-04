import 'package:flow_app/core/widgets/abode_toast.dart';
import 'package:flow_app/core/widgets/adaptive_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/theme/app_colors.dart';
import '../models/incident.dart';
import '../models/payment_state.dart';
import '../providers/contractor_providers.dart';

/// Landlord records that they have actually paid the contractor.
///
/// Abode has no payment rail, so this is the only thing that can truthfully
/// move a job to "Paid" for the contractor. It captures how and when, because
/// "Paid" with no evidence behind it is exactly the problem this replaces.
void showMarkPaidSheet(
  BuildContext context, {
  required Incident job,
}) {
  showAdaptiveSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _MarkPaidSheet(job: job),
  );
}

class _MarkPaidSheet extends ConsumerStatefulWidget {
  final Incident job;
  const _MarkPaidSheet({required this.job});

  @override
  ConsumerState<_MarkPaidSheet> createState() => _MarkPaidSheetState();
}

class _MarkPaidSheetState extends ConsumerState<_MarkPaidSheet> {
  SettlementMethod _method = SettlementMethod.bankTransfer;
  final _refCtrl = TextEditingController();
  DateTime _paidOn = DateTime.now();
  bool _saving = false;

  @override
  void dispose() {
    _refCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = AbodePalette.of(context);
    final amount = widget.job.contractorPayout ?? widget.job.quoteAmount ?? 0;
    final fmt = NumberFormat.currency(symbol: '£', decimalDigits: 2);

    return SafeArea(
      top: false,
      child: Container(
        margin: const EdgeInsets.fromLTRB(8, 0, 8, 8),
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom),
        decoration: BoxDecoration(
          color: p.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: p.border),
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(children: [
                Expanded(
                  child: Text('Record payment',
                    style: TextStyle(
                      color: p.text, fontSize: 18, fontWeight: FontWeight.w700)),
                ),
                GestureDetector(
                  onTap: () => Navigator.of(context).pop(),
                  child: Icon(Icons.close_rounded, color: p.muted, size: 20),
                ),
              ]),
              const SizedBox(height: 6),
              Text(
                'Abode does not transfer money. Pay '
                '${widget.job.contractorName ?? 'your contractor'} directly, then '
                'record it here so they can see it has been sent.',
                style: TextStyle(color: p.sub, fontSize: 12.5, height: 1.5)),
              const SizedBox(height: 16),

              // Amount
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: p.card,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: p.border),
                ),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('AMOUNT APPROVED',
                    style: TextStyle(color: p.muted, fontSize: 10,
                        fontWeight: FontWeight.w700, letterSpacing: 0.6)),
                  const SizedBox(height: 4),
                  Text(fmt.format(amount),
                    style: TextStyle(color: p.text, fontSize: 24,
                        fontWeight: FontWeight.w700)),
                  const SizedBox(height: 2),
                  Text(widget.job.title,
                    style: TextStyle(color: p.muted, fontSize: 12),
                    maxLines: 1, overflow: TextOverflow.ellipsis),
                ]),
              ),
              const SizedBox(height: 18),

              // Method
              Text('How did you pay?',
                style: TextStyle(color: p.text, fontSize: 13,
                    fontWeight: FontWeight.w600)),
              const SizedBox(height: 9),
              Wrap(
                spacing: 8, runSpacing: 8,
                children: SettlementMethod.values.map((m) {
                  final selected = m == _method;
                  return GestureDetector(
                    onTap: () => setState(() => _method = m),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
                      decoration: BoxDecoration(
                        color: selected
                            ? p.green.withValues(alpha: 0.1)
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: selected ? p.green : p.border),
                      ),
                      child: Text(m.label,
                        style: TextStyle(
                          color: selected ? p.green : p.sub,
                          fontSize: 12.5,
                          fontWeight: selected ? FontWeight.w700 : FontWeight.w500)),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 18),

              // Date
              Text('When?',
                style: TextStyle(color: p.text, fontSize: 13,
                    fontWeight: FontWeight.w600)),
              const SizedBox(height: 9),
              GestureDetector(
                onTap: _pickDate,
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
                  decoration: BoxDecoration(
                    color: p.card,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: p.border),
                  ),
                  child: Row(children: [
                    Icon(Icons.calendar_today_outlined, size: 15, color: p.muted),
                    const SizedBox(width: 10),
                    Text(DateFormat('d MMMM yyyy').format(_paidOn),
                      style: TextStyle(color: p.text, fontSize: 14)),
                    const Spacer(),
                    Icon(Icons.expand_more_rounded, size: 18, color: p.muted),
                  ]),
                ),
              ),
              const SizedBox(height: 18),

              // Reference
              Text('Reference (optional)',
                style: TextStyle(color: p.text, fontSize: 13,
                    fontWeight: FontWeight.w600)),
              const SizedBox(height: 9),
              TextField(
                controller: _refCtrl,
                style: TextStyle(color: p.text, fontSize: 14),
                decoration: InputDecoration(
                  hintText: 'e.g. bank reference, invoice number',
                  hintStyle: TextStyle(color: p.muted, fontSize: 13),
                  filled: true,
                  fillColor: p.card,
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: p.border)),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: p.border)),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: p.green)),
                ),
              ),
              const SizedBox(height: 20),

              SizedBox(
                width: double.infinity,
                child: GestureDetector(
                  onTap: _saving ? null : _save,
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 15),
                    decoration: BoxDecoration(
                      color: _saving ? p.border : p.green,
                      borderRadius: BorderRadius.circular(14)),
                    child: Center(
                      child: _saving
                          ? const SizedBox(width: 20, height: 20,
                              child: CircularProgressIndicator(
                                color: Colors.white, strokeWidth: 2))
                          : const Text('Mark as paid',
                              style: TextStyle(color: Colors.white,
                                fontSize: 15, fontWeight: FontWeight.w700)),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Text(
                'The contractor is notified and sees the method and date.',
                style: TextStyle(color: p.muted, fontSize: 11.5),
                textAlign: TextAlign.center),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _paidOn,
      firstDate: DateTime.now().subtract(const Duration(days: 365 * 2)),
      lastDate: DateTime.now(),
    );
    if (picked != null) setState(() => _paidOn = picked);
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    final ok = await ref.read(markPayoutSettledProvider.notifier).mark(
      jobId: widget.job.id,
      method: _method,
      reference: _refCtrl.text,
      settledAt: _paidOn,
    );
    if (!mounted) return;
    if (ok) {
      Navigator.of(context).pop();
      showAbodeToast(context, 'Payment recorded — the contractor has been notified');
    } else {
      setState(() => _saving = false);
      showAbodeToast(context, 'Could not record the payment — try again',
          isError: true);
    }
  }
}
