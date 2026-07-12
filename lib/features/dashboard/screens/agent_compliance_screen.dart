import 'package:flow_app/core/widgets/abode_date_picker.dart';
import 'package:flow_app/core/widgets/adaptive_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../models/compliance_certificate.dart';
import '../models/pet_request.dart';
import '../models/rent_review.dart';
import '../models/section8_ground.dart';
import '../providers/agent_providers.dart';
import '../../../core/theme/app_colors.dart';
import 'package:flow_app/core/widgets/abode_toast.dart';

const _purple  = Color(0xFFA855F7);
const _green   = Color(0xFF22C55E);
const _amber   = Color(0xFFFBBF24);
const _red     = Color(0xFFEF4444);
const _blue    = Color(0xFF3B82F6);
const _orange  = Color(0xFFF97316);

enum _CompTab { certificates, rentReviews, section8, pets }

class AgentComplianceScreen extends ConsumerStatefulWidget {
  const AgentComplianceScreen({super.key});

  @override
  ConsumerState<AgentComplianceScreen> createState() =>
      _AgentComplianceScreenState();
}

class _AgentComplianceScreenState
    extends ConsumerState<AgentComplianceScreen> {
  AbodePalette get p => AbodePalette.of(context);

  _CompTab _tab = _CompTab.certificates;

  @override
  Widget build(BuildContext context) {
    final p = AbodePalette.of(context);    return Container(
      color: p.bg,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildHeader(),
          _buildTabRow(),
          const SizedBox(height: 4),
          Expanded(child: _buildContent()),
        ],
      ),
    );
  }

  Widget _buildHeader() => Padding(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
        child: Row(
          children: [
             Text('Compliance',
                style: TextStyle(
                    color: p.text,
                    fontSize: 22,
                    fontWeight: FontWeight.w700)),
            const Spacer(),
            // FAB-style add button relevant to current tab
            GestureDetector(
              onTap: () => _onAddTap(context),
              child: Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 12, vertical: 7),
                decoration: BoxDecoration(
                  color: _purple.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                      color: _purple.withValues(alpha: 0.3)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.add_rounded,
                        color: _purple, size: 16),
                    const SizedBox(width: 4),
                    Text(
                      switch (_tab) {
                        _CompTab.certificates => 'Add Cert',
                        _CompTab.rentReviews  => 'New Review',
                        _CompTab.section8     => 'New Ground',
                        _CompTab.pets         => 'Pets',
                      },
                      style: const TextStyle(
                          color: _purple,
                          fontSize: 13,
                          fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      );

  Widget _buildTabRow() => SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
        child: Row(
          children: [
            for (final t in _CompTab.values)
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: _TabChip(
                  label: switch (t) {
                    _CompTab.certificates => 'Certificates',
                    _CompTab.rentReviews  => 'Rent Reviews',
                    _CompTab.section8     => 'Section 8',
                    _CompTab.pets         => 'Pet Requests',
                  },
                  selected: _tab == t,
                  onTap: () => setState(() => _tab = t),
                ),
              ),
          ],
        ),
      );

  Widget _buildContent() => switch (_tab) {
    _CompTab.certificates => _CertsTab(onAdd: () => _onAddTap(context)),
    _CompTab.rentReviews  => _RentReviewsTab(onAdd: () => _onAddTap(context)),
    _CompTab.section8     => _Section8Tab(),
    _CompTab.pets         => _PetsTab(),
  };

  void _onAddTap(BuildContext context) {
    switch (_tab) {
      case _CompTab.certificates:
        _showAddCertSheet(context);
      case _CompTab.rentReviews:
        _showCreateRentReviewSheet(context);
      case _CompTab.section8:
        _showSection8Sheet(context);
      default:
        break;
    }
  }

  void _showSection8Sheet(BuildContext context) {    showAdaptiveSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: p.surface,
      shape: const RoundedRectangleBorder(
          borderRadius:
              BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => _Section8GroundSheet(onSaved: () {
        ref.invalidate(agentSection8GroundsProvider);
      }),
    );
  }

  void _showAddCertSheet(BuildContext context) {    showAdaptiveSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: p.surface,
      shape: const RoundedRectangleBorder(
          borderRadius:
              BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => _AddCertSheet(onSaved: () {
        ref.invalidate(agentComplianceCertsProvider);
        ref.invalidate(agentStatsProvider);
      }),
    );
  }

  void _showCreateRentReviewSheet(BuildContext context) {    showAdaptiveSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: p.surface,
      shape: const RoundedRectangleBorder(
          borderRadius:
              BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => _CreateRentReviewSheet(onSaved: () {
        ref.invalidate(agentRentReviewsProvider);
        ref.invalidate(agentTenanciesProvider);
      }),
    );
  }
}

// ─── Certificates Tab ─────────────────────────────────────────────────────────
class _CertsTab extends ConsumerWidget {
  final VoidCallback onAdd;
  const _CertsTab({required this.onAdd});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = AbodePalette.of(context);
    final certsAsync = ref.watch(agentComplianceCertsProvider);
    return certsAsync.when(
      loading: () => const Center(
          child: CircularProgressIndicator(color: _purple)),
      error: (e, _) =>
          Center(child: Text('$e', style: const TextStyle(color: _red))),
      data: (certs) {
        if (certs.isEmpty) {
          return _EmptyState(
            message: 'No certificates recorded',
            icon: Icons.verified_outlined,
            actionLabel: 'Add Certificate',
            onAction: onAdd,
          );
        }
        return ListView.separated(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          itemCount: certs.length,
          separatorBuilder: (_, __) => const SizedBox(height: 8),
          itemBuilder: (_, i) => _CertCard(cert: certs[i]),
        );
      },
    );
  }
}

class _CertCard extends StatelessWidget {
  final ComplianceCertificate cert;
  const _CertCard({required this.cert});

