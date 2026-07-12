import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/adaptive_sheet.dart';
import '../../../core/widgets/abode_date_picker.dart';
import '../../../core/widgets/shimmer.dart';
import '../models/tenancy.dart';
import '../providers/agent_providers.dart';
import '../widgets/tenancy_card.dart';
import 'package:flow_app/core/widgets/abode_toast.dart';

const _accent = Color(0xFFA855F7);

// ─── Public screen ────────────────────────────────────────────────────────────
class AgentTenanciesScreen extends ConsumerStatefulWidget {
  const AgentTenanciesScreen({super.key});

  @override
  ConsumerState<AgentTenanciesScreen> createState() =>
      _AgentTenanciesScreenState();
}

class _AgentTenanciesScreenState
    extends ConsumerState<AgentTenanciesScreen> {
  Tenancy? _selected;

  Widget _addButton(BuildContext context) {
    final p = AbodePalette.of(context);
    return GestureDetector(
      onTap: () => _openCreateSheet(context),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: _accent.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: _accent.withValues(alpha: 0.3)),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          const Icon(Icons.add_rounded, color: _accent, size: 16),
          const SizedBox(width: 4),
          const Text('Add Tenancy',
              style: TextStyle(
                  color: _accent, fontSize: 13, fontWeight: FontWeight.w600)),
        ]),
      ),
    );
  }

  void _openCreateSheet(BuildContext context) {
    final p = AbodePalette.of(context);
    showAdaptiveSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: p.surface,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => AgentCreateTenancySheet(
        onSaved: () => ref.invalidate(agentTenanciesProvider),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = AbodePalette.of(context);
    final isDesktop = MediaQuery.of(context).size.width >= 700;
    final tenanciesAsync = ref.watch(agentTenanciesProvider);

    return tenanciesAsync.when(
      loading: () => const SkeletonTenancyList(),
      error: (_, __) => _emptyState(
        context,
        'Could not load tenancies',
        icon: Icons.error_outline,
        onRetry: () => ref.invalidate(agentTenanciesProvider),
      ),
      data: (list) {
        if (list.isEmpty) {
          return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            _sectionHeader(context, 'Tenancies',
                action: _addButton(context)),
            Expanded(
              child: _emptyState(
                context,
                'No tenancies managed yet.',
                icon: Icons.home_work_outlined,
                onAction: () => _openCreateSheet(context),
              ),
            ),
          ]);
        }

        // ── Desktop: split-pane ──────────────────────────────────────────────
        if (isDesktop) {
          final sel = _selected != null
              ? list.firstWhere(
                  (t) => t.tenancyId == _selected!.tenancyId,
                  orElse: () => list.first)
              : list.first;

          if (_selected == null) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (mounted) setState(() => _selected = list.first);
            });
          }

          return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            // ── Left card list ────────────────────────────────────────────
            SizedBox(
              width: 340,
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                _sectionHeader(context, 'Tenancies',
                    action: _addButton(context)),
                Expanded(child: RefreshIndicator(
                  color: _accent,
                  onRefresh: () async => ref.invalidate(agentTenanciesProvider),
                  child: ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
                    itemCount: list.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 8),
                    itemBuilder: (_, i) {
                      final t = list[i];
                      return TenancyCard(
                        tenancy: t,
                        canUploadDocs: false,
                        isSelected: t.tenancyId == sel.tenancyId,
                        onSelect: () => setState(() => _selected = t),
                      );
                    },
                  ),
                )),
              ]),
            ),

            // ── Divider ───────────────────────────────────────────────────
            Container(width: 1, color: p.border),

            // ── Right detail panel ────────────────────────────────────────
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Container(
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 16),
                decoration: BoxDecoration(
                  border: Border(bottom: BorderSide(color: p.border, width: 0.5)),
                ),
                child: Row(children: [
                  Expanded(child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(sel.addressLine1,
                        style: TextStyle(
                          color: p.text,
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.4,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis),
                      const SizedBox(height: 2),
                      Text(
                        [sel.town, sel.postcode]
                            .where((s) => s?.isNotEmpty == true)
                            .join(' · '),
                        style: TextStyle(color: p.muted, fontSize: 12),
                      ),
                    ],
                  )),
                ]),
              ),
              Expanded(child: SingleChildScrollView(
                child: TenancyDetailPanel(
                  tenancy: sel,
                  canUploadDocs: false,
                ),
              )),
            ])),
          ]);
        }

        // ── Mobile: scrollable list ──────────────────────────────────────────
        return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          _sectionHeader(context, 'Tenancies',
              action: _addButton(context)),
          Expanded(child: RefreshIndicator(
            color: _accent,
            onRefresh: () async => ref.invalidate(agentTenanciesProvider),
            child: ListView.separated(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
              itemCount: list.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (_, i) => TenancyCard(
                tenancy: list[i],
                canUploadDocs: false,
              ),
            ),
          )),
        ]);
      },
    );
  }
}

