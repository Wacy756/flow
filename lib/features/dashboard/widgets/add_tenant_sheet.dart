import 'package:flow_app/core/widgets/adaptive_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/supabase/supabase_client.dart';
import '../../../core/theme/app_colors.dart';
import '../models/property_record.dart';
import '../providers/dashboard_providers.dart';
import 'package:flow_app/core/widgets/abode_toast.dart';

/// Shows the two-option sheet for adding a tenant to a vacant property.
void showAddTenantSheet(BuildContext context, {required PropertyRecord property}) {
  showAdaptiveSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _AddTenantSheet(property: property),
  );
}

class _AddTenantSheet extends ConsumerStatefulWidget {
  final PropertyRecord property;
  const _AddTenantSheet({required this.property});

  @override
  ConsumerState<_AddTenantSheet> createState() => _AddTenantSheetState();
}

class _AddTenantSheetState extends ConsumerState<_AddTenantSheet> {
  AbodePalette get p => AbodePalette.of(context);

  @override
  Widget build(BuildContext context) {
    return AnimatedPadding(
      duration: const Duration(milliseconds: 200),
      padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom),
      child: Container(
        decoration: BoxDecoration(
          color: p.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: SafeArea(
          top: false,
          child: _SendOfferForm(property: widget.property),
        ),
      ),
    );
  }
}


// ─── Mode 1: send invite ───────────────────────────────────────────────────────
class _SendOfferForm extends ConsumerStatefulWidget {
  final PropertyRecord property;
  const _SendOfferForm({required this.property});

  @override
  ConsumerState<_SendOfferForm> createState() => _SendOfferFormState();
}

class _SendOfferFormState extends ConsumerState<_SendOfferForm> {
  AbodePalette get p => AbodePalette.of(context);
  static const _accent = Color(0xFF3B82F6);

  final _emailCtrl = TextEditingController();
  final _rentCtrl  = TextEditingController();
  int? _depositWeeks; // 1-5 or 1-6
  bool _saving = false;

  double? get _rentValue => double.tryParse(_rentCtrl.text.trim().replaceAll(',', ''));
  double? get _annualRent => _rentValue != null ? _rentValue! * 12 : null;
  int get _maxWeeks => (_annualRent != null && _annualRent! >= 50000) ? 6 : 5;
  double? get _weeklyRent => _rentValue != null ? _rentValue! * 12 / 52 : null;
  double? get _depositAmount => (_weeklyRent != null && _depositWeeks != null)
      ? _weeklyRent! * _depositWeeks!
      : null;