  @override
  Widget build(BuildContext context) {
    final pal = AbodePalette.of(context);
    final fmt = DateFormat('d MMM yyyy');
    final statusColor = switch (cert.status) {
      'expired'       => _red,
      'expiring_soon' => _amber,
      'missing'       => _red,
      _               => _green,
    };
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: pal.card,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
            color: cert.isExpired
                ? _red.withValues(alpha: 0.5)
                : cert.isExpiringSoon
                    ? _amber.withValues(alpha: 0.4)
                    : pal.border),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: statusColor.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(_certIcon(cert.certType),
                color: statusColor, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(cert.displayType,
                    style:  TextStyle(
                        color: pal.text,
                        fontWeight: FontWeight.w600,
                        fontSize: 14)),
                const SizedBox(height: 2),
                Text(
                  'Expires ${fmt.format(cert.expiryDate)}'
                  '${cert.daysUntilExpiry >= 0 ? ' (${cert.daysUntilExpiry}d)' : ' (EXPIRED)'}',
                  style: TextStyle(
                      color: cert.isExpired
                          ? _red
                          : cert.isExpiringSoon
                              ? _amber
                              : pal.sub,
                      fontSize: 12),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(
                horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: statusColor.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                  color: statusColor.withValues(alpha: 0.3)),
            ),
            child: Text(
              cert.status.replaceAll('_', ' ').toUpperCase(),
              style: TextStyle(
                  color: statusColor,
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.4),
            ),
          ),
        ],
      ),
    );
  }

  IconData _certIcon(String type) => switch (type) {
    'gas_safety'  => Icons.local_fire_department_outlined,
    'eicr'        => Icons.electrical_services_outlined,
    'epc'         => Icons.eco_outlined,
    'pat_test'    => Icons.power_outlined,
    'fire_risk'   => Icons.fire_extinguisher_outlined,
    'legionella'  => Icons.water_drop_outlined,
    _             => Icons.description_outlined,
  };
}

// ─── Add Cert Sheet ───────────────────────────────────────────────────────────
class _AddCertSheet extends ConsumerStatefulWidget {
  final VoidCallback onSaved;
  const _AddCertSheet({required this.onSaved});

  @override
  ConsumerState<_AddCertSheet> createState() => _AddCertSheetState();
}

class _AddCertSheetState extends ConsumerState<_AddCertSheet> {
  AbodePalette get p => AbodePalette.of(context);

  String? _tenancyId;
  String _certType = 'gas_safety';
  DateTime _issuedDate = DateTime.now();
  DateTime _expiryDate =
      DateTime.now().add(const Duration(days: 365));
  final _issuedByCtrl = TextEditingController();
  final _certRefCtrl = TextEditingController();
  bool _saving = false;

  static const _certTypes = [
    ('gas_safety', 'Gas Safety (CP12)'),
    ('eicr',       'EICR'),
    ('epc',        'EPC'),
    ('pat_test',   'PAT Test'),
    ('fire_risk',  'Fire Risk'),
    ('legionella', 'Legionella'),
    ('other',      'Other'),
  ];