// ─── Helpers ──────────────────────────────────────────────────────────────────
Widget _sectionHeader(BuildContext context, String title, {Widget? action}) {
  final p = AbodePalette.of(context);
  return Padding(
    padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
    child: Row(children: [
      Expanded(child: Text(
        title,
        style: TextStyle(
          color: p.text,
          fontSize: 16,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.3,
        ),
      )),
      if (action != null) action,
    ]),
  );
}

Widget _emptyState(
  BuildContext context,
  String msg, {
  required IconData icon,
  VoidCallback? onRetry,
  VoidCallback? onAction,
}) {
  final p = AbodePalette.of(context);
  final isError = onRetry != null;
  final color = isError ? p.red : p.muted;
  return Center(
    child: Padding(
      padding: const EdgeInsets.all(48),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Container(
          width: 56, height: 56,
          decoration: BoxDecoration(
            color: isError ? p.red.withValues(alpha: 0.08) : p.card,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isError ? p.red.withValues(alpha: 0.2) : p.border),
          ),
          child: Icon(icon, color: color, size: 26),
        ),
        const SizedBox(height: 16),
        Text(msg,
          textAlign: TextAlign.center,
          style: TextStyle(color: p.sub, fontSize: 14, height: 1.5)),
        if (onRetry != null) ...[
          const SizedBox(height: 14),
          GestureDetector(
            onTap: onRetry,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 9),
              decoration: BoxDecoration(
                color: p.card,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: p.border),
              ),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Icon(Icons.refresh_rounded, size: 14, color: p.sub),
                const SizedBox(width: 6),
                Text('Try again',
                  style: TextStyle(
                    color: p.sub,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  )),
              ]),
            ),
          ),
        ],
        if (onAction != null) ...[
          const SizedBox(height: 14),
          GestureDetector(
            onTap: onAction,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 9),
              decoration: BoxDecoration(
                color: _accent.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: _accent.withValues(alpha: 0.3)),
              ),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                const Icon(Icons.add_rounded, size: 14, color: _accent),
                const SizedBox(width: 6),
                const Text('Add Tenancy',
                  style: TextStyle(
                    color: _accent,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  )),
              ]),
            ),
          ),
        ],
      ]),
    ),
  );
}

// ─── Agent Create Tenancy Sheet ───────────────────────────────────────────────
class AgentCreateTenancySheet extends ConsumerStatefulWidget {
  final VoidCallback onSaved;
  const AgentCreateTenancySheet({super.key, required this.onSaved});

  @override
  ConsumerState<AgentCreateTenancySheet> createState() =>
      _AgentCreateTenancySheetState();
}

