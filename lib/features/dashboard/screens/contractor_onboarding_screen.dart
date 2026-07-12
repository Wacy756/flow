import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart' show Uint8List, kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/supabase/supabase_client.dart';

import '../../../core/theme/app_colors.dart';
import '../models/service_area.dart';
import '../providers/dashboard_providers.dart';

// ─── Work types ───────────────────────────────────────────────────────────────

const _allWorkTypes = [
  ('Plumbing',           Icons.water_drop_outlined),
  ('Electrical',         Icons.bolt_outlined),
  ('Boiler & Heating',   Icons.thermostat_outlined),
  ('Roofing',            Icons.roofing_outlined),
  ('Damp & Mould',       Icons.water_damage_outlined),
  ('General Repairs',    Icons.build_outlined),
  ('Carpentry',          Icons.handyman_outlined),
  ('Painting',           Icons.format_paint_outlined),
  ('Pest Control',       Icons.bug_report_outlined),
  ('Locksmith',          Icons.lock_outlined),
  ('Cleaning',           Icons.cleaning_services_outlined),
  ('Landscaping',        Icons.yard_outlined),
];

// ─── Entry ────────────────────────────────────────────────────────────────────

class ContractorOnboardingScreen extends ConsumerStatefulWidget {
  final VoidCallback onComplete;
  const ContractorOnboardingScreen({super.key, required this.onComplete});

  @override
  ConsumerState<ContractorOnboardingScreen> createState() =>
      _ContractorOnboardingScreenState();
}