  @override
  void dispose() {
    _issuedByCtrl.dispose();
    _certRefCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = AbodePalette.of(context);    final tenanciesAsync = ref.watch(agentTenanciesProvider);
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
                    width: 36,
                    height: 4,
                    decoration: BoxDecoration(
                        color: p.border,
                        borderRadius: BorderRadius.circular(2))),
              ),
              const SizedBox(height: 20),
               Text('Add Certificate',
                  style: TextStyle(
                      color: p.text,
                      fontSize: 18,
                      fontWeight: FontWeight.w700)),
              const SizedBox(height: 20),

              _SectionLabel('Property'),
              const SizedBox(height: 8),
              _TenancyDropdown(
                  tenanciesAsync: tenanciesAsync,
                  value: _tenancyId,
                  onChanged: (v) => setState(() => _tenancyId = v)),
              const SizedBox(height: 16),

              _SectionLabel('Certificate type'),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _certTypes
                    .map((c) => GestureDetector(
                          onTap: () =>
                              setState(() => _certType = c.$1),
                          child: _SelectChip(
                            label: c.$2,
                            selected: _certType == c.$1,
                            color: _green,
                          ),
                        ))
                    .toList(),
              ),
              const SizedBox(height: 16),

              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _SectionLabel('Issued date'),
                        const SizedBox(height: 8),
                        _DatePickerTile(
                          date: _issuedDate,
                          onTap: () => _pickDate(
                              context,
                              isIssued: true),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _SectionLabel('Expiry date'),
                        const SizedBox(height: 8),
                        _DatePickerTile(
                          date: _expiryDate,
                          onTap: () => _pickDate(context,
                              isIssued: false),
                          color: _expiryDate
                                      .difference(DateTime.now())
                                      .inDays <
                                  30
                              ? _amber
                              : null,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              _SectionLabel('Issued by (optional)'),
              const SizedBox(height: 8),
              _DarkTextField(
                  controller: _issuedByCtrl,
                  hint: 'Engineer / company name'),
              const SizedBox(height: 16),

              _SectionLabel('Certificate ref (optional)'),
              const SizedBox(height: 8),
              _DarkTextField(
                  controller: _certRefCtrl,
                  hint: 'e.g. CP12-2024-1234'),
              const SizedBox(height: 24),

              _SaveButton(
                label: 'Add Certificate',
                saving: _saving,
                color: _green,
                onTap: _save,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _pickDate(BuildContext context,
      {required bool isIssued}) async {
    final initial = isIssued ? _issuedDate : _expiryDate;
    final picked = await showAbodeDatePicker(
      context,
      initialDate: initial,
      firstDate: DateTime(2000),
      lastDate: DateTime(2040),
    );
    if (picked != null) {
      setState(() {
        if (isIssued) {
          _issuedDate = picked;
        } else {
          _expiryDate = picked;
        }
      });
    }
  }

  Future<void> _save() async {
    if (_tenancyId == null) {
      _snack('Please select a property', _amber);
      return;
    }
    setState(() => _saving = true);
    final ok = await ref.read(addCertProvider.notifier).add(
          tenancyId: _tenancyId!,
          certType: _certType,
          issuedDate: _issuedDate,
          expiryDate: _expiryDate,
          issuedBy: _issuedByCtrl.text.trim().isNotEmpty
              ? _issuedByCtrl.text.trim()
              : null,
          certRef: _certRefCtrl.text.trim().isNotEmpty
              ? _certRefCtrl.text.trim()
              : null,
        );
    if (mounted) {
      setState(() => _saving = false);
      if (ok) {
        widget.onSaved();
        Navigator.pop(context);
        _snack('Certificate added', _green);
      } else {
        _snack('Failed — please try again', _red);
      }
    }
  }

  void _snack(String msg, Color color) =>
      showAbodeToast(context, msg);
}

// ─── Rent Reviews Tab ─────────────────────────────────────────────────────────

class _RentReviewsTab extends ConsumerWidget {
  final VoidCallback onAdd;
  const _RentReviewsTab({required this.onAdd});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = AbodePalette.of(context);
    final reviewsAsync = ref.watch(agentRentReviewsProvider);
    return reviewsAsync.when(
      loading: () => const Center(
          child: CircularProgressIndicator(color: _purple)),
      error: (e, _) =>
          Center(child: Text('$e', style: const TextStyle(color: _red))),
      data: (reviews) {
        if (reviews.isEmpty) {
          return _EmptyState(
            message: 'No rent reviews recorded',
            icon: Icons.trending_up_outlined,
            actionLabel: 'Create Rent Review',
            onAction: onAdd,
          );
        }
        return ListView.separated(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          itemCount: reviews.length,
          separatorBuilder: (_, __) => const SizedBox(height: 8),
          itemBuilder: (_, i) => _RentReviewCard(review: reviews[i]),
        );
      },
    );
  }
}

class _RentReviewCard extends StatelessWidget {
  final RentReview review;
  const _RentReviewCard({required this.review});

  @override
  Widget build(BuildContext context) {
    final pal = AbodePalette.of(context);
    final fmt = DateFormat('d MMM yyyy');
    final statusColor = switch (review.status) {
      'tenant_accepted'     => _green,
      'tribunal_referred'   => _amber,
      'tribunal_determined' => _blue,
      'withdrawn'           => pal.muted,
      _                     => _purple,
    };
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: pal.card,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: pal.border),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Container(
            width: 40, height: 40,
            decoration: BoxDecoration(
              color: _purple.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(Icons.trending_up_outlined,
                color: _purple, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(
                '£${review.currentRent.toStringAsFixed(0)} → £${review.proposedRent.toStringAsFixed(0)}/mo',
                style: TextStyle(
                    color: pal.text, fontWeight: FontWeight.w700, fontSize: 14)),
              Text(
                '+${review.increasePercent.toStringAsFixed(1)}% increase',
                style: TextStyle(color: pal.sub, fontSize: 12),
              ),
            ]),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: statusColor.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: statusColor.withValues(alpha: 0.3)),
            ),
            child: Text(
              review.displayStatus.toUpperCase(),
              style: TextStyle(
                  color: statusColor, fontSize: 10,
                  fontWeight: FontWeight.w700, letterSpacing: 0.4),
            ),
          ),
        ]),
        const SizedBox(height: 10),
        Wrap(spacing: 12, runSpacing: 4, children: [
          _InfoChip(Icons.notification_important_outlined, 'Served',
              fmt.format(review.noticeServedDate), pal.sub),
          _InfoChip(Icons.event_outlined, 'Effective',
              fmt.format(review.effectiveDate), _purple),
        ]),
      ]),
    );
  }
}

// ─── Create Rent Review Sheet ──────────────────────────────────────────────────

class _CreateRentReviewSheet extends ConsumerStatefulWidget {
  final VoidCallback onSaved;
  const _CreateRentReviewSheet({required this.onSaved});

  @override
  ConsumerState<_CreateRentReviewSheet> createState() =>
      _CreateRentReviewSheetState();
}

