import 'package:flow_app/core/widgets/adaptive_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../models/tenancy.dart';
import '../providers/agent_providers.dart';
import 'package:flow_app/core/widgets/abode_toast.dart';

const _amber = Color(0xFFFBBF24);
const _green = Color(0xFF22C55E);
const _red   = Color(0xFFEF4444);

void showAgentTenancyDetailSheet(
    BuildContext context, Tenancy tenancy, VoidCallback onSaved) {
  showAdaptiveSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _AgentTenancyDetailSheet(
      tenancy: tenancy,
      onSaved: onSaved,
    ),
  );
}

class _AgentTenancyDetailSheet extends ConsumerStatefulWidget {
  final Tenancy tenancy;
  final VoidCallback onSaved;
  const _AgentTenancyDetailSheet(
      {required this.tenancy, required this.onSaved});

  @override
  ConsumerState<_AgentTenancyDetailSheet> createState() =>
      _AgentTenancyDetailSheetState();
}

class _AgentTenancyDetailSheetState
    extends ConsumerState<_AgentTenancyDetailSheet> {
  // ── local state ──────────────────────────────────────────────────────────
  final _titleCtrl = TextEditingController();
  final _descCtrl  = TextEditingController();
  String? _category;
  bool _isAwaabs   = false;
  bool _isEmergency = false;
  bool _saving     = false;

  String get _tenancyId => widget.tenancy.id;

  @override
  void dispose() {
    _titleCtrl.dispose();
    _descCtrl.dispose();
    super.dispose();
  }

  void _snack(String m, Color c) =>
      showAbodeToast(context, m);

  Future<void> _submit() async {
    if (_titleCtrl.text.trim().isEmpty) {
      _snack('Please enter a title', _amber);
      return;
    }
    setState(() => _saving = true);
    final ok = await ref.read(logIncidentProvider.notifier).log(
          tenancyId: _tenancyId,
          title: _titleCtrl.text.trim(),
          description: _descCtrl.text.trim(),
          category: _category ?? '',
          isAwaabsLaw: _isAwaabs,
          isEmergency: _isEmergency,
        );
    if (mounted) {
      setState(() => _saving = false);
      if (ok) {
        widget.onSaved();
        Navigator.pop(context);
        _snack('Incident logged', _green);
      } else {
        _snack('Failed — please try again', _red);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = AbodePalette.of(context);
    final border = OutlineInputBorder(
        borderSide: BorderSide(color: p.border));
    return Container(
      height: MediaQuery.of(context).size.height * 0.85,
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
      ),
      padding: EdgeInsets.only(
        left: 24,
        right: 24,
        top: 24,
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            widget.tenancy.addressLine1,
            style: TextStyle(
                color: p.text,
                fontSize: 18,
                fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          Text(widget.tenancy.postcode,
              style: TextStyle(color: p.sub)),
          Divider(color: p.border, height: 32),
          TextField(
            controller: _titleCtrl,
            style: TextStyle(color: p.text),
            decoration: InputDecoration(
              hintText: 'Incident title',
              hintStyle: TextStyle(color: p.muted),
              filled: true,
              fillColor: p.card,
              border: border,
              enabledBorder: border,
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _descCtrl,
            maxLines: 3,
            style: TextStyle(color: p.text),
            decoration: InputDecoration(
              hintText: 'Description…',
              hintStyle: TextStyle(color: p.muted),
              filled: true,
              fillColor: p.card,
              border: border,
              enabledBorder: border,
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _saving ? null : _submit,
              style: ElevatedButton.styleFrom(backgroundColor: p.green),
              child: _saving
                  ? const CircularProgressIndicator(color: Colors.white)
                  : const Text('Log Incident',
                      style: TextStyle(color: Colors.white)),
            ),
          ),
        ],
      ),
    );
  }
}
