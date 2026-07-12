import 'package:flow_app/core/widgets/abode_date_picker.dart';
import 'package:flow_app/core/widgets/adaptive_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/theme/app_colors.dart';
import '../models/tenancy.dart';
import '../providers/dashboard_providers.dart';
import 'package:flow_app/core/widgets/abode_toast.dart';

void showEndTenancySheet(BuildContext context, {required Tenancy tenancy}) {
  showAdaptiveSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _EndTenancySheet(tenancy: tenancy),
  );
}

class _EndTenancySheet extends ConsumerStatefulWidget {
  final Tenancy tenancy;
  const _EndTenancySheet({required this.tenancy});
  @override
  ConsumerState<_EndTenancySheet> createState() => _EndTenancySheetState();
}

class _EndTenancySheetState extends ConsumerState<_EndTenancySheet> {
  DateTime? _endDate;
  // 0 = full return, 1 = partial deduction, 2 = full deduction
  int _depositOption = 0;
  final _deductionAmountCtrl = TextEditingController();
  final _deductionReasonCtrl = TextEditingController();
  bool _saving = false;

  @override
  void dispose() {
    _deductionAmountCtrl.dispose();
    _deductionReasonCtrl.dispose();
    super.dispose();
  }

  bool get _hasDeposit =>
      (widget.tenancy.depositAmount ?? 0) > 0;

  bool get _canSubmit =>
      _endDate != null &&
      (_depositOption == 0 ||
          (_depositOption == 1 &&
              _deductionAmountCtrl.text.trim().isNotEmpty &&
              _deductionReasonCtrl.text.trim().isNotEmpty) ||
          _depositOption == 2);