class _ContractorOnboardingScreenState
    extends ConsumerState<ContractorOnboardingScreen> {
  int _step = 0;
  static const _totalSteps = 4;

  // Step 1 — work types
  final Set<String> _selectedWorkTypes = {};

  // Step 2 — service areas
  final List<String> _postcodes = [];
  final _postcodeCtrl = TextEditingController();

  // Step 3 — documents
  final List<_DocEntry> _docs = [];

  // Step 4 — bank details
  final _bankNameCtrl    = TextEditingController();
  final _sortCodeCtrl    = TextEditingController();
  final _accountCtrl     = TextEditingController();
  final _companyRegCtrl  = TextEditingController();

  bool _submitting = false;
  String? _error;

  bool get _needsGasSafe =>
      _selectedWorkTypes.any((t) => t.toLowerCase().contains('boiler') || t.toLowerCase().contains('heating'));
  bool get _needsElectrical =>
      _selectedWorkTypes.any((t) => t.toLowerCase().contains('electrical'));

  @override
  void dispose() {
    _postcodeCtrl.dispose();
    _bankNameCtrl.dispose();
    _sortCodeCtrl.dispose();
    _accountCtrl.dispose();
    _companyRegCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = AbodePalette.of(context);
    return Scaffold(
      backgroundColor: p.bg,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final column = Column(children: [
              _buildTopBar(p),
              _buildProgressBar(p),
              Expanded(child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 220),
                child: _buildStep(p),
              )),
              _buildBottomBar(p),
            ]);
            // Mobile (< 600px): full-bleed phone layout, unchanged.
            if (constraints.maxWidth < 600) return column;
            // Web/desktop: a centred, width- and height-capped card so the
            // flow reads as a designed panel rather than a stretched phone screen.
            return Center(
              child: Container(
                margin: const EdgeInsets.symmetric(vertical: 32),
                constraints:
                    const BoxConstraints(maxWidth: 480, maxHeight: 760),
                clipBehavior: Clip.antiAlias,
                decoration: BoxDecoration(
                  color: p.surface,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: p.border),
                  boxShadow: p.cardShadow,
                ),
                child: column,
              ),
            );
          },
        ),
      ),
    );
  }

  // ── Top bar ─────────────────────────────────────────────────────────────────

  Widget _buildTopBar(AbodePalette p) => Padding(
    padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
    child: Row(children: [
      if (_step > 0)
        GestureDetector(
          onTap: () => setState(() => _step--),
          child: Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: p.card, borderRadius: BorderRadius.circular(10),
              border: Border.all(color: p.border),
            ),
            child: Icon(Icons.arrow_back_rounded, size: 18, color: p.text),
          ),
        )
      else
        const SizedBox(width: 36),
      Expanded(
        child: Column(children: [
          Text(_stepTitle,
              style: TextStyle(color: p.text, fontSize: 16, fontWeight: FontWeight.w700),
              textAlign: TextAlign.center),
          Text('Step ${_step + 1} of $_totalSteps',
              style: TextStyle(color: p.muted, fontSize: 12)),
        ]),
      ),
      const SizedBox(width: 36),
    ]),
  );

  String get _stepTitle => switch (_step) {
    0 => 'What do you do?',
    1 => 'Where do you work?',
    2 => 'Your documents',
    _ => 'Payment details',
  };

  Widget _buildProgressBar(AbodePalette p) => Padding(
    padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
    child: Row(children: List.generate(_totalSteps, (i) {
      final filled = i <= _step;
      return Expanded(
        child: Container(
          margin: EdgeInsets.only(right: i < _totalSteps - 1 ? 6 : 0),
          height: 4,
          decoration: BoxDecoration(
            color: filled ? p.orange : p.border,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
      );
    })),
  );

  // ── Steps ────────────────────────────────────────────────────────────────────

  Widget _buildStep(AbodePalette p) => switch (_step) {
    0 => _StepWorkTypes(
          key: const ValueKey(0),
          selected: _selectedWorkTypes,
          onToggle: (t) => setState(() {
            _selectedWorkTypes.contains(t)
                ? _selectedWorkTypes.remove(t)
                : _selectedWorkTypes.add(t);
          }),
          p: p,
        ),
    1 => _StepServiceAreas(
          key: const ValueKey(1),
          postcodes: _postcodes,
          controller: _postcodeCtrl,
          onAdd: _addPostcode,
          onRemove: (v) => setState(() => _postcodes.remove(v)),
          p: p,
        ),
    2 => _StepDocuments(
          key: const ValueKey(2),
          docs: _docs,
          needsGasSafe: _needsGasSafe,
          needsElectrical: _needsElectrical,
          onAddDoc: _addDoc,
          onRemoveDoc: (i) => setState(() => _docs.removeAt(i)),
          p: p,
        ),
    _ => _StepBankDetails(
          key: const ValueKey(3),
          bankNameCtrl: _bankNameCtrl,
          sortCodeCtrl: _sortCodeCtrl,
          accountCtrl: _accountCtrl,
          companyRegCtrl: _companyRegCtrl,
          error: _error,
          p: p,
        ),
  };

  void _addPostcode() {
    final v = _postcodeCtrl.text.trim().toUpperCase();
    if (v.isNotEmpty && !_postcodes.contains(v)) {
      setState(() { _postcodes.add(v); _postcodeCtrl.clear(); });
    }
  }

  Future<void> _addDoc(String docType) async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf', 'jpg', 'jpeg', 'png'],
      withData: kIsWeb,
    );
    if (result == null || result.files.isEmpty) return;
    final file = result.files.first;
    if (!mounted) return;
    setState(() => _docs.add(_DocEntry(
      docType: docType,
      localPath: file.path,
      bytes: file.bytes,
      fileName: file.name,
    )));
  }

  // ── Bottom bar ───────────────────────────────────────────────────────────────

  bool get _canProceed => switch (_step) {
    0 => _selectedWorkTypes.isNotEmpty,
    1 => _postcodes.isNotEmpty,
    2 => _docs.any((d) => d.docType == 'public_liability'),
    _ => _bankNameCtrl.text.trim().isNotEmpty &&
         _sortCodeCtrl.text.trim().isNotEmpty &&
         _accountCtrl.text.trim().isNotEmpty,
  };

  Widget _buildBottomBar(AbodePalette p) => SafeArea(
    top: false,
    child: Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        // Step 2 hint
        if (_step == 2 && !_docs.any((d) => d.docType == 'public_liability'))
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
              'Public Liability Insurance is required to proceed',
              style: TextStyle(color: p.red, fontSize: 12),
              textAlign: TextAlign.center,
            ),
          ),
        GestureDetector(
          onTap: _canProceed && !_submitting ? _onNext : null,
          child: Container(
            height: 52,
            decoration: BoxDecoration(
              color: _canProceed ? p.orange : p.border.withValues(alpha: 0.5),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Center(
              child: _submitting
                  ? const SizedBox(
                      width: 22, height: 22,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                  : Text(
                      _step < _totalSteps - 1 ? 'Continue' : 'Submit for review',
                      style: TextStyle(
                        color: _canProceed ? Colors.white : p.muted,
                        fontSize: 15, fontWeight: FontWeight.w700,
                      ),
                    ),
            ),
          ),
        ),
      ]),
    ),
  );

  Future<void> _onNext() async {
    if (_step < _totalSteps - 1) {
      setState(() => _step++);
      return;
    }

    setState(() { _submitting = true; _error = null; });

    try {
      // 1. Save contractor details
      final areas = _postcodes.map((prefix) =>
          ServiceArea(name: prefix, lat: 0, lng: 0, radius: 8000)).toList();

      final saved = await ref.read(saveContractorDetailsProvider.notifier).save(
        workTypes: _selectedWorkTypes.toList(),
        serviceAreas: areas,
      );
      if (!saved) throw Exception('Failed to save contractor details');

      // 2. Save bank details + optional company registration number
      await ref.read(saveContractorDetailsProvider.notifier).saveBankDetails(
        bankAccountName: _bankNameCtrl.text.trim(),
        sortCode: _sortCodeCtrl.text.trim(),
        accountNumber: _accountCtrl.text.trim(),
      );
      final companyReg = _companyRegCtrl.text.trim();
      if (companyReg.isNotEmpty) {
        await supabase.from('contractor_details').update({
          'companies_house_number': companyReg,
        }).eq('contractor_id', supabase.auth.currentUser!.id);
      }

      // 3. Upload documents to Supabase Storage + collect metadata
      final userId = Supabase.instance.client.auth.currentUser!.id;
      final List<Map<String, dynamic>> docMeta = [];

      for (final doc in _docs) {
        final bytes = doc.bytes ??
            (doc.localPath != null
                ? File(doc.localPath!).readAsBytesSync()
                : null);
        if (bytes == null) continue;
        final ext = doc.fileName.split('.').last;
        final storagePath = 'contractor-docs/$userId/${doc.docType}_${DateTime.now().millisecondsSinceEpoch}.$ext';

        await Supabase.instance.client.storage
            .from('contractor-docs')
            .uploadBinary(storagePath, bytes,
                fileOptions: const FileOptions(upsert: true));

        final url = Supabase.instance.client.storage
            .from('contractor-docs')
            .getPublicUrl(storagePath);

        docMeta.add({
          'doc_type': doc.docType,
          'file_url': url,
          'file_name': doc.fileName,
          if (doc.certNumber != null) 'cert_number': doc.certNumber,
          if (doc.expiryDate != null)
            'expiry_date': doc.expiryDate!.toIso8601String().substring(0, 10),
        });
      }

      // 4. Submit for review
      final ok = await ref.read(submitForReviewProvider.notifier).submit(
        documents: docMeta,
      );
      if (!ok) throw Exception('Failed to submit for review');

      if (mounted) widget.onComplete();
    } catch (e) {
      setState(() { _submitting = false; _error = e.toString(); });
    }
  }
}