class _CreateRentReviewSheetState
    extends ConsumerState<_CreateRentReviewSheet> {
  AbodePalette get p => AbodePalette.of(context);

  String? _tenancyId;
  final _currentRentCtrl = TextEditingController();
  final _proposedRentCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();
  DateTime _noticeDate = DateTime.now();
  DateTime _effectiveDate = DateTime.now().add(const Duration(days: 61));
  bool _saving = false;

  @override
  void dispose() {
    _currentRentCtrl.dispose();
    _proposedRentCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  bool get _canSave =>
      _tenancyId != null &&
      _currentRentCtrl.text.trim().isNotEmpty &&
      _proposedRentCtrl.text.trim().isNotEmpty;

  Future<void> _save() async {
    if (!_canSave) return;
    setState(() => _saving = true);
    final ok = await ref.read(createRentReviewProvider.notifier).create(
          tenancyId: _tenancyId!,
          currentRent: double.tryParse(_currentRentCtrl.text.trim()) ?? 0,
          proposedRent: double.tryParse(_proposedRentCtrl.text.trim()) ?? 0,
          noticeServedDate: _noticeDate,
          effectiveDate: _effectiveDate,
          notes: _notesCtrl.text.trim().isEmpty ? null : _notesCtrl.text.trim(),
        );
    if (mounted) {
      setState(() => _saving = false);
      if (ok) {
        widget.onSaved();
        Navigator.pop(context);
        showAbodeToast(context, 'Rent review created');
      } else {
        showAbodeToast(context, 'Failed — please try again', isError: true);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final tenanciesAsync = ref.watch(agentTenanciesProvider);

    return DraggableScrollableSheet(
      initialChildSize: 0.8,
      maxChildSize: 0.95,
      minChildSize: 0.5,
      builder: (_, sc) => Container(
        decoration: BoxDecoration(
          color: p.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: Column(children: [
          const SizedBox(height: 12),
          Container(
            width: 36, height: 4,
            decoration: BoxDecoration(
              color: p.border, borderRadius: BorderRadius.circular(2)),
          ),
          const SizedBox(height: 16),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Text('Create Rent Review',
              style: TextStyle(
                color: p.text, fontSize: 18,
                fontWeight: FontWeight.w800, letterSpacing: -0.4)),
          ),
          const SizedBox(height: 16),
          Expanded(
            child: ListView(
              controller: sc,
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
              children: [
                _SectionLabel('PROPERTY'),
                const SizedBox(height: 6),
                _TenancyDropdown(
                  tenanciesAsync: tenanciesAsync,
                  value: _tenancyId,
                  onChanged: (v) => setState(() => _tenancyId = v),
                ),
                const SizedBox(height: 16),
                _SectionLabel('RENT AMOUNTS (£/month)'),
                const SizedBox(height: 6),
                Row(children: [
                  Expanded(
                    child: TextField(
                      controller: _currentRentCtrl,
                      keyboardType: TextInputType.number,
                      onChanged: (_) => setState(() {}),
                      decoration: InputDecoration(
                        labelText: 'Current rent',
                        labelStyle: TextStyle(color: p.sub, fontSize: 13),
                        prefixText: '£',
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextField(
                      controller: _proposedRentCtrl,
                      keyboardType: TextInputType.number,
                      onChanged: (_) => setState(() {}),
                      decoration: InputDecoration(
                        labelText: 'New rent',
                        labelStyle: TextStyle(color: p.sub, fontSize: 13),
                        prefixText: '£',
                      ),
                    ),
                  ),
                ]),
                const SizedBox(height: 16),
                _SectionLabel('NOTICE SERVED DATE'),
                const SizedBox(height: 6),
                _DatePickerTile(
                  date: _noticeDate,
                  color: _purple,
                  onTap: () async {
                    final d = await showAbodeDatePicker(
                      context,
                      initialDate: _noticeDate,
                      firstDate: DateTime(2020),
                      lastDate: DateTime.now(),
                    );
                    if (d != null) setState(() => _noticeDate = d);
                  },
                ),
                const SizedBox(height: 16),
                _SectionLabel('EFFECTIVE DATE'),
                const SizedBox(height: 6),
                _DatePickerTile(
                  date: _effectiveDate,
                  color: _purple,
                  onTap: () async {
                    final d = await showAbodeDatePicker(
                      context,
                      initialDate: _effectiveDate,
                      firstDate: DateTime.now(),
                      lastDate: DateTime(2030),
                    );
                    if (d != null) setState(() => _effectiveDate = d);
                  },
                ),
                const SizedBox(height: 16),
                _SectionLabel('NOTES (OPTIONAL)'),
                const SizedBox(height: 6),
                TextField(
                  controller: _notesCtrl,
                  maxLines: 3,
                  decoration: InputDecoration(
                    hintText: 'Any additional notes…',
                    hintStyle: TextStyle(color: p.muted, fontSize: 13),
                  ),
                ),
                const SizedBox(height: 24),
                _SaveButton(
                  label: _saving ? 'Saving…' : 'Create Rent Review',
                  saving: _saving || !_canSave,
                  color: _purple,
                  onTap: () { _save(); },
                ),
              ],
            ),
          ),
        ]),
      ),
    );
  }
}

// ─── Section 8 Tab ────────────────────────────────────────────────────────────
class _Section8Tab extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = AbodePalette.of(context);
    final groundsAsync = ref.watch(agentSection8GroundsProvider);
    return groundsAsync.when(
      loading: () => const Center(
          child: CircularProgressIndicator(color: _purple)),
      error: (e, _) =>
          Center(child: Text('$e', style: const TextStyle(color: _red))),
      data: (grounds) {
        if (grounds.isEmpty) {
          return const _EmptyState(
              message: 'No Section 8 notices active',
              icon: Icons.gavel_outlined);
        }
        return ListView.separated(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          itemCount: grounds.length,
          separatorBuilder: (_, __) => const SizedBox(height: 8),
          itemBuilder: (_, i) => _Section8Card(g: grounds[i]),
        );
      },
    );
  }
}

class _Section8Card extends StatelessWidget {
  final Section8Ground g;
  const _Section8Card({required this.g});

  @override
  Widget build(BuildContext context) {
    final pal = AbodePalette.of(context);
    final fmt = DateFormat('d MMM yyyy');
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: pal.card,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
            color: g.isMandatory
                ? _red.withValues(alpha: 0.4)
                : pal.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: (g.isMandatory ? _red : _amber)
                      .withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Center(
                  child: Text('G${g.groundNumber}',
                      style: TextStyle(
                          color:
                              g.isMandatory ? _red : _amber,
                          fontWeight: FontWeight.w800,
                          fontSize: 12)),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(g.description,
                        style:  TextStyle(
                            color: pal.text,
                            fontWeight: FontWeight.w600,
                            fontSize: 14)),
                    Text(
                      g.isMandatory
                          ? 'Mandatory'
                          : 'Discretionary',
                      style: TextStyle(
                          color: g.isMandatory ? _red : _amber,
                          fontSize: 12),
                    ),
                  ],
                ),
              ),
              _StatusPill(g.displayStatus),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 12,
            runSpacing: 4,
            children: [
              _InfoChip(
                  Icons.notification_important_outlined,
                  'Notice',
                  fmt.format(g.noticeServedDate),
                  pal.sub),
              if (g.earliestCourtDate != null)
                _InfoChip(Icons.gavel_outlined, 'Court from',
                    fmt.format(g.earliestCourtDate!), _purple),
              if (g.arrearsAmount != null)
                _InfoChip(Icons.money_off_outlined, 'Arrears',
                    '£${g.arrearsAmount!.toStringAsFixed(0)}', _red),
            ],
          ),
        ],
      ),
    );
  }
}