  @override
  Widget build(BuildContext context) {
    final p = AbodePalette.of(context);
    final fmt = NumberFormat.currency(symbol: '£', decimalDigits: 0);
    final deposit = widget.tenancy.depositAmount ?? 0;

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
                  color: p.red.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12)),
                child: Icon(Icons.meeting_room_outlined, color: p.red, size: 20)),
              const SizedBox(width: 12),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('End Tenancy', style: TextStyle(color: p.text, fontSize: 18, fontWeight: FontWeight.w700)),
                Text(widget.tenancy.shortAddress, style: TextStyle(color: p.muted, fontSize: 12),
                  maxLines: 1, overflow: TextOverflow.ellipsis),
              ])),
            ]),
            const SizedBox(height: 24),

            // End date
            Text('End date', style: TextStyle(color: p.sub, fontSize: 12, fontWeight: FontWeight.w600, letterSpacing: 0.3)),
            const SizedBox(height: 8),
            GestureDetector(
              onTap: () async {
                final picked = await showAbodeDatePicker(
                  context,
                  initialDate: widget.tenancy.endDate ?? DateTime.now(),
                  firstDate: DateTime(2020),
                  lastDate: DateTime.now().add(const Duration(days: 365)),
                );
                if (picked != null) setState(() => _endDate = picked);
              },
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                decoration: BoxDecoration(
                  color: p.card,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: _endDate != null ? p.green.withValues(alpha: 0.4) : p.border)),
                child: Row(children: [
                  Icon(Icons.calendar_today_outlined, size: 16,
                    color: _endDate != null ? p.green : p.muted),
                  const SizedBox(width: 10),
                  Text(
                    _endDate != null
                        ? DateFormat('d MMMM yyyy').format(_endDate!)
                        : 'Select end date',
                    style: TextStyle(
                      color: _endDate != null ? p.text : p.muted,
                      fontSize: 14, fontWeight: FontWeight.w500)),
                ]),
              ),
            ),

            // Deposit section
            if (_hasDeposit) ...[
              const SizedBox(height: 20),
              Text('Deposit (${fmt.format(deposit)})',
                style: TextStyle(color: p.sub, fontSize: 12, fontWeight: FontWeight.w600, letterSpacing: 0.3)),
              const SizedBox(height: 8),

              // Scheme banner — the deposit isn't ours to release
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: p.blue.withValues(alpha: 0.06),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: p.blue.withValues(alpha: 0.2))),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Icon(Icons.account_balance_outlined, size: 14, color: p.blue),
                    const SizedBox(width: 8),
                    Text(
                      'Deposit held by ${_schemeName(widget.tenancy.depositScheme)}',
                      style: TextStyle(color: p.blue, fontSize: 13, fontWeight: FontWeight.w600)),
                  ]),
                  const SizedBox(height: 4),
                  Text(
                    'You must release the deposit through your scheme — the app records your intention only. '
                    'Log in to ${_schemeName(widget.tenancy.depositScheme)} to process the return.',
                    style: TextStyle(color: p.muted, fontSize: 11, height: 1.4)),
                  if (widget.tenancy.depositRef != null && widget.tenancy.depositRef!.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text('Ref: ${widget.tenancy.depositRef}',
                      style: TextStyle(color: p.sub, fontSize: 11, fontWeight: FontWeight.w600)),
                  ],
                  const SizedBox(height: 10),
                  GestureDetector(
                    onTap: () => _launchScheme(widget.tenancy.depositScheme),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        color: p.blue,
                        borderRadius: BorderRadius.circular(8)),
                      child: Row(mainAxisSize: MainAxisSize.min, children: [
                        const Icon(Icons.open_in_new_rounded, color: Colors.white, size: 13),
                        const SizedBox(width: 6),
                        Text('Open ${_schemeName(widget.tenancy.depositScheme)}',
                          style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600)),
                      ]),
                    ),
                  ),
                ]),
              ),
              const SizedBox(height: 12),

              Text('Record your intention', style: TextStyle(color: p.sub, fontSize: 11, fontWeight: FontWeight.w600, letterSpacing: 0.3)),
              const SizedBox(height: 8),

              _DepositOption(
                label: 'Return in full',
                subtitle: '${fmt.format(deposit)} returned to tenant',
                selected: _depositOption == 0,
                color: p.green,
                onTap: () => setState(() => _depositOption = 0),
                p: p,
              ),
              const SizedBox(height: 8),
              _DepositOption(
                label: 'Partial deduction',
                subtitle: 'Deduct amount for damage / arrears',
                selected: _depositOption == 1,
                color: p.amber,
                onTap: () => setState(() => _depositOption = 1),
                p: p,
              ),
              const SizedBox(height: 8),
              _DepositOption(
                label: 'Retain full deposit',
                subtitle: 'Tenant forfeits entire deposit',
                selected: _depositOption == 2,
                color: p.red,
                onTap: () => setState(() => _depositOption = 2),
                p: p,
              ),

              if (_depositOption == 1) ...[
                const SizedBox(height: 12),
                _InputField(
                  label: 'Deduction amount (£)',
                  controller: _deductionAmountCtrl,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[\d.]'))],
                  hintText: '0.00',
                  p: p,
                  onChange: () => setState(() {}),
                ),
                const SizedBox(height: 8),
                _InputField(
                  label: 'Reason for deduction',
                  controller: _deductionReasonCtrl,
                  hintText: 'e.g. Damage to bedroom carpet, cleaning costs',
                  p: p,
                  maxLines: 3,
                  onChange: () => setState(() {}),
                ),
              ],
            ],

            const SizedBox(height: 20),

            // Warning
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: p.amber.withValues(alpha: 0.06),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: p.amber.withValues(alpha: 0.2))),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Icon(Icons.warning_amber_rounded, size: 14, color: p.amber),
                const SizedBox(width: 8),
                Expanded(child: Text(
                  'This marks the tenancy as ended in Abode. '
                  'You must separately process the deposit through your scheme. '
                  'Ensure a check-out report is completed first.',
                  style: TextStyle(color: p.amber, fontSize: 11, height: 1.5))),
              ]),
            ),
            const SizedBox(height: 20),

            // Submit
            SizedBox(
              width: double.infinity,
              child: GestureDetector(
                onTap: (_canSubmit && !_saving) ? _submit : null,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 150),
                  padding: const EdgeInsets.symmetric(vertical: 15),
                  decoration: BoxDecoration(
                    color: (_canSubmit && !_saving) ? p.red : p.border,
                    borderRadius: BorderRadius.circular(14)),
                  child: Center(child: _saving
                      ? const SizedBox(width: 20, height: 20,
                          child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                      : Text(
                          _endDate == null ? 'Select an end date' : 'End Tenancy',
                          style: TextStyle(
                            color: _canSubmit ? Colors.white : p.muted,
                            fontSize: 15, fontWeight: FontWeight.w700))),
                ),
              ),
            ),
          ]),
        ),
      ),
    );
  }

  String _schemeName(String? scheme) => switch (scheme?.toLowerCase()) {
    'dps'        => 'DPS',
    'mydeposits' => 'mydeposits',
    'tds'        => 'TDS',
    _            => scheme ?? 'your scheme',
  };

  Future<void> _launchScheme(String? scheme) async {
    final url = switch (scheme?.toLowerCase()) {
      'dps'        => 'https://www.depositprotection.com',
      'mydeposits' => 'https://www.mydeposits.co.uk',
      'tds'        => 'https://www.tenancydepositscheme.com',
      _            => 'https://www.gov.uk/tenancy-deposit-protection',
    };
    final uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  Future<void> _submit() async {
    if (_endDate == null) return;
    setState(() => _saving = true);

    final deductionAmount = _depositOption == 1
        ? double.tryParse(_deductionAmountCtrl.text.trim())
        : _depositOption == 2
            ? (widget.tenancy.depositAmount ?? 0)
            : null;

    final ok = await ref.read(endTenancyProvider.notifier).end(
      tenancyGroupId: widget.tenancy.tenancyId,
      endOfTenancyDate: _endDate!.toIso8601String(),
      depositReturned: _depositOption == 0,
      depositDeductionAmount: deductionAmount,
      depositDeductionReason: _depositOption == 1
          ? _deductionReasonCtrl.text.trim()
          : null,
    );

    if (mounted) {
      setState(() => _saving = false);
      if (ok) {
        Navigator.pop(context);
        showAbodeToast(context, 'Tenancy ended');
      } else {
        showAbodeToast(context, 'Failed — please try again', isError: true);
      }
    }
  }
}

