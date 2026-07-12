import 'package:flow_app/core/widgets/abode_date_picker.dart';
import 'package:flow_app/core/widgets/adaptive_sheet.dart';
import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart' show Uint8List, kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show FileOptions;

import '../../../core/supabase/supabase_client.dart';
import '../../../core/theme/app_colors.dart';
import '../models/contractor_profile.dart';
import '../providers/dashboard_providers.dart';

const _accent = Color(0xFFF97316);

void showCertRenewalSheet(BuildContext context) {
  showAdaptiveSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => const _CertRenewalSheet(),
  );
}

class _CertRenewalSheet extends ConsumerStatefulWidget {
  const _CertRenewalSheet();

  @override
  ConsumerState<_CertRenewalSheet> createState() => _CertRenewalSheetState();
}

class _DocEntry {
  final String docType;
  String? localPath;
  Uint8List? bytes; // web: file paths don't exist, only bytes
  String? fileName;
  String? certNumber;
  DateTime? expiryDate;
  bool uploading = false;
  bool uploaded = false;
  _DocEntry(this.docType);
}

class _CertRenewalSheetState extends ConsumerState<_CertRenewalSheet> {
  bool _saving = false;
  String? _error;

  final _entries = <_DocEntry>[
    _DocEntry('public_liability'),
    _DocEntry('gas_safe'),
    _DocEntry('niceic'),
  ];

  static const _labels = {
    'public_liability': 'Public Liability Insurance',
    'gas_safe': 'Gas Safe Certificate',
    'niceic': 'NICEIC / Electrical',
  };

  static const _icons = {
    'public_liability': Icons.shield_outlined,
    'gas_safe': Icons.local_fire_department_outlined,
    'niceic': Icons.electrical_services_outlined,
  };

  @override
  Widget build(BuildContext context) {
    final p = AbodePalette.of(context);
    final hasAny = _entries.any((e) => e.localPath != null);

    return DraggableScrollableSheet(
      initialChildSize: 0.75,
      minChildSize: 0.5,
      maxChildSize: 0.95,
      expand: false,
      builder: (_, scrollCtrl) => Container(
        decoration: BoxDecoration(
          color: p.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 12),
            child: Row(children: [
              Container(
                width: 38, height: 38,
                decoration: BoxDecoration(
                  color: _accent.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.upload_file_outlined,
                    color: _accent, size: 20),
              ),
              const SizedBox(width: 12),
              Text('Renew Certifications',
                  style: TextStyle(color: p.text, fontSize: 17,
                      fontWeight: FontWeight.w700)),
            ]),
          ),
          Divider(color: p.border, height: 1),

          Expanded(
            child: ListView(
              controller: scrollCtrl,
              padding: const EdgeInsets.all(20),
              children: [
                Text(
                  'Upload updated documents below. Only the document types you '
                  'add will be submitted — others remain unchanged.',
                  style: TextStyle(color: p.sub, fontSize: 13, height: 1.4),
                ),
                const SizedBox(height: 20),

                ..._entries.map((entry) => _DocTile(
                  entry: entry,
                  p: p,
                  onPick: () => _pickFile(entry),
                  onCertNumber: (v) => setState(() => entry.certNumber = v),
                  onExpiry: (d) => setState(() => entry.expiryDate = d),
                )),

                if (_error != null) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: p.red.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: p.red.withValues(alpha: 0.2)),
                    ),
                    child: Text(_error!,
                        style: TextStyle(color: p.red, fontSize: 12)),
                  ),
                ],
                const SizedBox(height: 24),

                ElevatedButton(
                  onPressed: (!hasAny || _saving) ? null : _submit,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _accent,
                    minimumSize: const Size(double.infinity, 50),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14)),
                    elevation: 0,
                  ),
                  child: _saving
                      ? const SizedBox(
                          width: 20, height: 20,
                          child: CircularProgressIndicator(
                              strokeWidth: 2, color: Colors.white))
                      : const Text('Submit for Review',
                          style: TextStyle(color: Colors.white, fontSize: 15,
                              fontWeight: FontWeight.w700)),
                ),
                const SizedBox(height: 8),
                Text(
                  'An admin will review your updated documents within 1–2 working days.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: p.muted, fontSize: 11),
                ),
                const SizedBox(height: 16),
              ],
            ),
          ),
        ]),
      ),
    );
  }

  Future<void> _pickFile(_DocEntry entry) async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf', 'jpg', 'jpeg', 'png', 'heic'],
      withData: kIsWeb,
    );
    if (result == null || result.files.isEmpty) return;
    final file = result.files.first;
    setState(() {
      entry.localPath = file.path;
      entry.bytes     = file.bytes;
      entry.fileName  = file.name;
    });
  }

  Future<void> _submit() async {
    setState(() { _saving = true; _error = null; });
    final user = supabase.auth.currentUser;
    if (user == null) { setState(() { _saving = false; }); return; }

    try {
      final toUpload =
          _entries.where((e) => e.bytes != null || e.localPath != null).toList();
      final docs = <Map<String, dynamic>>[];

      for (final entry in toUpload) {
        final ext      = entry.fileName!.split('.').last;
        final ts       = DateTime.now().millisecondsSinceEpoch;
        final path     = '${user.id}/${entry.docType}_$ts.$ext';
        final bytes    = entry.bytes ?? await File(entry.localPath!).readAsBytes();

        await supabase.storage.from('contractor-docs').uploadBinary(
          path, bytes,
          fileOptions: FileOptions(
            contentType: _mimeType(ext), upsert: true),
        );
        final url = supabase.storage
            .from('contractor-docs')
            .getPublicUrl(path);

        docs.add({
          'doc_type':    entry.docType,
          'file_url':    url,
          'file_name':   entry.fileName!,
          if (entry.certNumber?.isNotEmpty == true)
            'cert_number': entry.certNumber,
          if (entry.expiryDate != null)
            'expiry_date': entry.expiryDate!.toIso8601String(),
          'status':      'pending',
        });
      }

      // Insert new document rows
      await supabase.from('contractor_documents').insert(
        docs.map((d) => {...d, 'contractor_id': user.id}).toList(),
      );

      // Set back to pending_review so admin re-vets
      await supabase.from('contractor_details').update({
        'verification_status':     'pending_review',
        'submitted_for_review_at': DateTime.now().toIso8601String(),
      }).eq('contractor_id', user.id);

      ref.invalidate(contractorProfileProvider);
      ref.invalidate(contractorDocumentsProvider);

      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      setState(() { _error = 'Upload failed — please try again.'; _saving = false; });
    }
  }

  String _mimeType(String ext) => switch (ext.toLowerCase()) {
    'pdf'  => 'application/pdf',
    'jpg'  => 'image/jpeg',
    'jpeg' => 'image/jpeg',
    'png'  => 'image/png',
    _      => 'application/octet-stream',
  };
}

