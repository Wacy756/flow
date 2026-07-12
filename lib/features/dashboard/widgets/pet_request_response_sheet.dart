import 'package:flow_app/core/widgets/adaptive_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../models/pet_request.dart';
import '../models/tenancy.dart';
import '../providers/dashboard_providers.dart';
import 'package:flow_app/core/widgets/abode_toast.dart';

void showPetRequestResponseSheet(
  BuildContext context, {
  required PetRequest request,
  required Tenancy tenancy,
}) {
  showAdaptiveSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _PetResponseSheet(request: request, tenancy: tenancy),
  );
}

// Permitted refusal grounds under the Renters' Rights Act 2025
const _kRefusalGrounds = [
  'The head lease or superior landlord prohibits pets',
  'The property is unsuitable for the pet due to size or layout',
  'The property is a listed building or in a conservation area where damage cannot be repaired',
  'The number of pets requested would be disproportionate to the property size',
  'Another occupant has a severe allergy to the type of pet requested',
  'The pet poses a proven risk to neighbours or other occupants',
  'Other — see notes below',
];

enum _Response { approve, conditional, refuse }

class _PetResponseSheet extends ConsumerStatefulWidget {
  final PetRequest request;
  final Tenancy tenancy;
  const _PetResponseSheet({required this.request, required this.tenancy});
  @override
  ConsumerState<_PetResponseSheet> createState() => _State();
}

class _State extends ConsumerState<_PetResponseSheet> {
  _Response _response = _Response.approve;
  String? _selectedGround;
  final _groundNotesCtrl = TextEditingController();
  final _conditionsCtrl  = TextEditingController();
  bool _saving = false;

  @override
  void dispose() {
    _groundNotesCtrl.dispose();
    _conditionsCtrl.dispose();
    super.dispose();
  }

  String get _refusalReason => _selectedGround != null
      ? (_selectedGround == 'Other — see notes below'
          ? _groundNotesCtrl.text.trim()
          : '$_selectedGround${_groundNotesCtrl.text.trim().isNotEmpty ? ". ${_groundNotesCtrl.text.trim()}" : ""}')
      : '';

  bool get _canSubmit {
    if (_saving) return false;
    if (_response == _Response.refuse) {
      if (_selectedGround == null) return false;
      if (_selectedGround == 'Other — see notes below' && _groundNotesCtrl.text.trim().isEmpty) return false;
    }
    return true;
  }

  String get _statusValue => switch (_response) {
    _Response.approve     => 'approved',
    _Response.conditional => 'conditionally_approved',
    _Response.refuse      => 'refused',
  };

