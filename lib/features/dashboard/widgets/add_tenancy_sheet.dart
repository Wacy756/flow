import 'package:flow_app/core/widgets/adaptive_sheet.dart';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;

import '../../../core/supabase/supabase_client.dart';
import '../../../core/theme/app_colors.dart';
import '../models/plan.dart';
import '../providers/dashboard_providers.dart';
import 'upgrade_sheet.dart';
import 'package:flow_app/core/widgets/abode_toast.dart';

void showAddTenancySheet(BuildContext context) {
  showAdaptiveSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => const _AddPropertySheet(),
  );
}

// ─── Sheet ────────────────────────────────────────────────────────────────────
class _AddPropertySheet extends ConsumerStatefulWidget {
  const _AddPropertySheet();

  @override
  ConsumerState<_AddPropertySheet> createState() => _AddPropertySheetState();
}

class _AddPropertySheetState extends ConsumerState<_AddPropertySheet> {
  AbodePalette get p => AbodePalette.of(context);
  static const _accent = Color(0xFF3B82F6);

  // Address
  final _postcodeCtrl = TextEditingController();
  final _addr1Ctrl    = TextEditingController();
  final _addr2Ctrl    = TextEditingController();
  final _townCtrl     = TextEditingController();
  double? _latitude;
  double? _longitude;

  // Property details
  String? _propertyType;
  int? _numBeds;
  int? _numBaths;

  // Lookup state
  List<Map<String, dynamic>> _suggestions = [];
  bool _lookingUp = false;
  bool _showSuggestions = false;
  String? _lookupError;

  bool _saving = false;
  String? _error;

  static const _propertyTypes = [
    ('flat',       'Flat'),
    ('house',      'House'),
    ('studio',     'Studio'),
    ('bungalow',   'Bungalow'),
    ('hmo',        'HMO'),
    ('other',      'Other'),
  ];

  @override
  void dispose() {
    _postcodeCtrl.dispose();
    _addr1Ctrl.dispose();
    _addr2Ctrl.dispose();
    _townCtrl.dispose();
    super.dispose();
  }

  bool get _canSave =>
      _addr1Ctrl.text.trim().isNotEmpty &&
      _postcodeCtrl.text.trim().isNotEmpty &&
      !_saving;

  // ── Address lookup ──────────────────────────────────────────────────────────

  Future<void> _findAddress() async {
    final postcode = _postcodeCtrl.text.trim().toUpperCase().replaceAll(' ', '');
    if (postcode.isEmpty) return;
    setState(() {
      _lookingUp = true;
      _lookupError = null;
      _showSuggestions = false;
      _suggestions = [];
    });
    try {
      final key = dotenv.env['GETADDRESS_API_KEY'] ?? '';
      // Use the /find endpoint (free tier) with expand=true for full address objects
      final uri = Uri.parse(
          'https://api.getAddress.io/find/$postcode?api-key=$key&expand=true');
      final res = await http.get(uri);
      if (res.statusCode == 404) {
        setState(() => _lookupError = 'No addresses found for that postcode.');
        return;
      }
      if (res.statusCode != 200) throw Exception('Lookup failed (${res.statusCode})');
      final body = json.decode(res.body) as Map<String, dynamic>;

      // /find?expand=true returns { latitude, longitude, addresses: [{line_1, line_2, town_or_city, ...}] }
      _latitude  = (body['latitude']  as num?)?.toDouble();
      _longitude = (body['longitude'] as num?)?.toDouble();

      final rawAddresses = (body['addresses'] as List?) ?? [];
      final suggestions = rawAddresses
          .whereType<Map<String, dynamic>>()
          .map((a) {
            final line1 = (a['line_1'] as String? ?? '').trim();
            final line2 = (a['line_2'] as String? ?? '').trim();
            final town  = (a['town_or_city'] as String? ?? '').trim();
            final label = [line1, if (line2.isNotEmpty) line2, if (town.isNotEmpty) town]
                .join(', ');
            return {'label': label, 'address': a};
          })
          .where((s) => (s['label'] as String).isNotEmpty)
          .toList();

      setState(() {
        _suggestions = suggestions;
        _showSuggestions = suggestions.isNotEmpty;
        if (suggestions.isEmpty) _lookupError = 'No addresses found for that postcode.';
      });
    } catch (e) {
      setState(() => _lookupError = 'Address lookup failed — enter manually.');
    } finally {
      setState(() => _lookingUp = false);
    }
  }