  @override
  void dispose() {
    _emailCtrl.dispose();
    _rentCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Handle + back
          Row(children: [
            GestureDetector(
              onTap: () => Navigator.of(context).pop(),
              child: Icon(Icons.arrow_back_ios_new_rounded,
                  size: 18, color: p.text),
            ),
          ]),
          const SizedBox(height: 20),

          Text('Invite tenant to apply',
              style: TextStyle(
                  color: p.text, fontSize: 20, fontWeight: FontWeight.w800,
                  letterSpacing: -0.3)),
          const SizedBox(height: 4),
          Text(widget.property.addressLine1,
              style: TextStyle(color: p.sub, fontSize: 13)),
          const SizedBox(height: 8),

          // Info note
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: _accent.withValues(alpha: 0.07),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: _accent.withValues(alpha: 0.15)),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.info_outline_rounded, size: 14, color: _accent),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'The tenant will complete their own application — employment, income, and preferred move-in date — for you to review.',
                    style: TextStyle(color: _accent, fontSize: 12, height: 1.4),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          // RRA: all tenancies are periodic
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFF22C55E).withValues(alpha: 0.06),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: const Color(0xFF22C55E).withValues(alpha: 0.2)),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.loop_rounded, size: 14, color: Color(0xFF22C55E)),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Under the Renters\' Rights Act 2025, all new tenancies are periodic (rolling monthly). Fixed terms are no longer permitted.',
                    style: TextStyle(color: const Color(0xFF22C55E).withValues(alpha: 0.9), fontSize: 12, height: 1.4),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          _FieldLabel('TENANT EMAIL', p),
          const SizedBox(height: 6),
          _Field(
            controller: _emailCtrl,
            hint: 'tenant@email.com',
            type: TextInputType.emailAddress,
            accent: _accent, p: p,
          ),
          const SizedBox(height: 14),

          _FieldLabel('ASKING MONTHLY RENT', p),
          const SizedBox(height: 6),
          _Field(
            controller: _rentCtrl,
            hint: 'e.g. 1,500',
            type: TextInputType.number,
            prefix: '£',
            accent: _accent, p: p,
            onChanged: (_) => setState(() { _depositWeeks = null; }),
          ),
          const SizedBox(height: 14),

          _FieldLabel('DEPOSIT (WEEKS\' RENT)', p),
          const SizedBox(height: 4),
          Text(
            _annualRent != null && _annualRent! >= 50000
                ? 'Annual rent ≥ £50,000 — up to 6 weeks permitted (Tenant Fees Act 2019)'
                : 'Capped at 5 weeks\' rent (Tenant Fees Act 2019)',
            style: TextStyle(color: p.muted, fontSize: 11),
          ),
          const SizedBox(height: 8),
          if (_rentValue == null)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: p.card,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: p.border),
              ),
              child: Text('Enter monthly rent above to set deposit',
                  style: TextStyle(color: p.muted, fontSize: 13)),
            )
          else
            Wrap(
              spacing: 8, runSpacing: 8,
              children: List.generate(_maxWeeks, (i) {
                final weeks = i + 1;
                final amount = _weeklyRent! * weeks;
                final selected = _depositWeeks == weeks;
                return GestureDetector(
                  onTap: () => setState(() => _depositWeeks = weeks),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 120),
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    decoration: BoxDecoration(
                      color: selected ? _accent.withValues(alpha: 0.1) : p.card,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: selected ? _accent.withValues(alpha: 0.5) : p.border,
                        width: selected ? 1.5 : 0.8,
                      ),
                    ),
                    child: Column(children: [
                      Text('$weeks ${weeks == 1 ? 'week' : 'weeks'}',
                          style: TextStyle(
                            color: selected ? _accent : p.text,
                            fontSize: 13, fontWeight: FontWeight.w600,
                          )),
                      Text('£${amount.toStringAsFixed(0)}',
                          style: TextStyle(
                            color: selected ? _accent : p.muted,
                            fontSize: 11,
                          )),
                    ]),
                  ),
                );
              }),
            ),
          if (_depositAmount != null) ...[
            const SizedBox(height: 8),
            Text('Deposit: £${_depositAmount!.toStringAsFixed(0)}',
                style: TextStyle(color: p.sub, fontSize: 12, fontWeight: FontWeight.w500)),
          ],
          const SizedBox(height: 24),

          SizedBox(
            width: double.infinity,
            height: 52,
            child: GestureDetector(
              onTap: _canSend ? _sendInvite : null,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 150),
                decoration: BoxDecoration(
                  color: _canSend ? _accent : p.border,
                  borderRadius: BorderRadius.circular(14),
                  boxShadow: _canSend ? [BoxShadow(
                    color: _accent.withValues(alpha: 0.3),
                    blurRadius: 16, offset: const Offset(0, 4),
                  )] : null,
                ),
                alignment: Alignment.center,
                child: _saving
                    ? const SizedBox(
                        width: 20, height: 20,
                        child: CircularProgressIndicator(
                            color: Colors.white, strokeWidth: 2))
                    : Text(
                        _rentValue == null
                            ? 'Enter rent amount'
                            : _depositWeeks == null
                                ? 'Select deposit weeks'
                                : 'Send invite',
                        style: TextStyle(
                            color: _canSend ? Colors.white : p.muted,
                            fontSize: 16,
                            fontWeight: FontWeight.w700)),
              ),
            ),
          ),
        ],
      ),
    );
  }

  bool get _canSend =>
      _emailCtrl.text.trim().isNotEmpty &&
      _rentValue != null &&
      _depositWeeks != null &&
      !_saving;

  Future<void> _sendInvite() async {
    if (!_canSend) return;
    setState(() => _saving = true);
    try {
      final user = supabase.auth.currentUser!;
      final rent = _rentValue!;
      final deposit = _depositAmount!;

      // Create tenancy in pending state — tenant will complete their offer form.
      // tenancy_id is populated by a DB trigger (defaults to the new row's id).
      final result = await supabase.from('tenancies').insert({
        'landlord_id': user.id,
        'property_id': widget.property.id,
        'address_line_1': widget.property.addressLine1,
        'postcode': widget.property.postcode,
        'property_type': widget.property.propertyType,
        'num_bedrooms': widget.property.numBedrooms,
        'monthly_rent': rent,
        'deposit_amount': deposit,
        'status': 'pending',
        'referencing_status': 'not_started',
        'invited_email': _emailCtrl.text.trim().toLowerCase(),
      }).select('id').single();

      // Ensure tenancy_id matches the new row's id (in case no DB trigger exists)
      final newId = result['id'] as String;
      await supabase
          .from('tenancies')
          .update({'tenancy_id': newId})
          .eq('id', newId);

      ref.invalidate(landlordTenanciesProvider);
      ref.invalidate(landlordPropertiesProvider);

      if (mounted) {
        Navigator.of(context).pop();
        showAbodeToast(context, 'Invite sent to ${_emailCtrl.text.trim()}');
      }
    } catch (e) {
      if (mounted) {
        setState(() => _saving = false);
        showAbodeToast(context, e.toString(), isError: true);
      }
    }
  }
}


// ─── Shared helpers ────────────────────────────────────────────────────────────
class _FieldLabel extends StatelessWidget {
  final String label;
  final AbodePalette p;
  const _FieldLabel(this.label, this.p);

  @override
  Widget build(BuildContext context) {
    final pal = AbodePalette.of(context);
    return Text(label,
        style: TextStyle(
            color: pal.sub,
            fontSize: 11,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.4));
  }
}

class _Field extends StatelessWidget {
  final TextEditingController controller;
  final String hint;
  final TextInputType? type;
  final String? prefix;
  final Color accent;
  final AbodePalette p;
  final ValueChanged<String>? onChanged;

  const _Field({
    required this.controller,
    required this.hint,
    required this.accent,
    required this.p,
    this.type,
    this.prefix,
    this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final pal = AbodePalette.of(context);
    return TextField(
      controller: controller,
      keyboardType: type,
      onChanged: onChanged,
      style: TextStyle(color: pal.text, fontSize: 15),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: TextStyle(color: pal.muted, fontSize: 15),
        prefixText: prefix,
        prefixStyle: TextStyle(color: pal.sub, fontSize: 15),
        filled: true,
        fillColor: pal.card,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: pal.border)),
        enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: pal.border)),
        focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: accent, width: 2)),
      ),
    );
  }
}