// ─── Doc entry (local state) ──────────────────────────────────────────────────

class _DocEntry {
  final String docType;
  final String? localPath;
  final Uint8List? bytes; // web: file paths don't exist, only bytes
  final String fileName;
  String? certNumber;
  DateTime? expiryDate;

  _DocEntry({
    required this.docType,
    required this.localPath,
    this.bytes,
    required this.fileName,
    this.certNumber,
    this.expiryDate,
  });
}

// ─── Step 1 — Work types ──────────────────────────────────────────────────────

class _StepWorkTypes extends StatelessWidget {
  final Set<String> selected;
  final void Function(String) onToggle;
  final AbodePalette p;
  const _StepWorkTypes({super.key, required this.selected, required this.onToggle, required this.p});

  bool get _needsGasSafe => selected.any(
      (t) => t.toLowerCase().contains('boiler') || t.toLowerCase().contains('heating'));
  bool get _needsElectrical => selected.any(
      (t) => t.toLowerCase().contains('electrical'));

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('Select every type of work you can take on.',
          style: TextStyle(color: p.sub, fontSize: 14, height: 1.4)),
      const SizedBox(height: 16),
      Wrap(
        spacing: 8, runSpacing: 8,
        children: _allWorkTypes.map((record) {
          final (label, icon) = record;
          final isSelected = selected.contains(label);
          return GestureDetector(
            onTap: () => onToggle(label),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 150),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: isSelected ? p.orange.withValues(alpha: 0.1) : p.card,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: isSelected ? p.orange.withValues(alpha: 0.4) : p.border),
                boxShadow: isSelected ? null : p.cardShadow,
              ),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Icon(icon, size: 16, color: isSelected ? p.orange : p.muted),
                const SizedBox(width: 8),
                Text(label, style: TextStyle(
                  color: isSelected ? p.orange : p.text,
                  fontSize: 13,
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                )),
              ]),
            ),
          );
        }).toList(),
      ),
      if (_needsGasSafe || _needsElectrical) ...[
        const SizedBox(height: 16),
        AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: p.amber.withValues(alpha: 0.07),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: p.amber.withValues(alpha: 0.2)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(children: [
                Icon(Icons.badge_outlined, size: 14, color: p.amber),
                const SizedBox(width: 6),
                Text('Certifications required',
                  style: TextStyle(
                    color: p.amber, fontSize: 12,
                    fontWeight: FontWeight.w700)),
              ]),
              const SizedBox(height: 8),
              if (_needsGasSafe)
                _CertHintRow(
                  icon: Icons.local_fire_department_outlined,
                  label: 'Gas Safe Certificate',
                  detail: 'Required for boiler & heating work',
                  p: p),
              if (_needsGasSafe && _needsElectrical)
                const SizedBox(height: 6),
              if (_needsElectrical)
                _CertHintRow(
                  icon: Icons.bolt_outlined,
                  label: 'NICEIC / NAPIT Certificate',
                  detail: 'Required for electrical work',
                  p: p),
            ],
          ),
        ),
      ],
    ]),
  );
}