class _DepositOption extends StatelessWidget {
  final String label, subtitle;
  final bool selected;
  final Color color;
  final VoidCallback onTap;
  final AbodePalette p;
  const _DepositOption({required this.label, required this.subtitle, required this.selected, required this.color, required this.onTap, required this.p});

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: onTap,
    child: AnimatedContainer(
      duration: const Duration(milliseconds: 150),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: selected ? color.withValues(alpha: 0.06) : p.card,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: selected ? color.withValues(alpha: 0.35) : p.border,
          width: selected ? 1.5 : 0.8)),
      child: Row(children: [
        Container(
          width: 18, height: 18,
          decoration: BoxDecoration(
            color: selected ? color : Colors.transparent,
            shape: BoxShape.circle,
            border: Border.all(color: selected ? color : p.muted, width: 1.5)),
          child: selected ? const Icon(Icons.check, color: Colors.white, size: 11) : null,
        ),
        const SizedBox(width: 12),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label, style: TextStyle(color: p.text, fontSize: 14, fontWeight: FontWeight.w600)),
          Text(subtitle, style: TextStyle(color: p.muted, fontSize: 12)),
        ])),
      ]),
    ),
  );
}

class _InputField extends StatelessWidget {
  final String label, hintText;
  final TextEditingController controller;
  final TextInputType? keyboardType;
  final List<TextInputFormatter>? inputFormatters;
  final int maxLines;
  final AbodePalette p;
  final VoidCallback onChange;
  const _InputField({required this.label, required this.hintText, required this.controller, required this.p, required this.onChange, this.keyboardType, this.inputFormatters, this.maxLines = 1});

  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    Text(label, style: TextStyle(color: p.sub, fontSize: 12, fontWeight: FontWeight.w500)),
    const SizedBox(height: 6),
    TextField(
      controller: controller,
      keyboardType: keyboardType,
      inputFormatters: inputFormatters,
      maxLines: maxLines,
      onChanged: (_) => onChange(),
      style: TextStyle(color: p.text, fontSize: 14),
      decoration: InputDecoration(
        hintText: hintText,
        hintStyle: TextStyle(color: p.muted, fontSize: 14),
        filled: true,
        fillColor: p.card,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: p.border)),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: p.border)),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: p.green, width: 1.5)),
      ),
    ),
  ]);
}
