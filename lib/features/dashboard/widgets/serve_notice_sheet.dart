import 'package:flow_app/core/widgets/abode_date_picker.dart';
import 'package:flow_app/core/widgets/adaptive_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/services/pdf_service.dart';
import '../../../core/theme/app_colors.dart';
import '../models/section8_ground.dart';
import '../models/tenancy.dart';
import '../providers/dashboard_providers.dart';
import 'package:flow_app/core/widgets/abode_toast.dart';

void showServeNoticeSheet(BuildContext context, {required Tenancy tenancy}) {
  showAdaptiveSheet(
    context: context,
    isScrollControlled: true,
    enableDrag: true,
    backgroundColor: Colors.transparent,
    builder: (_) => DraggableScrollableSheet(
      initialChildSize: 0.88,
      minChildSize: 0.0,
      maxChildSize: 0.95,
      expand: false,
      snap: true,
      snapSizes: const [0.88],
      shouldCloseOnMinExtent: true,
      builder: (context, scrollCtrl) => _ServeNoticeSheet(
        tenancy: tenancy,
        scrollController: scrollCtrl,
      ),
    ),
  );
}

// ─── Notice period by ground ──────────────────────────────────────────────────
int _noticeDays(String groundNumber) => switch (groundNumber) {
  '14' || '14A' => 14,
  '8' || '10' || '11' => 28,
  _ => 56, // 2 months for breach / deterioration / false statement
};

Map<String, String> _groundEvidence = {
  '8':  'Rent statements showing ≥2 months arrears at notice date and court hearing.',
  '10': 'Rent statements showing some arrears at notice date.',
  '11': 'Payment history showing persistent late payments (3+ occurrences).',
  '12': 'Copy of tenancy agreement and evidence of specific breach.',
  '13': 'Dated photos of property condition, inspection reports.',
  '14': 'Written complaints from neighbours, police reports, witness statements.',
  '14A':'Evidence of domestic violence — court order or police report.',
  '17': 'Evidence of the false statement that induced the tenancy.',
};

// ─── Sheet ────────────────────────────────────────────────────────────────────
class _ServeNoticeSheet extends ConsumerStatefulWidget {
  final Tenancy tenancy;
  final ScrollController scrollController;
  const _ServeNoticeSheet({required this.tenancy, required this.scrollController});
  @override
  ConsumerState<_ServeNoticeSheet> createState() => _State();
}

class _State extends ConsumerState<_ServeNoticeSheet> {
  bool _isSection8 = true;
  String? _selectedGround;
  DateTime? _vacateDate;
  final _notesCtrl = TextEditingController();
  final _arrearsCtrl = TextEditingController();
  bool _saving = false;
  bool _generatingPdf = false;

  @override
  void dispose() {
    _notesCtrl.dispose();
    _arrearsCtrl.dispose();
    super.dispose();
  }

  int get _minDays => _selectedGround != null ? _noticeDays(_selectedGround!) : 28;
  DateTime get _minDate => DateTime.now().add(Duration(days: _minDays));

  String get _minNoticeLabel {
    if (!_isSection8) return 'Any agreed date';
    if (_selectedGround == null) return 'Select a ground first';
    return 'Minimum ${_minDays == 14 ? '2 weeks' : _minDays == 28 ? '4 weeks' : '2 months'} from today';
  }

  bool get _isArrearsGround =>
      _selectedGround == '8' || _selectedGround == '10' || _selectedGround == '11';