class _CertHintRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String detail;
  final AbodePalette p;
  const _CertHintRow({
    required this.icon, required this.label,
    required this.detail, required this.p});

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Icon(icon, size: 14, color: p.sub),
      const SizedBox(width: 8),
      Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label, style: TextStyle(
            color: p.text, fontSize: 12, fontWeight: FontWeight.w600)),
          Text(detail, style: TextStyle(
            color: p.sub, fontSize: 11)),
        ])),
    ],
  );
}

// ─── Step 2 — Service areas ───────────────────────────────────────────────────

class _StepServiceAreas extends StatelessWidget {
  final List<String> postcodes;
  final TextEditingController controller;
  final VoidCallback onAdd;
  final void Function(String) onRemove;
  final AbodePalette p;
  const _StepServiceAreas({super.key, required this.postcodes, required this.controller,
      required this.onAdd, required this.onRemove, required this.p});

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('Add postcode prefixes for areas you cover (e.g. SW1, M1, B2).',
          style: TextStyle(color: p.sub, fontSize: 14, height: 1.4)),
      const SizedBox(height: 16),
      Row(children: [
        Expanded(
          child: TextField(
            controller: controller,
            textCapitalization: TextCapitalization.characters,
            style: TextStyle(color: p.text, fontWeight: FontWeight.w600),
            decoration: InputDecoration(
              hintText: 'e.g. SW1',
              hintStyle: TextStyle(color: p.muted),
              filled: true, fillColor: p.card,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: p.border)),
              enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: p.border)),
              focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: p.orange, width: 1.5)),
              contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            ),
            onSubmitted: (_) => onAdd(),
          ),
        ),
        const SizedBox(width: 10),
        GestureDetector(
          onTap: onAdd,
          child: Container(
            height: 48, width: 48,
            decoration: BoxDecoration(color: p.orange, borderRadius: BorderRadius.circular(10)),
            child: const Icon(Icons.add, color: Colors.white),
          ),
        ),
      ]),
      if (postcodes.isNotEmpty) ...[
        const SizedBox(height: 14),
        Wrap(
          spacing: 8, runSpacing: 8,
          children: postcodes.map((pc) => Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
            decoration: BoxDecoration(
              color: p.orange.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: p.orange.withValues(alpha: 0.3)),
            ),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Text(pc, style: TextStyle(color: p.orange, fontSize: 13, fontWeight: FontWeight.w700)),
              const SizedBox(width: 6),
              GestureDetector(onTap: () => onRemove(pc),
                  child: Icon(Icons.close, size: 14, color: p.orange)),
            ]),
          )).toList(),
        ),
      ],
    ]),
  );
}

