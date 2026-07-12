import 'package:flow_app/core/widgets/adaptive_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/services/pdf_service.dart';
import '../../../core/theme/app_colors.dart';
import '../models/tenancy.dart';
import '../providers/dashboard_providers.dart';
import 'package:flow_app/core/widgets/abode_toast.dart';

void showSection13NoticeSheet(BuildContext context, {required Tenancy tenancy}) {
  showAdaptiveSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _Section13Sheet(tenancy: tenancy),
  );
}

class _Section13Sheet extends ConsumerStatefulWidget {
  final Tenancy tenancy;
  const _Section13Sheet({required this.tenancy});
  @override
  ConsumerState<_Section13Sheet> createState() => _State();
}

class _State extends ConsumerState<_Section13Sheet> {
  final _rentCtrl  = TextEditingController();
  final _notesCtrl = TextEditingController();
  bool _saving = false;
  bool _generatingPdf = false;

  // S13 minimum notice: 2 months
  DateTime get _effectiveDate => DateTime.now().add(const Duration(days: 62));

  // RRA: only one increase per 12 months
  bool get _withinCooldown {
    final last = widget.tenancy.lastRentIncreaseDate;
    if (last == null) return false;
    return DateTime.now().difference(last).inDays < 365;
  }

  int get _cooldownDaysRemaining {
    final last = widget.tenancy.lastRentIncreaseDate;
    if (last == null) return 0;
    return 365 - DateTime.now().difference(last).inDays;
  }

  double? get _currentRent => widget.tenancy.monthlyRent;
  double? get _proposedRent => double.tryParse(_rentCtrl.text.replaceAll(',', ''));
  double? get _increase => (_proposedRent != null && _currentRent != null)
      ? _proposedRent! - _currentRent!
      : null;
  double? get _increasePercent => (_increase != null && _currentRent != null && _currentRent! > 0)
      ? (_increase! / _currentRent!) * 100
      : null;

  bool get _canSubmit =>
      !_saving &&
      !_withinCooldown &&
      _proposedRent != null &&
      _proposedRent! > 0 &&
      _currentRent != null &&
      _proposedRent! != _currentRent!;