  bool get _canSubmit {
    if (_saving) return false;
    if (_vacateDate == null) return false;
    if (_isSection8 && _selectedGround == null) return false;
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final p = AbodePalette.of(context);
    return Container(
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          controller: widget.scrollController,
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [

            // Header
            Row(children: [
              Container(width: 40, height: 40,
                decoration: BoxDecoration(
                  color: p.amber.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12)),
                child: Icon(Icons.gavel_rounded, color: p.amber, size: 20)),
              const SizedBox(width: 12),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Serve Notice', style: TextStyle(color: p.text, fontSize: 18, fontWeight: FontWeight.w700)),
                Text(widget.tenancy.shortAddress, style: TextStyle(color: p.muted, fontSize: 12),
                  maxLines: 1, overflow: TextOverflow.ellipsis),
              ])),
            ]),
            const SizedBox(height: 16),

            // RRA note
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
                  'Section 21 (no-fault eviction) is abolished under the Renters\' Rights Act 2024. '
                  'All possession notices must now use Section 8 with valid grounds.',
                  style: TextStyle(color: p.blue, fontSize: 11, height: 1.5))),
              ]),
            ),
            const SizedBox(height: 20),

            // Notice type toggle
            Text('Notice type', style: TextStyle(color: p.sub, fontSize: 12, fontWeight: FontWeight.w600, letterSpacing: 0.3)),
            const SizedBox(height: 8),
            Row(children: [
              Expanded(child: _TypeTile(
                label: 'Section 8',
                sub: 'Grounds-based possession',
                icon: Icons.gavel_rounded,
                selected: _isSection8,
                color: p.amber,
                p: p,
                onTap: () => setState(() { _isSection8 = true; _vacateDate = null; }),
              )),
              const SizedBox(width: 8),
              Expanded(child: _TypeTile(
                label: 'Informal',
                sub: 'Non-legal notice only',
                icon: Icons.mail_outline_rounded,
                selected: !_isSection8,
                color: p.sub,
                p: p,
                onTap: () => setState(() { _isSection8 = false; _selectedGround = null; _vacateDate = null; }),
              )),
            ]),

            // Informal notice disclaimer
            if (!_isSection8) ...[
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: p.amber.withValues(alpha: 0.06),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: p.amber.withValues(alpha: 0.25)),
                ),
                child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Icon(Icons.warning_amber_rounded, color: p.amber, size: 15),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Informal notices have no legal force under UK tenancy law. '
                      'They cannot be used to recover possession of a property. '
                      'Use Section 8 for any formal eviction proceedings.',
                      style: TextStyle(color: p.sub, fontSize: 12, height: 1.4),
                    ),
                  ),
                ]),
              ),
            ],
            const SizedBox(height: 20),

            // Section 8 grounds picker
            if (_isSection8) ...[
              Text('Ground', style: TextStyle(color: p.sub, fontSize: 12, fontWeight: FontWeight.w600, letterSpacing: 0.3)),
              const SizedBox(height: 8),
              ...kSection8Grounds.entries.map((entry) {
                final gNum = entry.key;
                final gData = entry.value;
                final isSelected = _selectedGround == gNum;
                final isMandatory = gData['type'] == 'mandatory';
                return GestureDetector(
                  onTap: () => setState(() {
                    _selectedGround = gNum;
                    _vacateDate = null;
                  }),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 150),
                    margin: const EdgeInsets.only(bottom: 6),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: isSelected ? p.amber.withValues(alpha: 0.06) : p.card,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: isSelected ? p.amber.withValues(alpha: 0.4) : p.border,
                        width: isSelected ? 1.5 : 0.8)),
                    child: Row(children: [
                      Container(
                        width: 18, height: 18,
                        decoration: BoxDecoration(
                          color: isSelected ? p.amber : Colors.transparent,
                          shape: BoxShape.circle,
                          border: Border.all(color: isSelected ? p.amber : p.muted)),
                        child: isSelected
                            ? const Icon(Icons.check, color: Colors.white, size: 11)
                            : null,
                      ),
                      const SizedBox(width: 10),
                      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Row(children: [
                          Expanded(
                            child: Text(gData['label']!,
                              style: TextStyle(color: p.text, fontSize: 13, fontWeight: FontWeight.w600)),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: (isMandatory ? p.red : p.sub).withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(4)),
                            child: Text(
                              isMandatory ? 'Mandatory' : 'Discretionary',
                              style: TextStyle(
                                color: isMandatory ? p.red : p.sub,
                                fontSize: 9, fontWeight: FontWeight.w700))),
                        ]),
                        if (isSelected) ...[
                          const SizedBox(height: 4),
                          Text(
                            'Evidence needed: ${_groundEvidence[gNum] ?? "See legal guidance."}',
                            style: TextStyle(color: p.muted, fontSize: 11, height: 1.4)),
                          const SizedBox(height: 3),
                          Text(
                            'Min. notice: ${_minDays == 14 ? '2 weeks' : _minDays == 28 ? '4 weeks' : '2 months'}',
                            style: TextStyle(color: p.amber, fontSize: 11, fontWeight: FontWeight.w600)),
                        ],
                      ])),
                    ]),
                  ),
                );
              }),
              const SizedBox(height: 8),

              // Arrears amount if relevant ground
              if (_isArrearsGround) ...[
                Text('Arrears amount (£)', style: TextStyle(color: p.sub, fontSize: 12, fontWeight: FontWeight.w600, letterSpacing: 0.3)),
                const SizedBox(height: 8),
                TextField(
                  controller: _arrearsCtrl,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  style: TextStyle(color: p.text, fontSize: 14),
                  decoration: InputDecoration(
                    prefixText: '£ ',
                    prefixStyle: TextStyle(color: p.muted, fontSize: 14),
                    hintText: '0.00',
                    hintStyle: TextStyle(color: p.muted),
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
                      borderSide: BorderSide(color: p.amber, width: 1.5)),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    isDense: true,
                  ),
                ),
                const SizedBox(height: 16),
              ],
            ],

            // Vacate / court date
            Text(
              _isSection8 ? 'Earliest court date' : 'Requested vacate date',
              style: TextStyle(color: p.sub, fontSize: 12, fontWeight: FontWeight.w600, letterSpacing: 0.3)),
            const SizedBox(height: 4),
            Text(_minNoticeLabel, style: TextStyle(color: p.muted, fontSize: 11)),
            const SizedBox(height: 8),
            GestureDetector(
              onTap: (_isSection8 && _selectedGround == null) ? null : () async {
                final min = _isSection8 ? _minDate : DateTime.now();
                final picked = await showAbodeDatePicker(
                  context,
                  initialDate: min,
                  firstDate: min,
                  lastDate: DateTime.now().add(const Duration(days: 730)),
                );
                if (picked != null) setState(() => _vacateDate = picked);
              },
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                decoration: BoxDecoration(
                  color: p.card,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: _vacateDate != null
                        ? p.amber.withValues(alpha: 0.4)
                        : (_isSection8 && _selectedGround == null)
                            ? p.border.withValues(alpha: 0.4)
                            : p.border)),
                child: Row(children: [
                  Icon(Icons.calendar_today_outlined, size: 16,
                    color: _vacateDate != null ? p.amber : (_isSection8 && _selectedGround == null) ? p.muted.withValues(alpha: 0.4) : p.muted),
                  const SizedBox(width: 10),
                  Text(
                    _vacateDate != null
                        ? DateFormat('d MMMM yyyy').format(_vacateDate!)
                        : _isSection8 && _selectedGround == null
                            ? 'Select a ground first'
                            : 'Select date',
                    style: TextStyle(
                      color: _vacateDate != null
                          ? p.text
                          : (_isSection8 && _selectedGround == null)
                              ? p.muted.withValues(alpha: 0.4)
                              : p.muted,
                      fontSize: 14, fontWeight: FontWeight.w500)),
                ]),
              ),
            ),
            const SizedBox(height: 16),

            // Notes
            Text('Notes (optional)', style: TextStyle(color: p.sub, fontSize: 12, fontWeight: FontWeight.w600, letterSpacing: 0.3)),
            const SizedBox(height: 8),
            TextField(
              controller: _notesCtrl,
              maxLines: 3,
              style: TextStyle(color: p.text, fontSize: 13),
              decoration: InputDecoration(
                hintText: 'Supporting evidence summary, reference numbers…',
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
                  borderSide: BorderSide(color: p.amber, width: 1.5)),
                contentPadding: const EdgeInsets.all(12),
                isDense: true,
              ),
            ),
            const SizedBox(height: 16),

            // Legal warning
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
                  'Serving notice starts a legal process. The notice must be served correctly '
                  '(in writing, correct address, correct method). Seek legal advice if unsure.\n\n'
                  'For informational purposes only. Abode is a software tool and does not '
                  'provide legal advice. This document does not constitute legal advice and '
                  'should not be relied upon as a substitute for independent legal counsel.',
                  style: TextStyle(color: p.amber, fontSize: 11, height: 1.5))),
              ]),
            ),
            const SizedBox(height: 20),

            // Download PDF
            if (_isSection8 && _canSubmit) ...[
              SizedBox(
                width: double.infinity,
                child: GestureDetector(
                  onTap: _generatingPdf ? null : _downloadPdf,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 150),
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    decoration: BoxDecoration(
                      color: p.amber.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: p.amber.withValues(alpha: 0.35))),
                    child: Center(child: _generatingPdf
                        ? SizedBox(width: 16, height: 16,
                            child: CircularProgressIndicator(color: p.amber, strokeWidth: 2))
                        : Row(mainAxisSize: MainAxisSize.min, children: [
                            Icon(Icons.download_rounded, size: 16, color: p.amber),
                            const SizedBox(width: 8),
                            Text('Download PDF',
                              style: TextStyle(color: p.amber, fontSize: 14, fontWeight: FontWeight.w600)),
                          ])),
                  ),
                ),
              ),
              const SizedBox(height: 10),
            ],

            // Submit
            SizedBox(
              width: double.infinity,
              child: GestureDetector(
                onTap: _canSubmit ? _submit : null,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 150),
                  padding: const EdgeInsets.symmetric(vertical: 15),
                  decoration: BoxDecoration(
                    color: _canSubmit ? p.amber : p.border,
                    borderRadius: BorderRadius.circular(14)),
                  child: Center(child: _saving
                      ? const SizedBox(width: 20, height: 20,
                          child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                      : Text(
                          !_canSubmit && _isSection8 && _selectedGround == null
                              ? 'Select a ground'
                              : _vacateDate == null
                                  ? 'Select a date'
                                  : 'Serve Notice',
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

  Future<void> _downloadPdf() async {
    if (!_canSubmit || _selectedGround == null || _vacateDate == null) return;
    setState(() => _generatingPdf = true);
    try {
      final profile = ref.read(currentProfileProvider).valueOrNull;
      final gData   = kSection8Grounds[_selectedGround!]!;
      final bytes   = await PdfService.section8Notice(
        tenantName:        widget.tenancy.tenant?.fullName ?? 'Tenant',
        landlordName:      profile?.fullName ?? 'Landlord',
        propertyAddress:   widget.tenancy.addressOneLiner,
        groundNumber:      _selectedGround!,
        groundDescription: gData['label']!,
        groundType:        gData['type']!,
        noticeDate:        DateTime.now(),
        courtDate:         _vacateDate!,
        arrearsAmount:     _isArrearsGround && _arrearsCtrl.text.isNotEmpty
                               ? '£${_arrearsCtrl.text}'
                               : null,
        notes:             _notesCtrl.text.trim().isEmpty ? null : _notesCtrl.text.trim(),
      );
      await PdfService.shareOrPrint(bytes, 'section8_notice_${widget.tenancy.id}.pdf');
    } finally {
      if (mounted) setState(() => _generatingPdf = false);
    }
  }

  Future<void> _submit() async {
    if (!_canSubmit) return;
    setState(() => _saving = true);

    bool ok;
    if (_isSection8) {
      final gData = kSection8Grounds[_selectedGround!]!;
      ok = await ref.read(serveSection8NoticeProvider.notifier).serve(
        tenancyId: widget.tenancy.id,
        tenancyGroupId: widget.tenancy.tenancyId,
        groundNumber: _selectedGround!,
        groundType: gData['type']!,
        description: gData['label']!,
        vacateDate: _vacateDate!,
        arrearsAmount: _isArrearsGround && _arrearsCtrl.text.isNotEmpty
            ? double.tryParse(_arrearsCtrl.text)
            : null,
        notes: _notesCtrl.text.trim().isEmpty ? null : _notesCtrl.text.trim(),
      );
    } else {
      ok = await ref.read(serveNoticeProvider.notifier).serve(
        tenancyGroupId: widget.tenancy.tenancyId,
        noticeType: 'informal',
        vacateDate: _vacateDate!.toIso8601String(),
      );
    }

    if (mounted) {
      setState(() => _saving = false);
      if (ok) {
        Navigator.pop(context);
        showAbodeToast(context, 'Notice served and recorded');
      } else {
        showAbodeToast(context, 'Failed — please try again', isError: true);
      }
    }
  }
}

// ─── Type tile ────────────────────────────────────────────────────────────────
class _TypeTile extends StatelessWidget {
  final String label, sub;
  final IconData icon;
  final bool selected;
  final Color color;
  final AbodePalette p;
  final VoidCallback onTap;
  const _TypeTile({
    required this.label, required this.sub, required this.icon,
    required this.selected, required this.color, required this.p, required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: selected ? color.withValues(alpha: 0.06) : p.card,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected ? color.withValues(alpha: 0.4) : p.border,
            width: selected ? 1.5 : 0.8)),
        child: Row(children: [
          Icon(icon, size: 16, color: selected ? color : p.muted),
          const SizedBox(width: 8),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(label, style: TextStyle(color: selected ? color : p.text, fontSize: 13, fontWeight: FontWeight.w600)),
            Text(sub, style: TextStyle(color: p.muted, fontSize: 11)),
          ])),
        ]),
      ),
    );
  }
}