  void _selectSuggestion(Map<String, dynamic> s) {
    final addr = s['address'] as Map<String, dynamic>;
    setState(() {
      _showSuggestions = false;
      _addr1Ctrl.text = (addr['line_1'] as String? ?? '').trim();
      _addr2Ctrl.text = (addr['line_2'] as String? ?? '').trim();
      _townCtrl.text  = (addr['town_or_city'] as String? ?? '').trim();
      // postcode stays as typed — already correct
    });
  }

  // ── Save ────────────────────────────────────────────────────────────────────

  Future<void> _save() async {
    if (!_canSave) return;
    setState(() { _saving = true; _error = null; });
    try {
      final user = supabase.auth.currentUser!;
      await supabase.from('properties').insert({
        'landlord_id':   user.id,
        'address_line_1': _addr1Ctrl.text.trim(),
        if (_addr2Ctrl.text.trim().isNotEmpty)
          'address_line_2': _addr2Ctrl.text.trim(),
        if (_townCtrl.text.trim().isNotEmpty)
          'town': _townCtrl.text.trim(),
        'postcode':      _postcodeCtrl.text.trim().toUpperCase(),
        if (_propertyType != null) 'property_type': _propertyType,
        if (_numBeds  != null) 'num_bedrooms':  _numBeds,
        if (_numBaths != null) 'num_bathrooms': _numBaths,
        if (_latitude  != null) 'latitude':  _latitude,
        if (_longitude != null) 'longitude': _longitude,
      });

      ref.invalidate(landlordPropertiesProvider);
      ref.invalidate(landlordTenanciesProvider);

      if (mounted) {
        Navigator.of(context).pop();
        showAbodeToast(context, 'Property added');
      }
    } catch (e) {
      final msg = e.toString().contains('PROPERTY_LIMIT')
          ? 'Free plan is limited to 1 property — upgrade to add more.'
          : 'Failed to save — please try again.';
      setState(() { _error = msg; _saving = false; });
    }
  }

  // ── Build ───────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    // Per-property entitlement: the free (Starter) plan allows 1 property.
    // Pre-empt here; a DB trigger enforces it server-side regardless.
    final plan = ref.watch(currentPlanProvider).valueOrNull ?? AbodePlan.free;
    final propCount =
        ref.watch(landlordPropertiesProvider).valueOrNull?.length ?? 0;
    final maxP = plan.maxProperties;
    if (maxP != null && propCount >= maxP) {
      return _PropertyLimitPanel(planName: plan.displayName, limit: maxP);
    }