  @override
  void dispose() {
    _rentCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p   = AbodePalette.of(context);
    final fmt = NumberFormat.currency(symbol: '£', decimalDigits: 0);

    return Container(
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [

            // Header
            Row(children: [
              Container(width: 40, height: 40,
                decoration: BoxDecoration(
                  color: p.green.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12)),
                child: Icon(Icons.trending_up_rounded, color: p.green, size: 20)),
              const SizedBox(width: 12),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Section 13 Notice', style: TextStyle(color: p.text, fontSize: 18, fontWeight: FontWeight.w700)),
                Text(widget.tenancy.shortAddress, style: TextStyle(color: p.muted, fontSize: 12),
                  maxLines: 1, overflow: TextOverflow.ellipsis),
              ])),
            ]),
            const SizedBox(height: 16),

            // Info banner
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: p.blue.withValues(alpha: 0.06),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: p.blue.withValues(alpha: 0.2))),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Icon(Icons.info_outline_rounded, size: 14, color: p.blue),
                const SizedBox(width: 8),
                Expanded(child: Text(
                  'Under the Renters\' Rights Act, rent can only be increased once per year '
                  'via a formal Section 13 notice with at least 2 months\' notice. '
                  'Tenants can challenge the increase at tribunal.',
                  style: TextStyle(color: p.blue, fontSize: 11, height: 1.5))),
              ]),
            ),

            // Cooldown blocker
            if (_withinCooldown) ...[
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: p.red.withValues(alpha: 0.06),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: p.red.withValues(alpha: 0.3))),
                child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Icon(Icons.block_rounded, size: 14, color: p.red),
                  const SizedBox(width: 8),
                  Expanded(child: Text(
                    'Rent was already increased on ${DateFormat('d MMM yyyy').format(widget.tenancy.lastRentIncreaseDate!)}. '
                    'You cannot serve another Section 13 notice for $_cooldownDaysRemaining more days '
                    '(the Renters\' Rights Act permits only one increase every 12 months).',
                    style: TextStyle(color: p.red, fontSize: 11, height: 1.5))),
                ]),
              ),
            ],
            const SizedBox(height: 20),

            // Current rent
            if (_currentRent != null) ...[
              _InfoRow(p: p, label: 'Current rent', value: '${fmt.format(_currentRent!)}/mo'),
              const SizedBox(height: 16),
            ],

            // New rent amount
            Text('Proposed new rent (per month)', style: TextStyle(color: p.sub, fontSize: 12, fontWeight: FontWeight.w600, letterSpacing: 0.3)),
            const SizedBox(height: 8),
            TextField(
              controller: _rentCtrl,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              style: TextStyle(color: p.text, fontSize: 16, fontWeight: FontWeight.w600),
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                prefixText: '£ ',
                prefixStyle: TextStyle(color: p.muted, fontSize: 16, fontWeight: FontWeight.w600),
                hintText: _currentRent != null ? _currentRent!.toStringAsFixed(0) : '0',
                hintStyle: TextStyle(color: p.muted, fontSize: 16),
                filled: true,
                fillColor: p.card,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: p.border)),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: p.border)),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: p.green, width: 1.5)),
                contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
              ),
            ),

            // Change summary
            if (_increase != null) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: _increase! > 0
                      ? p.green.withValues(alpha: 0.06)
                      : p.red.withValues(alpha: 0.06),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: _increase! > 0
                        ? p.green.withValues(alpha: 0.2)
                        : p.red.withValues(alpha: 0.2))),
                child: Row(children: [
                  Icon(
                    _increase! > 0 ? Icons.arrow_upward_rounded : Icons.arrow_downward_rounded,
                    size: 14,
                    color: _increase! > 0 ? p.green : p.red),
                  const SizedBox(width: 8),
                  Text(
                    '${_increase! > 0 ? '+' : ''}${fmt.format(_increase!)}/mo'
                    '${_increasePercent != null ? ' (${_increasePercent!.toStringAsFixed(1)}%)' : ''}',
                    style: TextStyle(
                      color: _increase! > 0 ? p.green : p.red,
                      fontSize: 13, fontWeight: FontWeight.w700)),
                  const Spacer(),
                  Text(
                    'Annual: ${fmt.format((_proposedRent ?? 0) * 12)}',
                    style: TextStyle(color: p.sub, fontSize: 12)),
                ]),
              ),
            ],
            const SizedBox(height: 16),

            // Effective date (calculated)
            _InfoRow(p: p,
              label: 'Effective date',
              value: DateFormat('d MMMM yyyy').format(_effectiveDate),
              sub: '2 months from today — minimum under RRA'),
            const SizedBox(height: 16),

            // Notes
            Text('Notes (optional)', style: TextStyle(color: p.sub, fontSize: 12, fontWeight: FontWeight.w600, letterSpacing: 0.3)),
            const SizedBox(height: 8),
            TextField(
              controller: _notesCtrl,
              maxLines: 3,
              style: TextStyle(color: p.text, fontSize: 13),
              decoration: InputDecoration(
                hintText: 'Reason for increase, market context…',
                hintStyle: TextStyle(color: p.muted, fontSize: 13),
                filled: true,
                fillColor: p.card,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: BorderSide(color: p.border)),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: BorderSide(color: p.border)),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: BorderSide(color: p.green, width: 1.5)),
                contentPadding: const EdgeInsets.all(12),
                isDense: true,
              ),
            ),
            const SizedBox(height: 16),

            // Tenant rights reminder
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: p.amber.withValues(alpha: 0.06),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: p.amber.withValues(alpha: 0.2))),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Icon(Icons.balance_outlined, size: 14, color: p.amber),
                const SizedBox(width: 8),
                Expanded(child: Text(
                  'Your tenant can refer this increase to the First-tier Tribunal '
                  '(Property Chamber) if they believe it exceeds market rent.\n\n'
                  'For informational purposes only. Abode is a software tool and does not '
                  'provide legal advice. This notice template does not constitute legal '
                  'advice and should not be relied upon as a substitute for independent '
                  'legal counsel.',
                  style: TextStyle(color: p.amber, fontSize: 11, height: 1.5))),
              ]),
            ),
            const SizedBox(height: 20),

            // Submit
            SizedBox(
              width: double.infinity,
              child: GestureDetector(
                onTap: _canSubmit ? _submit : null,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 150),
                  padding: const EdgeInsets.symmetric(vertical: 15),
                  decoration: BoxDecoration(
                    color: _canSubmit ? p.green : p.border,
                    borderRadius: BorderRadius.circular(14)),
                  child: Center(child: _saving
                      ? const SizedBox(width: 20, height: 20,
                          child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                      : Text(
                          _rentCtrl.text.isEmpty ? 'Enter new rent amount' : 'Serve Section 13 Notice',
                          style: TextStyle(
                            color: _canSubmit ? Colors.white : p.muted,
                            fontSize: 15, fontWeight: FontWeight.w700))),
                ),
              ),
            ),
            const SizedBox(height: 10),
            // Download PDF (available even before serving — useful for preview)
            SizedBox(
              width: double.infinity,
              child: GestureDetector(
                onTap: (_canSubmit && !_generatingPdf) ? _downloadPdf : null,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 150),
                  padding: const EdgeInsets.symmetric(vertical: 13),
                  decoration: BoxDecoration(
                    color: (_canSubmit && !_generatingPdf)
                        ? p.green.withValues(alpha: 0.1)
                        : p.card,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: (_canSubmit && !_generatingPdf)
                          ? p.green.withValues(alpha: 0.4)
                          : p.border)),
                  child: Center(child: _generatingPdf
                      ? SizedBox(width: 16, height: 16,
                          child: CircularProgressIndicator(color: p.green, strokeWidth: 2))
                      : Row(mainAxisSize: MainAxisSize.min, children: [
                          Icon(Icons.download_rounded, size: 16,
                            color: _canSubmit ? p.green : p.muted),
                          const SizedBox(width: 8),
                          Text('Download PDF',
                            style: TextStyle(
                              color: _canSubmit ? p.green : p.muted,
                              fontSize: 14, fontWeight: FontWeight.w600)),
                        ])),
                ),
              ),
            ),
          ]),
        ),
      ),
    );
  }

  Future<void> _downloadPdf() async {
    if (!_canSubmit) return;
    setState(() => _generatingPdf = true);
    try {
      final profile = ref.read(currentProfileProvider).valueOrNull;
      final bytes = await PdfService.section13Notice(
        tenantName:      widget.tenancy.tenant?.fullName ?? widget.tenancy.tenant?.email ?? 'Tenant',
        tenantAddress:   widget.tenancy.addressOneLiner,
        landlordName:    profile?.fullName ?? 'Landlord',
        propertyAddress: widget.tenancy.addressOneLiner,
        currentRent:     _currentRent ?? 0,
        proposedRent:    _proposedRent ?? 0,
        effectiveDate:   _effectiveDate,
        noticeDate:      DateTime.now(),
        notes:           _notesCtrl.text.trim().isEmpty ? null : _notesCtrl.text.trim(),
      );
      await PdfService.shareOrPrint(bytes, 'section13_notice_${widget.tenancy.id}.pdf');
    } finally {
      if (mounted) setState(() => _generatingPdf = false);
    }
  }

  Future<void> _submit() async {
    if (!_canSubmit) return;
    setState(() => _saving = true);
    final ok = await ref.read(serveSection13NoticeProvider.notifier).serve(
      tenancyId: widget.tenancy.tenancyId,
      currentRent: _currentRent!,
      proposedRent: _proposedRent!,
      effectiveDate: _effectiveDate,
      notes: _notesCtrl.text.trim().isEmpty ? null : _notesCtrl.text.trim(),
    );
    if (mounted) {
      setState(() => _saving = false);
      if (ok) {
        Navigator.pop(context);
        showAbodeToast(context, 'Section 13 notice served');
      } else {
        showAbodeToast(context, 'Failed — please try again', isError: true);
      }
    }
  }
}

class _InfoRow extends StatelessWidget {
  final AbodePalette p;
  final String label, value;
  final String? sub;
  const _InfoRow({required this.p, required this.label, required this.value, this.sub});

  @override
  Widget build(BuildContext context) {
    return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label, style: TextStyle(color: p.sub, fontSize: 12, fontWeight: FontWeight.w500)),
        if (sub != null) ...[
          const SizedBox(height: 2),
          Text(sub!, style: TextStyle(color: p.muted, fontSize: 11)),
        ],
      ])),
      Text(value, style: TextStyle(color: p.text, fontSize: 14, fontWeight: FontWeight.w600)),
    ]);
  }
}