// ─── Step 3 — Documents ───────────────────────────────────────────────────────

class _StepDocuments extends StatelessWidget {
  final List<_DocEntry> docs;
  final bool needsGasSafe;
  final bool needsElectrical;
  final Future<void> Function(String docType) onAddDoc;
  final void Function(int) onRemoveDoc;
  final AbodePalette p;

  const _StepDocuments({
    super.key, required this.docs, required this.needsGasSafe,
    required this.needsElectrical, required this.onAddDoc,
    required this.onRemoveDoc, required this.p,
  });

  @override
  Widget build(BuildContext context) {
    final required = [
      ('public_liability', 'Public Liability Insurance', Icons.shield_outlined, true),
      if (needsGasSafe)
        ('gas_safe', 'Gas Safe Certificate', Icons.local_fire_department_outlined, true),
      if (needsElectrical)
        ('niceic', 'Electrical Competency Cert', Icons.bolt_outlined, true),
    ];

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('Upload your certifications for review. All documents are kept securely.',
            style: TextStyle(color: p.sub, fontSize: 14, height: 1.4)),
        const SizedBox(height: 4),
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: p.amber.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: p.amber.withValues(alpha: 0.2)),
          ),
          child: Row(children: [
            Icon(Icons.info_outline, size: 14, color: p.amber),
            const SizedBox(width: 8),
            Expanded(child: Text(
              'You will only be able to take jobs once our team has verified your documents (usually 1–2 working days).',
              style: TextStyle(color: p.sub, fontSize: 12, height: 1.4),
            )),
          ]),
        ),
        const SizedBox(height: 20),
        ...required.map((r) {
          final (docType, label, icon, _) = r;
          final uploaded = docs.where((d) => d.docType == docType).toList();
          return _DocUploadTile(
            docType: docType,
            label: label,
            icon: icon,
            uploaded: uploaded,
            onAdd: () => onAddDoc(docType),
            onRemove: (i) {
              final idx = docs.indexWhere((d) => d.docType == docType && d.fileName == uploaded[i].fileName);
              if (idx >= 0) onRemoveDoc(idx);
            },
            p: p,
          );
        }),
      ]),
    );
  }
}

class _DocUploadTile extends StatelessWidget {
  final String docType;
  final String label;
  final IconData icon;
  final List<_DocEntry> uploaded;
  final VoidCallback onAdd;
  final void Function(int) onRemove;
  final AbodePalette p;

  const _DocUploadTile({
    required this.docType, required this.label, required this.icon,
    required this.uploaded, required this.onAdd, required this.onRemove, required this.p,
  });

  @override
  Widget build(BuildContext context) {
    final isDone = uploaded.isNotEmpty;
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isDone ? p.green.withValues(alpha: 0.04) : p.card,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: isDone ? p.green.withValues(alpha: 0.25) : p.border),
        boxShadow: p.cardShadow,
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Container(
            width: 34, height: 34,
            decoration: BoxDecoration(
              color: isDone ? p.green.withValues(alpha: 0.12) : p.border.withValues(alpha: 0.5),
              borderRadius: BorderRadius.circular(9),
            ),
            child: Icon(isDone ? Icons.check_rounded : icon,
                size: 16, color: isDone ? p.green : p.muted),
          ),
          const SizedBox(width: 12),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(label, style: TextStyle(
                color: p.text, fontSize: 13, fontWeight: FontWeight.w600)),
            Text(isDone ? '${uploaded.length} file uploaded' : 'Required',
                style: TextStyle(
                    color: isDone ? p.green : p.red,
                    fontSize: 11, fontWeight: FontWeight.w500)),
          ])),
          GestureDetector(
            onTap: onAdd,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
              decoration: BoxDecoration(
                color: p.orange.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: p.orange.withValues(alpha: 0.25)),
              ),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Icon(Icons.upload_outlined, size: 13, color: p.orange),
                const SizedBox(width: 5),
                Text(isDone ? 'Replace' : 'Upload',
                    style: TextStyle(color: p.orange, fontSize: 12, fontWeight: FontWeight.w600)),
              ]),
            ),
          ),
        ]),
        ...uploaded.asMap().entries.map((e) => Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Row(children: [
            const SizedBox(width: 46),
            Icon(Icons.insert_drive_file_outlined, size: 13, color: p.sub),
            const SizedBox(width: 6),
            Expanded(child: Text(e.value.fileName,
                style: TextStyle(color: p.sub, fontSize: 12),
                maxLines: 1, overflow: TextOverflow.ellipsis)),
            GestureDetector(
              onTap: () => onRemove(e.key),
              child: Icon(Icons.close, size: 14, color: p.muted),
            ),
          ]),
        )),
      ]),
    );
  }
}