class _AgentCreateTenancySheetState
    extends ConsumerState<AgentCreateTenancySheet> {
  final _address1Ctrl = TextEditingController();
  final _townCtrl     = TextEditingController();
  final _postcodeCtrl = TextEditingController();
  final _rentCtrl     = TextEditingController();
  final _depositCtrl  = TextEditingController();
  final _bedsCtrl     = TextEditingController();
  final _emailCtrl    = TextEditingController();
  DateTime _startDate = DateTime.now();
  bool _saving = false;

  @override
  void dispose() {
    _address1Ctrl.dispose();
    _townCtrl.dispose();
    _postcodeCtrl.dispose();
    _rentCtrl.dispose();
    _depositCtrl.dispose();
    _bedsCtrl.dispose();
    _emailCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = AbodePalette.of(context);
    final pad = MediaQuery.of(context).viewInsets.bottom;
    final fmt = DateFormat('d MMM yyyy');

    return Padding(
      padding: EdgeInsets.only(bottom: pad),
      child: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Center(
                child: Container(
                  width: 36, height: 4,
                  decoration: BoxDecoration(
                      color: p.border,
                      borderRadius: BorderRadius.circular(2))),
              ),
              const SizedBox(height: 20),
              Text('Add Tenancy',
                  style: TextStyle(
                      color: p.text,
                      fontSize: 18,
                      fontWeight: FontWeight.w700)),
              const SizedBox(height: 4),
              Text('Create a tenancy record to manage.',
                  style: TextStyle(color: p.sub, fontSize: 13)),
              const SizedBox(height: 20),

              _Label(p, 'Address line 1'),
              const SizedBox(height: 8),
              _Field(ctrl: _address1Ctrl, hint: 'e.g. 12 Oak Street', p: p),
              const SizedBox(height: 12),

              Row(children: [
                Expanded(child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _Label(p, 'Town / city'),
                    const SizedBox(height: 8),
                    _Field(ctrl: _townCtrl, hint: 'e.g. Bristol', p: p),
                  ],
                )),
                const SizedBox(width: 12),
                Expanded(child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _Label(p, 'Postcode'),
                    const SizedBox(height: 8),
                    _Field(
                        ctrl: _postcodeCtrl,
                        hint: 'e.g. BS1 4AA',
                        p: p,
                        caps: TextCapitalization.characters),
                  ],
                )),
              ]),
              const SizedBox(height: 12),

              Row(children: [
                Expanded(child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _Label(p, 'Monthly rent (£)'),
                    const SizedBox(height: 8),
                    _Field(
                        ctrl: _rentCtrl,
                        hint: '0',
                        p: p,
                        keyboardType: TextInputType.number),
                  ],
                )),
                const SizedBox(width: 12),
                Expanded(child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _Label(p, 'Deposit (£)'),
                    const SizedBox(height: 8),
                    _Field(
                        ctrl: _depositCtrl,
                        hint: '0',
                        p: p,
                        keyboardType: TextInputType.number),
                  ],
                )),
              ]),
              const SizedBox(height: 12),

              Row(children: [
                Expanded(child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _Label(p, 'Bedrooms (optional)'),
                    const SizedBox(height: 8),
                    _Field(
                        ctrl: _bedsCtrl,
                        hint: '2',
                        p: p,
                        keyboardType: TextInputType.number),
                  ],
                )),
                const SizedBox(width: 12),
                Expanded(child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _Label(p, 'Start date'),
                    const SizedBox(height: 8),
                    GestureDetector(
                      onTap: () => _pickDate(context),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 12),
                        decoration: BoxDecoration(
                          color: p.card,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: p.border),
                        ),
                        child: Row(children: [
                          Icon(Icons.calendar_today_outlined,
                              size: 15, color: p.muted),
                          const SizedBox(width: 8),
                          Text(fmt.format(_startDate),
                              style: TextStyle(
                                  color: p.text,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w500)),
                        ]),
                      ),
                    ),
                  ],
                )),
              ]),
              const SizedBox(height: 12),

              _Label(p, 'Tenant email (optional — send invite)'),
              const SizedBox(height: 8),
              _Field(
                  ctrl: _emailCtrl,
                  hint: 'tenant@email.com',
                  p: p,
                  keyboardType: TextInputType.emailAddress),
              const SizedBox(height: 24),

              SizedBox(
                width: double.infinity,
                child: GestureDetector(
                  onTap: _saving ? null : _save,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 150),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    decoration: BoxDecoration(
                      color: _saving
                          ? _accent.withValues(alpha: 0.4)
                          : _accent,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    alignment: Alignment.center,
                    child: _saving
                        ? const SizedBox(
                            width: 20, height: 20,
                            child: CircularProgressIndicator(
                                color: Colors.white, strokeWidth: 2))
                        : const Text('Create Tenancy',
                            style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w700,
                                fontSize: 15)),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _pickDate(BuildContext context) async {
    final picked = await showAbodeDatePicker(
      context,
      initialDate: _startDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2040),
    );
    if (picked != null) setState(() => _startDate = picked);
  }

  Future<void> _save() async {
    final addr = _address1Ctrl.text.trim();
    final pc   = _postcodeCtrl.text.trim();
    final rent = double.tryParse(_rentCtrl.text.trim());

    if (addr.isEmpty || pc.isEmpty) {
      _snack('Address and postcode are required', Colors.orange);
      return;
    }
    if (rent == null || rent <= 0) {
      _snack('Enter a valid monthly rent', Colors.orange);
      return;
    }

    setState(() => _saving = true);
    final ok = await ref.read(createTenancyProvider.notifier).create(
          addressLine1: addr,
          town: _townCtrl.text.trim().isNotEmpty ? _townCtrl.text.trim() : null,
          postcode: pc.toUpperCase(),
          monthlyRent: rent,
          depositAmount: double.tryParse(_depositCtrl.text.trim()),
          startDate: _startDate,
          numBedrooms: int.tryParse(_bedsCtrl.text.trim()),
          invitedEmail: _emailCtrl.text.trim().isNotEmpty
              ? _emailCtrl.text.trim().toLowerCase()
              : null,
        );

    if (mounted) {
      setState(() => _saving = false);
      if (ok) {
        widget.onSaved();
        Navigator.pop(context);
        _snack('Tenancy created', const Color(0xFF22C55E));
      } else {
        _snack('Failed to create tenancy — please try again', Colors.red);
      }
    }
  }

  void _snack(String msg, Color color) =>
      showAbodeToast(context, msg);
}

// ─── Small helpers ─────────────────────────────────────────────────────────────
Widget _Label(AbodePalette p, String text) => Text(text,
    style: TextStyle(
        color: p.sub,
        fontSize: 12,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.3));

class _Field extends StatelessWidget {
  final TextEditingController ctrl;
  final String hint;
  final AbodePalette p;
  final TextInputType? keyboardType;
  final TextCapitalization caps;

  const _Field({
    required this.ctrl,
    required this.hint,
    required this.p,
    this.keyboardType,
    this.caps = TextCapitalization.none,
  });

  @override
  Widget build(BuildContext context) => TextField(
        controller: ctrl,
        keyboardType: keyboardType,
        textCapitalization: caps,
        style: TextStyle(color: p.text, fontSize: 14),
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: TextStyle(color: p.muted, fontSize: 14),
          filled: true,
          fillColor: p.card,
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: BorderSide(color: p.border)),
          enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: BorderSide(color: p.border)),
          focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(color: _accent, width: 1.5)),
        ),
      );
}