// ─── Pet Requests Tab ─────────────────────────────────────────────────────────
class _PetsTab extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = AbodePalette.of(context);
    final petsAsync = ref.watch(agentPetRequestsProvider);
    return petsAsync.when(
      loading: () => const Center(
          child: CircularProgressIndicator(color: _purple)),
      error: (e, _) =>
          Center(child: Text('$e', style: const TextStyle(color: _red))),
      data: (pets) {
        if (pets.isEmpty) {
          return const _EmptyState(
              message: 'No pet requests',
              icon: Icons.pets_outlined);
        }
        return ListView.separated(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          itemCount: pets.length,
          separatorBuilder: (_, __) => const SizedBox(height: 8),
          itemBuilder: (_, i) => _PetCard(p: pets[i]),
        );
      },
    );
  }
}

class _PetCard extends ConsumerWidget {
  final PetRequest p;
  const _PetCard({required this.p});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pal = AbodePalette.of(context);
    final fmt = DateFormat('d MMM yyyy');
    final isOverdue = p.isOverdue;

    return Container(
      decoration: BoxDecoration(
        color: pal.card,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
            color: isOverdue
                ? _red.withValues(alpha: 0.5)
                : p.isPending
                    ? _amber.withValues(alpha: 0.35)
                    : pal.border),
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: pal.surface,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: pal.border),
                  ),
                  child: Center(
                    child: Text(p.petEmoji,
                        style: const TextStyle(fontSize: 24)),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            p.petName != null
                                ? '${p.petName} (${p.petBreed})'
                                : p.petBreed,
                            style:  TextStyle(
                                color: pal.text,
                                fontWeight: FontWeight.w600,
                                fontSize: 14),
                          ),
                          const Spacer(),
                          _StatusPill(p.displayStatus),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                          'Requested ${fmt.format(p.requestedAt)}',
                          style:  TextStyle(
                              color: pal.sub, fontSize: 12)),
                      if (p.isPending) ...[
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            Icon(
                              isOverdue
                                  ? Icons.warning_amber_rounded
                                  : Icons.timer_outlined,
                              size: 12,
                              color: isOverdue ? _red : _amber,
                            ),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Text(
                                isOverdue
                                    ? 'Response OVERDUE (42-day limit passed)'
                                    : 'Respond by ${fmt.format(p.responseDeadline)} (${p.daysUntilDeadline}d)',
                                style: TextStyle(
                                    color:
                                        isOverdue ? _red : _amber,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
          // Response buttons for pending requests
          if (p.isPending) ...[
            Container(
                height: 1, color: pal.border.withValues(alpha: 0.5)),
            Padding(
              padding: const EdgeInsets.symmetric(
                  horizontal: 14, vertical: 10),
              child: Row(
                children: [
                  Expanded(
                    child: _ResponseButton(
                      label: 'Approve',
                      color: _green,
                      onTap: () => _respond(
                          context, ref, p.id, 'approved'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _ResponseButton(
                      label: 'Conditional',
                      color: _blue,
                      onTap: () => _showConditionalSheet(
                          context, ref, p),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _ResponseButton(
                      label: 'Refuse',
                      color: _red,
                      onTap: () => _showRefuseSheet(
                          context, ref, p),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _respond(BuildContext context, WidgetRef ref,
      String id, String status,
      {String? conditions, String? reason}) async {
    final ok = await ref
        .read(petResponseProvider.notifier)
        .respond(
            petRequestId: id,
            status: status,
            conditions: conditions,
            refusalReason: reason);
    if (context.mounted) {
      ref.invalidate(agentPetRequestsProvider);
      ref.invalidate(agentStatsProvider);
      showAbodeToast(context, ok
              ? 'Response saved'
              : 'Failed — please try again', isError: true);
    }
  }

  void _showConditionalSheet(
      BuildContext context, WidgetRef ref, PetRequest pet) {
    final p = AbodePalette.of(context);
    final ctrl = TextEditingController();
    showAdaptiveSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: p.surface,
      shape: const RoundedRectangleBorder(
          borderRadius:
              BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(
            bottom: MediaQuery.of(ctx).viewInsets.bottom),
        child: Padding(
          padding:
              const EdgeInsets.fromLTRB(20, 16, 20, 32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                  child: Container(
                      width: 36,
                      height: 4,
                      decoration: BoxDecoration(
                          color: p.border,
                          borderRadius:
                              BorderRadius.circular(2)))),
              const SizedBox(height: 20),
               Text('Conditional Approval',
                  style: TextStyle(
                      color: p.text,
                      fontSize: 17,
                      fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
               Text(
                  'Conditions attached to this approval:',
                  style: TextStyle(
                      color: p.sub, fontSize: 13)),
              const SizedBox(height: 12),
              _DarkTextField(
                  controller: ctrl,
                  hint:
                      'e.g. Additional deposit required, pet insurance required…',
                  maxLines: 3),
              const SizedBox(height: 20),
              _SaveButton(
                label: 'Approve with Conditions',
                color: _blue,
                saving: false,
                onTap: () {
                  Navigator.pop(ctx);
                  _respond(context, ref, pet.id,
                      'conditionally_approved',
                      conditions: ctrl.text.trim());
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showRefuseSheet(
      BuildContext context, WidgetRef ref, PetRequest pet) {
    final p = AbodePalette.of(context);
    final ctrl = TextEditingController();
    showAdaptiveSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: p.surface,
      shape: const RoundedRectangleBorder(
          borderRadius:
              BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(
            bottom: MediaQuery.of(ctx).viewInsets.bottom),
        child: Padding(
          padding:
              const EdgeInsets.fromLTRB(20, 16, 20, 32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                  child: Container(
                      width: 36,
                      height: 4,
                      decoration: BoxDecoration(
                          color: p.border,
                          borderRadius:
                              BorderRadius.circular(2)))),
              const SizedBox(height: 20),
               Text('Refuse Pet Request',
                  style: TextStyle(
                      color: p.text,
                      fontSize: 17,
                      fontWeight: FontWeight.w700)),
              const SizedBox(height: 4),
               Text(
                  'Under the RRA, refusals must be for a reasonable, listed reason.',
                  style: TextStyle(
                      color: p.sub, fontSize: 12)),
              const SizedBox(height: 12),
              _DarkTextField(
                  controller: ctrl,
                  hint:
                      'Reason for refusal (e.g. property unsuitable, lease restriction)…',
                  maxLines: 3),
              const SizedBox(height: 20),
              _SaveButton(
                label: 'Confirm Refusal',
                color: _red,
                saving: false,
                onTap: () {
                  Navigator.pop(ctx);
                  _respond(context, ref, pet.id, 'refused',
                      reason: ctrl.text.trim());
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ─── Section 8 Ground Sheet ───────────────────────────────────────────────────
class _Section8GroundSheet extends ConsumerStatefulWidget {
  final VoidCallback onSaved;
  const _Section8GroundSheet({required this.onSaved});

  @override
  ConsumerState<_Section8GroundSheet> createState() =>
      _Section8GroundSheetState();
}

class _Section8GroundSheetState
    extends ConsumerState<_Section8GroundSheet> {
  AbodePalette get p => AbodePalette.of(context);

  String? _tenancyId;
  String _selectedGround = '8';
  DateTime _noticeDate = DateTime.now();
  late DateTime _courtDate;
  final _arrearsCtrl = TextEditingController();
  final _notesCtrl   = TextEditingController();
  bool _saving = false;

  static const _arrearsGrounds = {'8', '10', '11'};

  @override
  void initState() {
    super.initState();
    _recalcCourtDate();
  }

  void _recalcCourtDate() {
    // Ground 14 (nuisance) — court can be same day as notice
    // All other grounds — minimum 14 days (post-RRA)
    final isImmediate = _selectedGround == '14';
    _courtDate = isImmediate
        ? _noticeDate
        : _noticeDate.add(const Duration(days: 14));
  }

  @override
  void dispose() {
    _arrearsCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = AbodePalette.of(context);    final tenanciesAsync = ref.watch(agentTenanciesProvider);
    final ground = kSection8Grounds[_selectedGround]!;
    final isMandatory = ground['type'] == 'mandatory';
    final pad = MediaQuery.of(context).viewInsets.bottom;
    final fmt = DateFormat('d MMM yyyy');

    return Padding(
      padding: EdgeInsets.only(bottom: pad),
      child: DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.88,
        maxChildSize: 0.92,
        minChildSize: 0.5,
        builder: (_, sc) => ListView(
          controller: sc,
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 40),
          children: [
            const SizedBox(height: 12),
            // Title
            Row(children: [
              Container(
                width: 36, height: 36,
                decoration: BoxDecoration(
                  color: _red.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.gavel_outlined,
                    color: _red, size: 18),
              ),
              const SizedBox(width: 12),
               Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Section 8 Notice',
                      style: TextStyle(
                          color: p.text,
                          fontSize: 18,
                          fontWeight: FontWeight.w700)),
                  Text('Possession ground under the RRA',
                      style: TextStyle(color: p.sub, fontSize: 12)),
                ],
              ),
            ]),
            const SizedBox(height: 20),

            // Property
            _SectionLabel('Property'),
            const SizedBox(height: 8),
            _TenancyDropdown(
              tenanciesAsync: tenanciesAsync,
              value: _tenancyId,
              onChanged: (v) => setState(() => _tenancyId = v),
            ),
            const SizedBox(height: 16),

            // Ground selector
            _SectionLabel('Ground'),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: kSection8Grounds.keys.map((g) {
                final gData  = kSection8Grounds[g]!;
                final isMand = gData['type'] == 'mandatory';
                final sel    = _selectedGround == g;
                return GestureDetector(
                  onTap: () => setState(() {
                    _selectedGround = g;
                    _recalcCourtDate();
                  }),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 120),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 7),
                    decoration: BoxDecoration(
                      color: sel
                          ? (isMand ? _red : _amber)
                              .withValues(alpha: 0.15)
                          : p.card,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                          color: sel
                              ? (isMand ? _red : _amber)
                                  .withValues(alpha: 0.5)
                              : p.border),
                    ),
                    child: Text('G$g',
                        style: TextStyle(
                          color: sel
                              ? (isMand ? _red : _amber)
                              : p.sub,
                          fontSize: 12,
                          fontWeight: sel
                              ? FontWeight.w700
                              : FontWeight.w400,
                        )),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 10),
            // Ground description
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: (isMandatory ? _red : _amber)
                    .withValues(alpha: 0.07),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                    color: (isMandatory ? _red : _amber)
                        .withValues(alpha: 0.2)),
              ),
              child: Row(children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 7, vertical: 3),
                  decoration: BoxDecoration(
                    color: (isMandatory ? _red : _amber)
                        .withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    isMandatory ? 'MANDATORY' : 'DISCRETIONARY',
                    style: TextStyle(
                        color: isMandatory ? _red : _amber,
                        fontSize: 10,
                        fontWeight: FontWeight.w700),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(ground['label']!,
                      style:  TextStyle(
                          color: p.text,
                          fontSize: 12,
                          fontWeight: FontWeight.w600)),
                ),
              ]),
            ),
            const SizedBox(height: 16),

            // Notice served date
            _SectionLabel('Notice served date'),
            const SizedBox(height: 8),
            _DatePickerTile(
              date: _noticeDate,
              onTap: () async {
                final d = await showAbodeDatePicker(
                  context,
                  initialDate: _noticeDate,
                  firstDate: DateTime(2020),
                  lastDate: DateTime.now().add(const Duration(days: 365)),
                );
                if (d != null) {
                  setState(() {
                    _noticeDate = d;
                    _recalcCourtDate();
                  });
                }
              },
            ),
            const SizedBox(height: 12),

            // Earliest court date (auto-calc)
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: _red.withValues(alpha: 0.06),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                    color: _red.withValues(alpha: 0.2)),
              ),
              child: Row(children: [
                const Icon(Icons.gavel_outlined,
                    color: _red, size: 18),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                       Text('Earliest court date',
                          style: TextStyle(
                              color: p.sub, fontSize: 12)),
                      Text(fmt.format(_courtDate),
                          style: const TextStyle(
                              color: _red,
                              fontSize: 15,
                              fontWeight: FontWeight.w700)),
                    ],
                  ),
                ),
                Text(
                  _selectedGround == '14'
                      ? 'Same day'
                      : '+14 days',
                  style:  TextStyle(
                      color: p.muted, fontSize: 11)),
              ]),
            ),
            const SizedBox(height: 16),

            // Arrears amount (only for grounds 8/10/11)
            if (_arrearsGrounds.contains(_selectedGround)) ...[
              _SectionLabel('Rent arrears amount (£)'),
              const SizedBox(height: 8),
              _DarkTextField(
                  controller: _arrearsCtrl,
                  hint: '0.00',
                  keyboardType: TextInputType.number),
              const SizedBox(height: 16),
            ],

            // Notes
            _SectionLabel('Notes / evidence (optional)'),
            const SizedBox(height: 8),
            _DarkTextField(
                controller: _notesCtrl,
                hint: 'Supporting evidence, case notes…',
                maxLines: 3),
            const SizedBox(height: 24),

            _SaveButton(
              label: 'Serve Section 8 Notice',
              saving: _saving,
              color: _red,
              onTap: _save,
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _save() async {
    if (_tenancyId == null) {
      _snack('Please select a property', _amber);
      return;
    }
    setState(() => _saving = true);
    final arrears = _arrearsGrounds.contains(_selectedGround)
        ? double.tryParse(_arrearsCtrl.text.trim())
        : null;

    final ok = await ref
        .read(createSection8GroundProvider.notifier)
        .create(
          tenancyId: _tenancyId!,
          groundNumber: _selectedGround,
          noticeServedDate: _noticeDate,
          earliestCourtDate: _courtDate,
          arrearsAmount: arrears,
          notes: _notesCtrl.text.trim().isEmpty
              ? null
              : _notesCtrl.text.trim(),
        );
    if (mounted) {
      setState(() => _saving = false);
      if (ok) {
        widget.onSaved();
        Navigator.pop(context);
        _snack('Section 8 notice recorded', _green);
      } else {
        _snack('Failed — please try again', _red);
      }
    }
  }

  void _snack(String msg, Color color) =>
      showAbodeToast(context, msg);
}

// ─── Shared Widgets ───────────────────────────────────────────────────────────

class _EmptyState extends StatelessWidget {
  final String message;
  final IconData icon;
  final String? actionLabel;
  final VoidCallback? onAction;
  const _EmptyState({
    required this.message,
    required this.icon,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    final pal = AbodePalette.of(context);
    return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: pal.muted, size: 48),
            const SizedBox(height: 12),
            Text(message,
                style: TextStyle(color: pal.sub, fontSize: 15)),
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: 16),
              GestureDetector(
                onTap: onAction,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 20, vertical: 10),
                  decoration: BoxDecoration(
                    color: _purple.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                        color: _purple.withValues(alpha: 0.3)),
                  ),
                  child: Text(actionLabel!,
                      style: const TextStyle(
                          color: _purple,
                          fontSize: 13,
                          fontWeight: FontWeight.w600)),
                ),
              ),
            ],
          ],
        ),
      );
  }
}

class _TabChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;
  const _TabChip(
      {required this.label,
      required this.selected,
      required this.onTap});

  @override
  Widget build(BuildContext context) {
    final pal = AbodePalette.of(context);
    return GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(
              horizontal: 14, vertical: 7),
          decoration: BoxDecoration(
            color:
                selected ? _purple.withValues(alpha: 0.15) : pal.card,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
                color: selected
                    ? _purple.withValues(alpha: 0.5)
                    : pal.border),
          ),
          child: Text(label,
              style: TextStyle(
                  color: selected ? _purple : pal.sub,
                  fontSize: 13,
                  fontWeight: selected
                      ? FontWeight.w600
                      : FontWeight.w400)),
        ),
      );
  }
}

class _InfoChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color valueColor;
  const _InfoChip(
      this.icon, this.label, this.value, this.valueColor);

  @override
  Widget build(BuildContext context) {
    final pal = AbodePalette.of(context);
    return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: pal.muted),
          const SizedBox(width: 4),
          Text('$label: ',
              style:
                  TextStyle(color: pal.muted, fontSize: 12)),
          Text(value,
              style: TextStyle(
                  color: valueColor,
                  fontSize: 12,
                  fontWeight: FontWeight.w500)),
        ],
      );
  }
}