// ─── Step 4 — Bank details ────────────────────────────────────────────────────

class _StepBankDetails extends StatelessWidget {
  final TextEditingController bankNameCtrl;
  final TextEditingController sortCodeCtrl;
  final TextEditingController accountCtrl;
  final TextEditingController companyRegCtrl;
  final String? error;
  final AbodePalette p;
  const _StepBankDetails({super.key, required this.bankNameCtrl, required this.sortCodeCtrl,
      required this.accountCtrl, required this.companyRegCtrl,
      required this.p, this.error});

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('We need your bank details to send payouts after jobs are completed.',
          style: TextStyle(color: p.sub, fontSize: 14, height: 1.4)),
      const SizedBox(height: 8),
      Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: p.blue.withValues(alpha: 0.06),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: p.blue.withValues(alpha: 0.15)),
        ),
        child: Row(children: [
          Icon(Icons.lock_outline, size: 14, color: p.blue),
          const SizedBox(width: 8),
          Expanded(child: Text('Your bank details are encrypted and stored securely.',
              style: TextStyle(color: p.sub, fontSize: 12))),
        ]),
      ),
      const SizedBox(height: 20),
      _BankField(label: 'Account holder name', controller: bankNameCtrl, hint: 'John Smith', p: p),
      const SizedBox(height: 12),
      _BankField(label: 'Sort code', controller: sortCodeCtrl, hint: '00-00-00',
          keyboardType: TextInputType.number, p: p),
      const SizedBox(height: 12),
      _BankField(label: 'Account number', controller: accountCtrl, hint: '12345678',
          keyboardType: TextInputType.number, p: p),
      const SizedBox(height: 20),
      Divider(height: 1, color: p.border),
      const SizedBox(height: 16),
      Text('Limited company (optional)',
        style: TextStyle(color: p.text, fontSize: 14, fontWeight: FontWeight.w700)),
      const SizedBox(height: 4),
      Text('If you operate as a limited company, enter your Companies House number. '
          'This allows admin to verify your registration.',
        style: TextStyle(color: p.sub, fontSize: 12, height: 1.4)),
      const SizedBox(height: 12),
      _BankField(
        label: 'Companies House number (optional)',
        controller: companyRegCtrl,
        hint: '12345678',
        p: p,
      ),
      if (error != null) ...[
        const SizedBox(height: 12),
        Text(error!, style: TextStyle(color: p.red, fontSize: 13)),
      ],
    ]),
  );
}

class _BankField extends StatelessWidget {
  final String label;
  final TextEditingController controller;
  final String hint;
  final TextInputType keyboardType;
  final AbodePalette p;
  const _BankField({required this.label, required this.controller, required this.hint,
      required this.p, this.keyboardType = TextInputType.text});

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(label, style: TextStyle(color: p.sub, fontSize: 12, fontWeight: FontWeight.w600)),
      const SizedBox(height: 6),
      TextField(
        controller: controller,
        keyboardType: keyboardType,
        style: TextStyle(color: p.text, fontSize: 15),
        decoration: InputDecoration(
          hintText: hint, hintStyle: TextStyle(color: p.muted),
          filled: true, fillColor: p.card,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: p.border)),
          enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: p.border)),
          focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: p.orange, width: 1.5)),
          contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        ),
      ),
    ],
  );
}
