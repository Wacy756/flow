import 'package:flow_app/core/widgets/adaptive_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../models/tenancy.dart';
import '../providers/dashboard_providers.dart';

// ─── Category metadata ────────────────────────────────────────────────────────

class _Cat {
  final String label;
  final IconData icon;
  const _Cat(this.label, this.icon);
}

const _kCats = [
  _Cat('Plumbing',      Icons.water_drop_outlined),
  _Cat('Electrical',    Icons.electrical_services_outlined),
  _Cat('Heating',       Icons.thermostat_outlined),
  _Cat('Damp & Mould',  Icons.water_damage_outlined),
  _Cat('Structural',    Icons.domain_outlined),
  _Cat('Pest Control',  Icons.bug_report_outlined),
  _Cat('Appliances',    Icons.kitchen_outlined),
  _Cat('Other',         Icons.more_horiz_rounded),
];

// ─── Entry point ──────────────────────────────────────────────────────────────

void showCreateIncidentSheet(
  BuildContext context, {
  required List<Tenancy> activeTenancies,
}) {
  showAdaptiveSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _CreateIncidentSheet(activeTenancies: activeTenancies),
  );
}

// ─── Sheet ────────────────────────────────────────────────────────────────────

class _CreateIncidentSheet extends ConsumerStatefulWidget {
  final List<Tenancy> activeTenancies;
  const _CreateIncidentSheet({required this.activeTenancies});

  @override
  ConsumerState<_CreateIncidentSheet> createState() =>
      _CreateIncidentSheetState();
}

class _CreateIncidentSheetState extends ConsumerState<_CreateIncidentSheet> {
  AbodePalette get p => AbodePalette.of(context);

  final _formKey        = GlobalKey<FormState>();
  final _titleCtrl      = TextEditingController();
  final _descCtrl       = TextEditingController();
  String? _tenancyId;
  String? _category;
  bool   _isEmergency   = false;
  bool   _titleFilled   = false;
  bool   _descFilled    = false;

  @override
  void initState() {
    super.initState();
    if (widget.activeTenancies.length == 1) {
      _tenancyId = widget.activeTenancies.first.id;
    }
    _titleCtrl.addListener(() =>
        setState(() => _titleFilled = _titleCtrl.text.trim().isNotEmpty));
    _descCtrl.addListener(() =>
        setState(() => _descFilled = _descCtrl.text.trim().isNotEmpty));
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _descCtrl.dispose();
    super.dispose();
  }

  bool get _canSubmit =>
      _titleFilled &&
      _descFilled &&
      (_tenancyId != null || widget.activeTenancies.length == 1);