    return AnimatedPadding(
      duration: const Duration(milliseconds: 200),
      padding: EdgeInsets.only(bottom: bottomInset),
      child: Container(
        decoration: BoxDecoration(
          color: p.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Handle + header
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                child: Column(children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Add property',
                          style: TextStyle(
                              color: p.text,
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.3)),
                      GestureDetector(
                        onTap: () => Navigator.of(context).pop(),
                        child: Container(
                          width: 32, height: 32,
                          decoration: BoxDecoration(
                            color: p.card,
                            shape: BoxShape.circle,
                            border: Border.all(color: p.border),
                          ),
                          child: Icon(Icons.close_rounded,
                              size: 16, color: p.sub),
                        ),
                      ),
                    ],
                  ),
                ]),
              ),

              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // ── Address ──────────────────────────────────────────
                      _SectionLabel('PROPERTY ADDRESS'),
                      const SizedBox(height: 8),

                      // Postcode + Find button
                      Row(children: [
                        Expanded(
                          child: _Field(
                            controller: _postcodeCtrl,
                            hint: 'Postcode',
                            type: TextInputType.text,
                            caps: TextCapitalization.characters,
                            p: p,
                            onChanged: (_) {
                              if (_showSuggestions || _lookupError != null) {
                                setState(() {
                                  _showSuggestions = false;
                                  _lookupError = null;
                                });
                              }
                            },
                          ),
                        ),
                        const SizedBox(width: 10),
                        GestureDetector(
                          onTap: _lookingUp ? null : _findAddress,
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 120),
                            height: 48,
                            padding: const EdgeInsets.symmetric(horizontal: 18),
                            decoration: BoxDecoration(
                              color: _accent,
                              borderRadius: BorderRadius.circular(12),
                              boxShadow: [BoxShadow(
                                color: _accent.withValues(alpha: 0.3),
                                blurRadius: 8, offset: const Offset(0, 2),
                              )],
                            ),
                            alignment: Alignment.center,
                            child: _lookingUp
                                ? const SizedBox(
                                    width: 16, height: 16,
                                    child: CircularProgressIndicator(
                                        color: Colors.white, strokeWidth: 2))
                                : const Text('Find',
                                    style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 14,
                                        fontWeight: FontWeight.w600)),
                          ),
                        ),
                      ]),

                      // Suggestions dropdown
                      if (_showSuggestions && _suggestions.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Container(
                          constraints: const BoxConstraints(maxHeight: 220),
                          decoration: BoxDecoration(
                            color: p.card,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: p.border),
                            boxShadow: p.cardShadow,
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(14),
                            child: ListView.separated(
                              shrinkWrap: true,
                              padding: EdgeInsets.zero,
                              itemCount: _suggestions.length,
                              separatorBuilder: (_, __) =>
                                  Divider(height: 1, color: p.border),
                              itemBuilder: (_, i) {
                                final label = _suggestions[i]['label'] as String? ?? '';
                                return InkWell(
                                  onTap: () => _selectSuggestion(_suggestions[i]),
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 14, vertical: 12),
                                    child: Row(children: [
                                      Icon(Icons.location_on_outlined,
                                          size: 14, color: p.muted),
                                      const SizedBox(width: 10),
                                      Expanded(child: Text(label,
                                          style: TextStyle(color: p.text, fontSize: 13))),
                                      Icon(Icons.chevron_right_rounded,
                                          size: 16, color: p.muted),
                                    ]),
                                  ),
                                );
                              },
                            ),
                          ),
                        ),
                      ],

                      if (_lookupError != null) ...[
                        const SizedBox(height: 6),
                        Row(children: [
                          Icon(Icons.info_outline_rounded, size: 13, color: p.muted),
                          const SizedBox(width: 6),
                          Text(_lookupError!,
                              style: TextStyle(color: p.muted, fontSize: 12)),
                        ]),
                      ],

                      const SizedBox(height: 10),
                      _Field(
                          controller: _addr1Ctrl,
                          hint: 'Address line 1',
                          p: p,
                          onChanged: (_) => setState(() {})),
                      const SizedBox(height: 8),
                      _Field(
                          controller: _addr2Ctrl,
                          hint: 'Address line 2 (optional)',
                          p: p),
                      const SizedBox(height: 8),
                      _Field(
                          controller: _townCtrl,
                          hint: 'Town / City',
                          p: p),

                      const SizedBox(height: 20),

                      // ── Property Details ─────────────────────────────────
                      _SectionLabel('PROPERTY DETAILS'),
                      const SizedBox(height: 8),

                      // Type selector
                      Wrap(
                        spacing: 8, runSpacing: 8,
                        children: _propertyTypes.map((opt) {
                          final selected = _propertyType == opt.$1;
                          return GestureDetector(
                            onTap: () => setState(
                                () => _propertyType = selected ? null : opt.$1),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 120),
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 14, vertical: 9),
                              decoration: BoxDecoration(
                                color: selected
                                    ? _accent.withValues(alpha: 0.12)
                                    : p.card,
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                  color: selected ? _accent : p.border,
                                  width: selected ? 1.5 : 1,
                                ),
                              ),
                              child: Text(opt.$2,
                                  style: TextStyle(
                                      color: selected ? _accent : p.sub,
                                      fontSize: 13,
                                      fontWeight: selected
                                          ? FontWeight.w600
                                          : FontWeight.w400)),
                            ),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 12),

                      // Beds / Baths counters
                      Row(children: [
                        _CounterField(
                          label: 'Bedrooms',
                          value: _numBeds,
                          p: p, accent: _accent,
                          onChanged: (v) => setState(() => _numBeds = v),
                        ),
                        const SizedBox(width: 12),
                        _CounterField(
                          label: 'Bathrooms',
                          value: _numBaths,
                          p: p, accent: _accent,
                          onChanged: (v) => setState(() => _numBaths = v),
                        ),
                      ]),

                      if (_error != null) ...[
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: const Color(0xFFEF4444).withValues(alpha: 0.08),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                                color: const Color(0xFFEF4444)
                                    .withValues(alpha: 0.2)),
                          ),
                          child: Text(_error!,
                              style: const TextStyle(
                                  color: Color(0xFFEF4444), fontSize: 13)),
                        ),
                      ],

                      const SizedBox(height: 24),
                    ],
                  ),
                ),
              ),

              // Save button — outside scroll so it stays pinned
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
                child: SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: GestureDetector(
                    onTap: _canSave ? _save : null,
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 150),
                      decoration: BoxDecoration(
                        color: _canSave ? _accent : p.border,
                        borderRadius: BorderRadius.circular(14),
                        boxShadow: _canSave ? [BoxShadow(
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
                          : Text('Add property',
                              style: TextStyle(
                                  color: _canSave ? Colors.white : p.muted,
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700)),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ─── Section label ────────────────────────────────────────────────────────────
class _SectionLabel extends StatelessWidget {
  final String text;
  const _SectionLabel(this.text);

  @override
  Widget build(BuildContext context) {
    final p = AbodePalette.of(context);
    return Text(text,
        style: TextStyle(
            color: p.sub,
            fontSize: 11,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.5));
  }
}

// ─── Text field ───────────────────────────────────────────────────────────────
class _Field extends StatelessWidget {
  final TextEditingController controller;
  final String hint;
  final TextInputType? type;
  final TextCapitalization caps;
  final AbodePalette p;
  final ValueChanged<String>? onChanged;

  const _Field({
    required this.controller,
    required this.hint,
    required this.p,
    this.type,
    this.caps = TextCapitalization.words,
    this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final pal = AbodePalette.of(context);
    return TextField(
      controller: controller,
      keyboardType: type,
      textCapitalization: caps,
      onChanged: onChanged,
      style: TextStyle(color: pal.text, fontSize: 15),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: TextStyle(color: pal.muted, fontSize: 15),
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
            borderSide:
                const BorderSide(color: Color(0xFF3B82F6), width: 2)),
      ),
    );
  }
}

// ─── +/- counter for beds/baths ───────────────────────────────────────────────
class _CounterField extends StatelessWidget {
  final String label;
  final int? value;
  final AbodePalette p;
  final Color accent;
  final ValueChanged<int?> onChanged;

  const _CounterField({
    required this.label,
    required this.value,
    required this.p,
    required this.accent,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: p.card,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: p.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label,
                style: TextStyle(
                    color: p.muted, fontSize: 11, fontWeight: FontWeight.w500)),
            const SizedBox(height: 6),
            Row(children: [
              _CountBtn(
                icon: Icons.remove,
                onTap: value != null && value! > 1
                    ? () => onChanged(value! - 1)
                    : value == 1
                        ? () => onChanged(null)
                        : null,
                p: p,
              ),
              Expanded(
                child: Center(
                  child: Text(
                    value == null ? '—' : '$value',
                    style: TextStyle(
                        color: value == null ? p.muted : p.text,
                        fontSize: 16,
                        fontWeight: FontWeight.w700),
                  ),
                ),
              ),
              _CountBtn(
                icon: Icons.add,
                onTap: () => onChanged((value ?? 0) + 1),
                p: p,
                color: accent,
              ),
            ]),
          ],
        ),
      ),
    );
  }
}