class _StatusBadge extends StatelessWidget {
  final String status;
  const _StatusBadge(this.status);

  @override
  Widget build(BuildContext context) {
    final pal = AbodePalette.of(context);
    final color = switch (status) {
      'notice_served'     => _amber,
      'tenant_accepted'   => _green,
      'court_applied'     => _red,
      'hearing_listed'    => _red,
      'order_granted'     => _red,
      'tribunal_referred' => _red,
      _                   => pal.muted,
    };
    return Container(
      padding: const EdgeInsets.symmetric(
          horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Text(status.replaceAll('_', ' '),
          style: TextStyle(
              color: color,
              fontSize: 11,
              fontWeight: FontWeight.w600)),
    );
  }
}

class _StatusPill extends StatelessWidget {
  final String status;
  const _StatusPill(this.status);

  @override
  Widget build(BuildContext context) {
    final pal = AbodePalette.of(context);
    final color = switch (status) {
      'pending'                 => _amber,
      'approved'                => _green,
      'conditionally approved'  => _blue,
      'refused'                 => _red,
      'notice served'           => _amber,
      'court applied'           => _red,
      'order granted'           => _red,
      _                         => pal.muted,
    };
    return Container(
      padding: const EdgeInsets.symmetric(
          horizontal: 9, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Text(status,
          style: TextStyle(
              color: color,
              fontSize: 11,
              fontWeight: FontWeight.w600)),
    );
  }
}

class _ResponseButton extends StatelessWidget {
  final String label;
  final Color color;
  final VoidCallback onTap;
  const _ResponseButton(
      {required this.label,
      required this.color,
      required this.onTap});

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(8),
            border:
                Border.all(color: color.withValues(alpha: 0.3)),
          ),
          child: Center(
            child: Text(label,
                style: TextStyle(
                    color: color,
                    fontSize: 12,
                    fontWeight: FontWeight.w600)),
          ),
        ),
      );
}