  @override
  Widget build(BuildContext context) {
    final p = AbodePalette.of(context);
    final req = widget.request;
    final daysLeft = req.daysUntilDeadline;
    final isOverdue = req.isOverdue;
    final deadlineColor = isOverdue ? p.red : daysLeft <= 7 ? p.amber : p.sub;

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

            // Pet header
            Row(children: [
              Container(width: 48, height: 48,
                decoration: BoxDecoration(
                  color: p.card,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: p.border)),
                child: Center(child: Text(req.petEmoji, style: const TextStyle(fontSize: 24)))),
              const SizedBox(width: 14),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(
                  req.petName != null && req.petName!.isNotEmpty
                      ? '${req.petName} the ${req.petBreed}'
                      : req.petBreed.isNotEmpty ? req.petBreed : req.petType,
                  style: TextStyle(color: p.text, fontSize: 16, fontWeight: FontWeight.w700)),
                Text(widget.tenancy.shortAddress, style: TextStyle(color: p.muted, fontSize: 12),
                  maxLines: 1, overflow: TextOverflow.ellipsis),
              ])),
            ]),
            const SizedBox(height: 16),

            // Deadline banner
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: deadlineColor.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: deadlineColor.withValues(alpha: 0.25))),
              child: Row(children: [
                Icon(
                  isOverdue ? Icons.warning_rounded : Icons.schedule_rounded,
                  size: 14, color: deadlineColor),
                const SizedBox(width: 8),
                Expanded(child: Text(
                  isOverdue
                      ? 'Response deadline passed ${(-daysLeft).abs()} days ago. '
                        'Silence may be treated as approval under the Renters\' Rights Act.'
                      : daysLeft == 0
                          ? 'Response required today.'
                          : 'You must respond within $daysLeft day${daysLeft == 1 ? "" : "s"}. '
                            'Silence after 42 days = automatic approval.',
                  style: TextStyle(color: deadlineColor, fontSize: 12, height: 1.4))),
              ]),
            ),
            const SizedBox(height: 20),

            // Pet details
            if (req.petDescription != null && req.petDescription!.isNotEmpty) ...[
              Text('About the pet', style: TextStyle(color: p.sub, fontSize: 12, fontWeight: FontWeight.w600, letterSpacing: 0.3)),
              const SizedBox(height: 6),
              Text(req.petDescription!, style: TextStyle(color: p.text, fontSize: 13, height: 1.5)),
              const SizedBox(height: 16),
            ],

            // Response selector
            Text('Your response', style: TextStyle(color: p.sub, fontSize: 12, fontWeight: FontWeight.w600, letterSpacing: 0.3)),
            const SizedBox(height: 8),
            ..._Response.values.map((r) => GestureDetector(
              onTap: () => setState(() => _response = r),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 150),
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: _response == r ? _responseColor(r, p).withValues(alpha: 0.06) : p.card,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: _response == r ? _responseColor(r, p).withValues(alpha: 0.4) : p.border,
                    width: _response == r ? 1.5 : 0.8)),
                child: Row(children: [
                  Container(
                    width: 18, height: 18,
                    decoration: BoxDecoration(
                      color: _response == r ? _responseColor(r, p) : Colors.transparent,
                      shape: BoxShape.circle,
                      border: Border.all(color: _response == r ? _responseColor(r, p) : p.muted)),
                    child: _response == r
                        ? const Icon(Icons.check, color: Colors.white, size: 11)
                        : null,
                  ),
                  const SizedBox(width: 12),
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(_responseLabel(r), style: TextStyle(
                      color: _response == r ? _responseColor(r, p) : p.text,
                      fontSize: 14, fontWeight: FontWeight.w600)),
                    Text(_responseSub(r), style: TextStyle(color: p.muted, fontSize: 12)),
                  ])),
                ]),
              ),
            )),
            const SizedBox(height: 8),

            // Refuse reason (required) — permitted grounds picker
            if (_response == _Response.refuse) ...[
              Text('Reason for refusal *', style: TextStyle(color: p.sub, fontSize: 12, fontWeight: FontWeight.w600, letterSpacing: 0.3)),
              const SizedBox(height: 4),
              Text('Select a permitted ground under the Renters\' Rights Act 2025. Blanket refusals are unlawful.',
                style: TextStyle(color: p.muted, fontSize: 11)),
              const SizedBox(height: 10),
              ..._kRefusalGrounds.map((ground) => GestureDetector(
                onTap: () => setState(() => _selectedGround = ground),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 120),
                  margin: const EdgeInsets.only(bottom: 6),
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  decoration: BoxDecoration(
                    color: _selectedGround == ground ? p.red.withValues(alpha: 0.06) : p.card,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: _selectedGround == ground ? p.red.withValues(alpha: 0.4) : p.border,
                      width: _selectedGround == ground ? 1.5 : 0.8)),
                  child: Row(children: [
                    Container(
                      width: 16, height: 16,
                      decoration: BoxDecoration(
                        color: _selectedGround == ground ? p.red : Colors.transparent,
                        shape: BoxShape.circle,
                        border: Border.all(color: _selectedGround == ground ? p.red : p.muted)),
                      child: _selectedGround == ground
                          ? const Icon(Icons.check, color: Colors.white, size: 10)
                          : null,
                    ),
                    const SizedBox(width: 10),
                    Expanded(child: Text(ground,
                      style: TextStyle(
                        color: _selectedGround == ground ? p.text : p.sub,
                        fontSize: 13, fontWeight: _selectedGround == ground ? FontWeight.w600 : FontWeight.w400))),
                  ]),
                ),
              )),
              const SizedBox(height: 8),
              TextField(
                controller: _groundNotesCtrl,
                maxLines: 2,
                style: TextStyle(color: p.text, fontSize: 13),
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  hintText: _selectedGround == 'Other — see notes below'
                      ? 'Describe the specific reason…'
                      : 'Optional additional detail…',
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
                    borderSide: BorderSide(color: p.red, width: 1.5)),
                  contentPadding: const EdgeInsets.all(12),
                  isDense: true,
                ),
              ),
              const SizedBox(height: 12),
            ],

            // Conditions (optional for conditional approval)
            if (_response == _Response.conditional) ...[
              Text('Conditions', style: TextStyle(color: p.sub, fontSize: 12, fontWeight: FontWeight.w600, letterSpacing: 0.3)),
              const SizedBox(height: 8),
              TextField(
                controller: _conditionsCtrl,
                maxLines: 3,
                style: TextStyle(color: p.text, fontSize: 13),
                decoration: InputDecoration(
                  hintText: 'e.g. Pet insurance required, additional deposit of £200…',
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
              const SizedBox(height: 12),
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
                    color: _canSubmit ? _responseColor(_response, p) : p.border,
                    borderRadius: BorderRadius.circular(14)),
                  child: Center(child: _saving
                      ? const SizedBox(width: 20, height: 20,
                          child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                      : Text(
                          _canSubmit
                              ? 'Send Response'
                              : 'Enter a reason to continue',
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

  Color _responseColor(_Response r, AbodePalette p) => switch (r) {
    _Response.approve     => p.green,
    _Response.conditional => p.amber,
    _Response.refuse      => p.red,
  };

  String _responseLabel(_Response r) => switch (r) {
    _Response.approve     => 'Approve',
    _Response.conditional => 'Conditionally approve',
    _Response.refuse      => 'Refuse',
  };

  String _responseSub(_Response r) => switch (r) {
    _Response.approve     => 'Pet is welcome — no conditions',
    _Response.conditional => 'Approved subject to conditions (e.g. insurance, deposit)',
    _Response.refuse      => 'Refused — valid reason required',
  };

  Future<void> _submit() async {
    if (!_canSubmit) return;
    setState(() => _saving = true);
    final ok = await ref.read(respondToPetRequestProvider.notifier).respond(
      requestId: widget.request.id,
      tenancyId: widget.tenancy.tenancyId,
      status: _statusValue,
      refusalReason: _response == _Response.refuse ? _refusalReason : null,
      conditions: _response == _Response.conditional ? _conditionsCtrl.text.trim() : null,
    );
    if (mounted) {
      setState(() => _saving = false);
      if (ok) {
        Navigator.pop(context);
        showAbodeToast(context, 'Pet request — ${_responseLabel(_response)}d');
      } else {
        showAbodeToast(context, 'Failed — please try again', isError: true);
      }
    }
  }
}