// ─── Individual doc tile ──────────────────────────────────────────────────────
class _DocTile extends StatefulWidget {
  final _DocEntry entry;
  final AbodePalette p;
  final VoidCallback onPick;
  final ValueChanged<String> onCertNumber;
  final ValueChanged<DateTime> onExpiry;
  const _DocTile({
    required this.entry,
    required this.p,
    required this.onPick,
    required this.onCertNumber,
    required this.onExpiry,
  });
  @override State<_DocTile> createState() => _DocTileState();
}

class _DocTileState extends State<_DocTile> {
  final _certCtrl = TextEditingController();
  bool _expanded = false;

  @override
  void dispose() {
    _certCtrl.dispose();
    super.dispose();
  }

  static const _labels = {
    'public_liability': 'Public Liability Insurance',
    'gas_safe': 'Gas Safe Certificate',
    'niceic': 'NICEIC / Electrical',
  };

  @override
  Widget build(BuildContext context) {
    final p       = widget.p;
    final e       = widget.entry;
    final hasFile = e.localPath != null;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Container(
        decoration: BoxDecoration(
          color: p.card,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: hasFile ? _accent.withValues(alpha: 0.35) : p.border),
        ),
        child: Column(children: [
          // ── Header row ──────────────────────────────────────────────────
          InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: widget.onPick,
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(children: [
                Container(
                  width: 34, height: 34,
                  decoration: BoxDecoration(
                    color: hasFile
                        ? _accent.withValues(alpha: 0.12)
                        : p.bg,
                    borderRadius: BorderRadius.circular(9),
                    border: Border.all(
                        color: hasFile ? _accent.withValues(alpha: 0.3)
                            : p.border),
                  ),
                  child: Icon(
                    hasFile ? Icons.description_outlined
                        : Icons.upload_outlined,
                    size: 17,
                    color: hasFile ? _accent : p.muted,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _labels[e.docType] ?? e.docType,
                      style: TextStyle(color: p.text, fontSize: 13,
                          fontWeight: FontWeight.w600),
                    ),
                    Text(
                      hasFile ? e.fileName! : 'Tap to choose file',
                      style: TextStyle(
                        color: hasFile ? _accent : p.muted,
                        fontSize: 11,
                      ),
                      maxLines: 1, overflow: TextOverflow.ellipsis,
                    ),
                  ],
                )),
                if (hasFile)
                  GestureDetector(
                    onTap: () => setState(() => _expanded = !_expanded),
                    child: Icon(
                      _expanded
                          ? Icons.keyboard_arrow_up_rounded
                          : Icons.keyboard_arrow_down_rounded,
                      color: p.muted, size: 20,
                    ),
                  ),
              ]),
            ),
          ),

          // ── Expandable cert details ──────────────────────────────────────
          if (hasFile && _expanded) ...[
            Divider(color: p.border, height: 1),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
              child: Column(children: [
                TextField(
                  controller: _certCtrl,
                  onChanged: widget.onCertNumber,
                  decoration: InputDecoration(
                    hintText: 'Certificate / registration number (optional)',
                    hintStyle: TextStyle(color: p.muted, fontSize: 12),
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 10),
                    filled: true,
                    fillColor: p.bg,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: BorderSide(color: p.border),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: BorderSide(color: p.border),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: BorderSide(color: _accent),
                    ),
                  ),
                  style: TextStyle(color: p.text, fontSize: 13),
                ),
                const SizedBox(height: 8),
                GestureDetector(
                  onTap: () async {
                    final picked = await showAbodeDatePicker(
                      context,
                      initialDate: DateTime.now().add(const Duration(days: 365)),
                      firstDate: DateTime.now(),
                      lastDate: DateTime.now().add(const Duration(days: 365 * 10)),
                    );
                    if (picked != null) widget.onExpiry(picked);
                    setState(() {});
                  },
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 10),
                    decoration: BoxDecoration(
                      color: p.bg,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: p.border),
                    ),
                    child: Row(children: [
                      Icon(Icons.calendar_today_outlined,
                          size: 14, color: p.muted),
                      const SizedBox(width: 8),
                      Text(
                        widget.entry.expiryDate != null
                            ? 'Expires: ${widget.entry.expiryDate!.day}/'
                              '${widget.entry.expiryDate!.month}/'
                              '${widget.entry.expiryDate!.year}'
                            : 'Set expiry date (optional)',
                        style: TextStyle(
                            color: widget.entry.expiryDate != null
                                ? p.text : p.muted,
                            fontSize: 12),
                      ),
                    ]),
                  ),
                ),
              ]),
            ),
          ],
        ]),
      ),
    );
  }
}