class _TenancyDropdown extends StatelessWidget {
  final AsyncValue<List<dynamic>> tenanciesAsync;
  final String? value;
  final ValueChanged<String?> onChanged;
  const _TenancyDropdown({
    required this.tenanciesAsync,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final pal = AbodePalette.of(context);
    return Container(
        padding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
        decoration: BoxDecoration(
          color: pal.card,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: pal.border),
        ),
        child: tenanciesAsync.when(
          loading: () => const SizedBox(
              height: 40,
              child: Center(
                  child: CircularProgressIndicator(
                      color: _purple, strokeWidth: 2))),
          error: (_, __) => const SizedBox(height: 40),
          data: (tenancies) => DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: value,
              hint:  Text('Select property…',
                  style: TextStyle(color: pal.muted, fontSize: 14)),
              dropdownColor: pal.surface,
              style: TextStyle(color: pal.text, fontSize: 14),
              isExpanded: true,
              items: tenancies
                  .map((t) {
                    final address =
                        '${t.addressLine1}, ${t.postcode}';
                    return DropdownMenuItem<String>(
                      value: t.id as String,
                      child: Text(address,
                          overflow: TextOverflow.ellipsis),
                    );
                  })
                  .toList(),
              onChanged: onChanged,
            ),
          ),
        ),
      );
  }
}