  @override
  Widget build(BuildContext context) {
    final createState = ref.watch(createIncidentProvider);
    final isLoading   = createState.isLoading;
    final bottom      = MediaQuery.of(context).viewInsets.bottom;

    return DraggableScrollableSheet(
      initialChildSize: 0.92,
      minChildSize: 0.6,
      maxChildSize: 1.0,
      builder: (_, controller) => Container(
        decoration: BoxDecoration(
          color: p.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          children: [
            // ── Drag handle ────────────────────────────────────────────
            const SizedBox(height: 12),
            Center(
              child: Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: p.border,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 20),

            // ── Header ────────────────────────────────────────────────
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: const Color(0xFFEF4444).withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(Icons.report_problem_outlined,
                        color: Color(0xFFEF4444), size: 22),
                  ),
                  const SizedBox(width: 14),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Report an Issue',
                          style: TextStyle(
                            color: p.text,
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.4,
                          )),
                      Text('We\'ll notify your landlord immediately.',
                          style:
                              TextStyle(color: p.sub, fontSize: 12)),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // ── Scrollable body ───────────────────────────────────────
            Expanded(
              child: ListView(
                controller: controller,
                padding: EdgeInsets.fromLTRB(20, 0, 20, bottom + 16),
                children: [
                  // Property selector (multi-tenancy only)
                  if (widget.activeTenancies.length > 1) ...[
                    _FieldLabel('Property'),
                    const SizedBox(height: 8),
                    Container(
                      decoration: BoxDecoration(
                        color: p.bg,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: p.border, width: 0.5),
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<String>(
                          value: _tenancyId,
                          isExpanded: true,
                          hint: Padding(
                            padding:
                                const EdgeInsets.symmetric(horizontal: 14),
                            child: Text('Select property',
                                style: TextStyle(color: p.muted, fontSize: 14)),
                          ),
                          padding: const EdgeInsets.symmetric(horizontal: 14),
                          borderRadius: BorderRadius.circular(12),
                          dropdownColor: p.surface,
                          items: widget.activeTenancies
                              .map((t) => DropdownMenuItem(
                                    value: t.id,
                                    child: Text(t.shortAddress,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(color: p.text, fontSize: 14)),
                                  ))
                              .toList(),
                          onChanged: (v) =>
                              setState(() => _tenancyId = v),
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                  ],

                  // ── Category chips ─────────────────────────────────
                  _FieldLabel('Category'),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: _kCats.map((cat) {
                      final selected = _category == cat.label;
                      return GestureDetector(
                        onTap: () => setState(() =>
                            _category =
                                selected ? null : cat.label),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 150),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 10),
                          decoration: BoxDecoration(
                            color: selected
                                ? const Color(0xFF14B8A6)
                                    .withValues(alpha: 0.12)
                                : p.bg,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: selected
                                  ? const Color(0xFF14B8A6)
                                  : p.border,
                              width: selected ? 1.5 : 0.5,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                cat.icon,
                                size: 16,
                                color: selected
                                    ? const Color(0xFF14B8A6)
                                    : p.sub,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                cat.label,
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: selected
                                      ? FontWeight.w700
                                      : FontWeight.w500,
                                  color: selected
                                      ? const Color(0xFF14B8A6)
                                      : p.sub,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 24),

                  // ── Title ──────────────────────────────────────────
                  _FieldLabel('Title'),
                  const SizedBox(height: 8),
                  Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _StyledField(
                          controller: _titleCtrl,
                          hint: 'e.g. Leaking kitchen tap',
                          maxLines: 1,
                          validator: (v) => (v == null || v.trim().isEmpty)
                              ? 'Please enter a title'
                              : null,
                        ),
                        const SizedBox(height: 24),

                        // ── Description ──────────────────────────────
                        _FieldLabel('Description'),
                        const SizedBox(height: 8),
                        _StyledField(
                          controller: _descCtrl,
                          hint:
                              'Describe the issue in as much detail as possible — when it started, how severe it is...',
                          maxLines: 5,
                          validator: (v) => (v == null || v.trim().isEmpty)
                              ? 'Please describe the issue'
                              : null,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),

                  // ── Emergency toggle ───────────────────────────────
                  GestureDetector(
                    onTap: () =>
                        setState(() => _isEmergency = !_isEmergency),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: _isEmergency
                            ? const Color(0xFFEF4444).withValues(alpha: 0.08)
                            : p.bg,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: _isEmergency
                              ? const Color(0xFFEF4444).withValues(alpha: 0.4)
                              : p.border,
                          width: _isEmergency ? 1.5 : 0.5,
                        ),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color: _isEmergency
                                  ? const Color(0xFFEF4444)
                                      .withValues(alpha: 0.15)
                                  : p.surface,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Icon(
                              Icons.priority_high_rounded,
                              size: 20,
                              color: _isEmergency
                                  ? const Color(0xFFEF4444)
                                  : p.muted,
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'This is an emergency',
                                  style: TextStyle(
                                    color: _isEmergency
                                        ? const Color(0xFFEF4444)
                                        : p.text,
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'Gas leak, flood, no heating in winter, structural risk — requires 24h response.',
                                  style: TextStyle(
                                    color: _isEmergency
                                        ? const Color(0xFFEF4444)
                                            .withValues(alpha: 0.75)
                                        : p.sub,
                                    fontSize: 11,
                                    height: 1.4,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 12),
                          AnimatedContainer(
                            duration: const Duration(milliseconds: 200),
                            width: 24,
                            height: 24,
                            decoration: BoxDecoration(
                              color: _isEmergency
                                  ? const Color(0xFFEF4444)
                                  : Colors.transparent,
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(
                                color: _isEmergency
                                    ? const Color(0xFFEF4444)
                                    : p.border,
                                width: 1.5,
                              ),
                            ),
                            child: _isEmergency
                                ? const Icon(Icons.check_rounded,
                                    size: 14, color: Colors.white)
                                : null,
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 32),

                  // ── Error ──────────────────────────────────────────
                  if (ref.watch(createIncidentProvider).hasError) ...[
                    Container(
                      padding: const EdgeInsets.all(12),
                      margin: const EdgeInsets.only(bottom: 16),
                      decoration: BoxDecoration(
                        color: const Color(0xFFEF4444).withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                            color: const Color(0xFFEF4444)
                                .withValues(alpha: 0.3)),
                      ),
                      child: Row(children: [
                        const Icon(Icons.error_outline,
                            size: 16, color: Color(0xFFEF4444)),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            ref
                                .watch(createIncidentProvider)
                                .error
                                .toString(),
                            style: const TextStyle(
                                color: Color(0xFFEF4444), fontSize: 13),
                          ),
                        ),
                      ]),
                    ),
                  ],

                  // ── Submit ─────────────────────────────────────────
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(14),
                        color: _canSubmit && !isLoading
                            ? (_isEmergency
                                ? const Color(0xFFEF4444)
                                : const Color(0xFF14B8A6))
                            : p.border,
                      ),
                      child: Material(
                        color: Colors.transparent,
                        child: InkWell(
                          borderRadius: BorderRadius.circular(14),
                          onTap: (_canSubmit && !isLoading) ? _submit : null,
                          child: Center(
                            child: isLoading
                                ? const SizedBox(
                                    width: 22,
                                    height: 22,
                                    child: CircularProgressIndicator(
                                        strokeWidth: 2.5,
                                        color: Colors.white),
                                  )
                                : Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.center,
                                    children: [
                                      Icon(
                                        _isEmergency
                                            ? Icons.priority_high_rounded
                                            : Icons.send_rounded,
                                        size: 16,
                                        color: _canSubmit
                                            ? Colors.white
                                            : p.muted,
                                      ),
                                      const SizedBox(width: 8),
                                      Text(
                                        _isEmergency
                                            ? 'Report Emergency'
                                            : 'Submit Report',
                                        style: TextStyle(
                                          fontSize: 15,
                                          fontWeight: FontWeight.w700,
                                          color: _canSubmit
                                              ? Colors.white
                                              : p.muted,
                                        ),
                                      ),
                                    ],
                                  ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),

                  // Note
                  if (_isEmergency)
                    Center(
                      child: Text(
                        'Damp or mould hazard: please respond as quickly as you can. This is guidance, not yet a legal deadline for private landlords.',
                        style: TextStyle(
                          color: const Color(0xFFEF4444).withValues(alpha: 0.7),
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  const SizedBox(height: 24),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final tid = _tenancyId ?? widget.activeTenancies.first.id;

    final ok = await ref.read(createIncidentProvider.notifier).submit(
          tenancyId: tid,
          title: _titleCtrl.text.trim(),
          description: _descCtrl.text.trim(),
          category: _category,
          isEmergency: _isEmergency,
        );

    if (ok && mounted) Navigator.of(context).pop();
  }
}

// ─── Helpers ──────────────────────────────────────────────────────────────────

class _FieldLabel extends StatelessWidget {
  final String text;
  const _FieldLabel(this.text);

  @override
  Widget build(BuildContext context) {
    final p = AbodePalette.of(context);
    return Text(
      text,
      style: TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w700,
        color: p.text,
        letterSpacing: 0.1,
      ),
    );
  }
}

class _StyledField extends StatelessWidget {
  final TextEditingController controller;
  final String hint;
  final int maxLines;
  final String? Function(String?)? validator;

  const _StyledField({
    required this.controller,
    required this.hint,
    required this.maxLines,
    this.validator,
  });

  @override
  Widget build(BuildContext context) {
    final p = AbodePalette.of(context);
    return TextFormField(
      controller: controller,
      maxLines: maxLines,
      validator: validator,
      style: TextStyle(color: p.text, fontSize: 14),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: TextStyle(color: p.muted, fontSize: 14, height: 1.5),
        filled: true,
        fillColor: p.bg,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: p.border, width: 0.5),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: p.border, width: 0.5),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFF14B8A6), width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide:
              const BorderSide(color: Color(0xFFEF4444), width: 1),
        ),
      ),
    );
  }
}