class _CountBtn extends StatelessWidget {
  final IconData icon;
  final VoidCallback? onTap;
  final AbodePalette p;
  final Color? color;

  const _CountBtn({
    required this.icon,
    required this.onTap,
    required this.p,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final c = color ?? AbodePalette.of(context).sub;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 30, height: 30,
        decoration: BoxDecoration(
          color: onTap == null
              ? AbodePalette.of(context).border
              : c.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
              color: onTap == null
                  ? AbodePalette.of(context).border
                  : c.withValues(alpha: 0.25)),
        ),
        child: Icon(icon,
            size: 16,
            color: onTap == null ? AbodePalette.of(context).muted : c),
      ),
    );
  }
}

// ─── Property-limit upsell (shown instead of the form when over plan limit) ─────
class _PropertyLimitPanel extends StatelessWidget {
  final String planName;
  final int limit;
  const _PropertyLimitPanel({required this.planName, required this.limit});

  @override
  Widget build(BuildContext context) {
    final p = AbodePalette.of(context);
    const accent = Color(0xFF3B82F6);
    return Container(
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 28),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Container(
          width: 36, height: 4,
          decoration: BoxDecoration(
            color: p.border, borderRadius: BorderRadius.circular(2)),
        ),
        const SizedBox(height: 24),
        Container(
          width: 64, height: 64,
          decoration: BoxDecoration(
            color: accent.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: accent.withValues(alpha: 0.2))),
          child: const Icon(Icons.workspace_premium_rounded, color: accent, size: 30),
        ),
        const SizedBox(height: 18),
        Text('You\'ve used your free property',
          textAlign: TextAlign.center,
          style: TextStyle(color: p.text, fontSize: 19, fontWeight: FontWeight.w800, letterSpacing: -0.3)),
        const SizedBox(height: 8),
        Text(
          'The $planName plan includes ${limit == 1 ? 'your first property' : '$limit properties'}, free. '
          'Add more from just £3.50/property a month — your first one stays free, and every paid feature is included.',
          textAlign: TextAlign.center,
          style: TextStyle(color: p.sub, fontSize: 13, height: 1.5)),
        const SizedBox(height: 22),
        SizedBox(
          width: double.infinity,
          height: 52,
          child: GestureDetector(
            onTap: () {
              Navigator.of(context).pop();
              showUpgradeSheet(context);
            },
            child: Container(
              decoration: BoxDecoration(
                color: accent,
                borderRadius: BorderRadius.circular(14),
                boxShadow: [BoxShadow(color: accent.withValues(alpha: 0.3), blurRadius: 12, offset: const Offset(0, 4))]),
              alignment: Alignment.center,
              child: const Text('See plans',
                style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w700)),
            ),
          ),
        ),
        const SizedBox(height: 8),
        GestureDetector(
          onTap: () => Navigator.of(context).pop(),
          child: Padding(
            padding: const EdgeInsets.all(8),
            child: Text('Not now', style: TextStyle(color: p.muted, fontSize: 13, fontWeight: FontWeight.w600)),
          ),
        ),
      ]),
    );
  }
}