class _DatePickerTile extends StatelessWidget {
  final DateTime date;
  final VoidCallback onTap;
  final Color? color;
  const _DatePickerTile(
      {required this.date, required this.onTap, this.color});

  @override
  Widget build(BuildContext context) {
    final pal = AbodePalette.of(context);
    final fmt = DateFormat('d MMM yyyy');
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(
            horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: pal.card,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: pal.border),
        ),
        child: Row(
          children: [
            Icon(Icons.calendar_today_outlined,
                size: 16, color: color ?? pal.muted),
            const SizedBox(width: 10),
            Text(fmt.format(date),
                style: TextStyle(
                    color: color ?? pal.text,
                    fontSize: 14,
                    fontWeight: FontWeight.w500)),
            const Spacer(),
             Icon(Icons.chevron_right_rounded,
                color: pal.muted, size: 18),
          ],
        ),
      ),
    );
  }
}

class _SaveButton extends StatelessWidget {
  final String label;
  final bool saving;
  final Color color;
  final VoidCallback onTap;
  const _SaveButton({
    required this.label,
    required this.saving,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) => SizedBox(
        width: double.infinity,
        child: GestureDetector(
          onTap: saving ? null : onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            padding: const EdgeInsets.symmetric(vertical: 14),
            decoration: BoxDecoration(
              color: saving
                  ? color.withValues(alpha: 0.4)
                  : color,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Center(
              child: saving
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                          color: Colors.white, strokeWidth: 2))
                  : Text(label,
                      style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                          fontSize: 15)),
            ),
          ),
        ),
      );
}

class _DarkTextField extends StatelessWidget {
  final TextEditingController controller;
  final String hint;
  final int maxLines;
  final TextInputType? keyboardType;
  final ValueChanged<String>? onChanged;
  const _DarkTextField({
    required this.controller,
    required this.hint,
    this.maxLines = 1,
    this.keyboardType,
    this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final pal = AbodePalette.of(context);
    return TextField(
        controller: controller,
        maxLines: maxLines,
        keyboardType: keyboardType,
        onChanged: onChanged,
        style: TextStyle(color: pal.text, fontSize: 14),
        decoration: InputDecoration(
          hintText: hint,
          hintStyle:
              TextStyle(color: pal.muted, fontSize: 14),
          filled: true,
          fillColor: pal.card,
          contentPadding: const EdgeInsets.symmetric(
              horizontal: 14, vertical: 12),
          border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: BorderSide(color: pal.border)),
          enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: BorderSide(color: pal.border)),
          focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(
                  color: _purple, width: 1.5)),
        ),
      );
  }
}

class _SectionLabel extends StatelessWidget {
  final String label;
  const _SectionLabel(this.label);
  @override
  Widget build(BuildContext context) {
    final pal = AbodePalette.of(context);
    return Text(label,
      style:  TextStyle(
          color: pal.sub,
          fontSize: 12,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.3));
  }
}

class _SelectChip extends StatelessWidget {
  final String label;
  final bool selected;
  final Color color;
  const _SelectChip(
      {required this.label,
      required this.selected,
      required this.color});
  @override
  Widget build(BuildContext context) {
    final pal = AbodePalette.of(context);
    return Container(
        padding: const EdgeInsets.symmetric(
            horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: selected ? color.withValues(alpha: 0.15) : pal.card,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
              color: selected
                  ? color.withValues(alpha: 0.5)
                  : pal.border),
        ),
        child: Text(label,
            style: TextStyle(
                color: selected ? color : pal.sub,
                fontSize: 12,
                fontWeight: selected
                    ? FontWeight.w600
                    : FontWeight.w400)),
      );
  }
}