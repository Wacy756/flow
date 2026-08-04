import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/dialogs.dart';
import '../../../core/widgets/adaptive_sheet.dart';
import '../models/compliance_doc.dart';
import '../providers/dashboard_providers.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flow_app/core/widgets/abode_toast.dart';

// ─── Doc type metadata ────────────────────────────────────────────────────────

/// Official source Abode can serve directly, for documents that are public
/// government publications rather than something a landlord uploads.
class _OfficialSource {
  final String url;
  final String note;
  const _OfficialSource({required this.url, required this.note});
}

class _DocMeta {
  final String label;
  final String? subtitle;
  final IconData icon;
  final Color color;
  final String section;

  /// Set when the document is a public publication Abode can provide itself,
  /// so it never sits at "Pending" waiting on a landlord upload.
  final _OfficialSource? official;

  /// Plain-English explanation shown when the document has not been provided —
  /// what it is and whether the landlord is obliged to give it to you.
  final String? whyItMatters;

  const _DocMeta({
    required this.label,
    this.subtitle,
    required this.icon,
    required this.color,
    required this.section,
    this.official,
    this.whyItMatters,
  });
}

const _kDocMeta = <String, _DocMeta>{
  'Tenancy agreement': _DocMeta(
    label: 'Tenancy Agreement',
    subtitle: 'Signed rental contract',
    icon: Icons.handshake_outlined,
    color: Color(0xFF14B8A6),
    section: 'Tenancy Documents',
    whyItMatters:
        'Your signed contract. It sets the rent, the length of the tenancy and '
        'what each side is responsible for. You should have a copy of whatever '
        'you signed — ask your landlord or agent to share it here.',
  ),
  'How to Rent Guide': _DocMeta(
    label: 'How to Rent Guide',
    subtitle: 'Government guide — provided by Abode',
    icon: Icons.menu_book_outlined,
    color: Color(0xFF3B82F6),
    section: 'Tenancy Documents',
    // A free government publication, identical for every tenancy in England.
    // No landlord should be uploading a PDF of it, and it should never sit at
    // "Pending" — so Abode serves it directly.
    official: _OfficialSource(
      url: 'https://www.gov.uk/government/publications/how-to-rent',
      note:
          'This is the official government guide, published on gov.uk. Landlords '
          'in England must give tenants the version that was current when the '
          'tenancy started (or was renewed) — earlier versions are listed on the '
          'same page. Abode links to the official source so you always have it.',
    ),
  ),
  'EPC (Energy Performance Certificate)': _DocMeta(
    label: 'Energy Performance Certificate',
    subtitle: 'EPC rating for this property',
    icon: Icons.bolt_outlined,
    color: Color(0xFFF59E0B),
    section: 'Safety Certificates',
    whyItMatters:
        'Shows how energy efficient the property is, rated A to G. Landlords '
        'must provide one to tenants, and it affects your running costs.',
  ),
  'Gas Safety': _DocMeta(
    label: 'Gas Safety Certificate',
    subtitle: 'Annual gas safety inspection',
    icon: Icons.local_fire_department_outlined,
    color: Color(0xFFEF4444),
    section: 'Safety Certificates',
    whyItMatters:
        'If the property has gas appliances, they must be checked every 12 '
        'months by a Gas Safe registered engineer, and you should be given a '
        'copy of the record. This one is about your safety — chase it.',
  ),
  'EICR (Electrical Installation Condition Report)': _DocMeta(
    label: 'Electrical Condition Report',
    subtitle: 'EICR — wiring & installation safety',
    icon: Icons.electrical_services_outlined,
    color: Color(0xFF8B5CF6),
    section: 'Safety Certificates',
    whyItMatters:
        'Confirms the electrical installation is safe. Rented homes in England '
        'must be inspected at least every 5 years and tenants should be given a '
        'copy of the report.',
  ),
};

// ─── Public panel (used in landlord dashboard & elsewhere) ────────────────────

class ComplianceDocsPanel extends ConsumerWidget {
  final String tenancyId;
  final bool canUpload;

  const ComplianceDocsPanel({
    super.key,
    required this.tenancyId,
    this.canUpload = false,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = AbodePalette.of(context);
    final docsAsync = ref.watch(complianceDocsProvider(tenancyId));

    return docsAsync.when(
      loading: () => Padding(
        padding: const EdgeInsets.all(24),
        child: Center(child: CircularProgressIndicator(color: p.green)),
      ),
      error: (e, _) => Padding(
        padding: const EdgeInsets.all(16),
        child: Text('Error loading docs: $e',
            style: const TextStyle(color: Colors.red)),
      ),
      data: (docs) => _DocList(
        docs: docs,
        tenancyId: tenancyId,
        canUpload: canUpload,
        onRefresh: () => ref.invalidate(complianceDocsProvider(tenancyId)),
      ),
    );
  }
}

// ─── Full tenant documents page ───────────────────────────────────────────────

class TenantDocumentsView extends ConsumerWidget {
  final String tenancyId;
  final String propertyAddress;
  final String postcode;

  const TenantDocumentsView({
    super.key,
    required this.tenancyId,
    required this.propertyAddress,
    required this.postcode,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = AbodePalette.of(context);
    final docsAsync = ref.watch(complianceDocsProvider(tenancyId));

    return docsAsync.when(
      loading: () => Padding(
        padding: const EdgeInsets.all(32),
        child: Center(child: CircularProgressIndicator(color: p.green)),
      ),
      error: (e, _) => Padding(
        padding: const EdgeInsets.all(24),
        child: Text('Could not load documents: $e',
            style: TextStyle(color: p.sub)),
      ),
      data: (docs) {
        // Build sections
        final sections = <String, List<String>>{};
        for (final type in kComplianceDocTypes) {
          final meta = _kDocMeta[type];
          if (meta == null) continue;
          sections.putIfAbsent(meta.section, () => []).add(type);
        }

        final uploadedCount =
            docs.where((d) => d.id.isNotEmpty).length;

        return RefreshIndicator(
          color: const Color(0xFF14B8A6),
          onRefresh: () async =>
              ref.invalidate(complianceDocsProvider(tenancyId)),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 40),
            children: [
              // ── Property strip ─────────────────────────────────────────
              Container(
                margin: const EdgeInsets.only(bottom: 24),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: p.surface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: p.border, width: 0.5),
                ),
                child: Row(children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: const Color(0xFF14B8A6).withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(Icons.home_work_outlined,
                        color: Color(0xFF14B8A6), size: 18),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(propertyAddress,
                            style: TextStyle(
                              color: p.text,
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            )),
                        Text(postcode,
                            style:
                                TextStyle(color: p.sub, fontSize: 12)),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: uploadedCount == kComplianceDocTypes.length
                          ? const Color(0xFF14B8A6).withValues(alpha: 0.12)
                          : p.bg,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: uploadedCount == kComplianceDocTypes.length
                            ? const Color(0xFF14B8A6).withValues(alpha: 0.3)
                            : p.border,
                      ),
                    ),
                    child: Text(
                      '$uploadedCount / ${kComplianceDocTypes.length}',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: uploadedCount == kComplianceDocTypes.length
                            ? const Color(0xFF14B8A6)
                            : p.sub,
                      ),
                    ),
                  ),
                ]),
              ),

              // ── Sections ───────────────────────────────────────────────
              for (final entry in sections.entries) ...[
                _SectionHeader(title: entry.key),
                const SizedBox(height: 10),
                _DocSection(
                  types: entry.value,
                  docs: docs,
                  tenancyId: tenancyId,
                  canUpload: false,
                ),
                const SizedBox(height: 24),
              ],
            ],
          ),
        );
      },
    );
  }
}

// ─── Doc section card ─────────────────────────────────────────────────────────

class _DocSection extends StatelessWidget {
  final List<String> types;
  final List<ComplianceDoc> docs;
  final String tenancyId;
  final bool canUpload;
  final VoidCallback? onRefresh;

  const _DocSection({
    required this.types,
    required this.docs,
    required this.tenancyId,
    required this.canUpload,
    this.onRefresh,
  });

  @override
  Widget build(BuildContext context) {
    final p = AbodePalette.of(context);
    return Container(
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: p.border, width: 0.5),
        boxShadow: p.cardShadow,
      ),
      child: Column(
        children: [
          for (int i = 0; i < types.length; i++) ...[
            _DocRow(
              type: types[i],
              doc: docs.firstWhere(
                (d) => d.docType == types[i],
                orElse: () => ComplianceDoc(
                  id: '',
                  tenancyId: tenancyId,
                  docType: types[i],
                  filePath: '',
                  fileName: '',
                ),
              ),
              canUpload: canUpload,
              isLast: i == types.length - 1,
              onRefresh: onRefresh,
            ),
          ],
        ],
      ),
    );
  }
}

// ─── Individual doc row ───────────────────────────────────────────────────────

class _DocRow extends StatefulWidget {
  final String type;
  final ComplianceDoc doc;
  final bool canUpload;
  final bool isLast;
  final VoidCallback? onRefresh;

  const _DocRow({
    required this.type,
    required this.doc,
    required this.canUpload,
    required this.isLast,
    this.onRefresh,
  });

  @override
  State<_DocRow> createState() => _DocRowState();
}

class _DocRowState extends State<_DocRow> {
  bool _uploading = false;

  bool get hasDoc => widget.doc.id.isNotEmpty;

  Future<void> _open() async {
    try {
      if (widget.doc.isExternal) {
        final url = Uri.parse(widget.doc.filePath.replaceFirst('EXT:', ''));
        await launchUrl(url, mode: LaunchMode.externalApplication);
        return;
      }
      final response = await Supabase.instance.client.storage
          .from('compliance-docs')
          .createSignedUrl(widget.doc.filePath, 60);
      await launchUrl(Uri.parse(response), mode: LaunchMode.externalApplication);
    } catch (e) {
      if (mounted) {
        showAbodeToast(context, 'Could not open document: $e');
      }
    }
  }

  Future<void> _openOfficial(_OfficialSource src) async {
    try {
      await launchUrl(Uri.parse(src.url), mode: LaunchMode.externalApplication);
    } catch (_) {
      if (mounted) showAbodeToast(context, 'Could not open gov.uk');
    }
  }

  /// Explains a document the landlord has not provided, and gives the tenant a
  /// ready-made message to chase it with.
  void _showPendingInfo(_DocMeta? meta) {
    final label = meta?.label ?? widget.type;
    showAdaptiveSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        final p = AbodePalette.of(ctx);
        final chase =
            'Hi, could you share the $label for the property please? '
            "It isn't in my Abode documents yet. Thanks.";
        return Container(
          decoration: BoxDecoration(
            color: p.surface,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          ),
          padding: const EdgeInsets.fromLTRB(22, 20, 22, 32),
          child: Column(mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Container(
                width: 40, height: 40,
                decoration: BoxDecoration(
                  color: (meta?.color ?? p.sub).withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(11)),
                child: Icon(meta?.icon ?? Icons.description_outlined,
                    color: meta?.color ?? p.sub, size: 20)),
              const SizedBox(width: 12),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(label, style: TextStyle(color: p.text, fontSize: 16,
                    fontWeight: FontWeight.w700, letterSpacing: -0.3)),
                Text('Not provided yet',
                    style: TextStyle(color: p.amber, fontSize: 12, fontWeight: FontWeight.w600)),
              ])),
            ]),
            if (meta?.whyItMatters != null) ...[
              const SizedBox(height: 18),
              Text(meta!.whyItMatters!,
                  style: TextStyle(color: p.sub, fontSize: 13.5, height: 1.55)),
            ],
            const SizedBox(height: 20),
            GestureDetector(
              onTap: () async {
                await Clipboard.setData(ClipboardData(text: chase));
                if (ctx.mounted) Navigator.pop(ctx);
                if (mounted) {
                  showAbodeToast(context, 'Message copied — paste it to your landlord');
                }
              },
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 14),
                decoration: BoxDecoration(
                  color: p.green, borderRadius: BorderRadius.circular(12)),
                alignment: Alignment.center,
                child: const Text('Copy a message to chase it',
                    style: TextStyle(color: Colors.white, fontSize: 14,
                        fontWeight: FontWeight.w700)),
              ),
            ),
            const SizedBox(height: 10),
            Text(
              'Abode cannot upload this for you — only your landlord or agent can '
              'provide it. Copy the message above and send it to them.',
              style: TextStyle(color: p.muted, fontSize: 11.5, height: 1.45)),
          ]),
        );
      },
    );
  }

  Future<void> _upload() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf', 'jpg', 'jpeg', 'png'],
      withData: true,
    );
    if (result == null || result.files.isEmpty) return;
    final file = result.files.first;
    final bytes = file.bytes;
    if (bytes == null) return;

    setState(() => _uploading = true);
    try {
      final uid = Supabase.instance.client.auth.currentUser!.id;
      final ext = file.extension ?? 'pdf';
      final path =
          '$uid/${widget.doc.tenancyId}_${widget.type}_${DateTime.now().millisecondsSinceEpoch}.$ext';

      await Supabase.instance.client.storage
          .from('compliance-docs')
          .uploadBinary(path, bytes);

      // Upsert row in compliance_docs (replace if doc_type already exists)
      await Supabase.instance.client.from('compliance_docs').upsert({
        'tenancy_id':  widget.doc.tenancyId,
        'doc_type':    widget.type,
        'file_path':   path,
        'file_name':   file.name,
        'uploaded_by': uid,
      }, onConflict: 'tenancy_id,doc_type');

      widget.onRefresh?.call();

      if (mounted) {
        showAbodeToast(context, '${widget.type} uploaded');
      }
    } catch (e) {
      if (mounted) {
        showAbodeToast(context, 'Upload failed: $e', isError: true);
      }
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  Future<void> _confirmReplace() async {
    final p = AbodePalette.of(context);
    final confirm = await showAbodeConfirmDialog(
      context,
      title: 'Replace document?',
      body: 'This will replace the existing ${widget.type} file.',
      confirmLabel: 'Replace',
      icon: Icons.upload_file_outlined,
    );
    if (confirm == true) await _upload();
  }

  @override
  Widget build(BuildContext context) {
    final p = AbodePalette.of(context);
    final meta = _kDocMeta[widget.type];
    final label = meta?.label ?? widget.type;
    final subtitle = meta?.subtitle;
    final icon = meta?.icon ?? Icons.description_outlined;
    final color = meta?.color ?? p.green;

    void onTap() {
      if (_uploading) return;
      if (hasDoc) {
        if (widget.canUpload) {
          _confirmReplace();
        } else {
          _open();
        }
      } else if (meta?.official != null) {
        // Public government publication — Abode provides it directly, for both
        // landlords and tenants. Never a dead row.
        _openOfficial(meta!.official!);
      } else if (widget.canUpload) {
        _upload();
      } else {
        // Was previously a no-op: a tenant tapping any "Pending" row got
        // nothing at all, with no explanation and no way to chase it.
        _showPendingInfo(meta);
      }
    }

    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: Row(
              children: [
                // Icon
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: hasDoc
                        ? color.withValues(alpha: 0.12)
                        : p.bg,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: _uploading
                      ? Padding(
                          padding: const EdgeInsets.all(11),
                          child: CircularProgressIndicator(
                              strokeWidth: 2, color: color),
                        )
                      : Icon(icon,
                          size: 20,
                          color: hasDoc ? color : p.muted),
                ),
                const SizedBox(width: 14),

                // Labels
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        label,
                        style: TextStyle(
                          color: p.text,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          height: 1.2,
                        ),
                      ),
                      if (subtitle != null) ...[
                        const SizedBox(height: 2),
                        Text(
                          subtitle,
                          style: TextStyle(
                            color: p.sub,
                            fontSize: 11,
                            height: 1.3,
                          ),
                        ),
                      ],
                      if (hasDoc && widget.doc.fileName.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Row(children: [
                          Icon(Icons.attach_file_rounded,
                              size: 10, color: p.muted),
                          const SizedBox(width: 3),
                          Expanded(
                            child: Text(
                              widget.doc.fileName,
                              style: TextStyle(
                                  color: p.muted,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w500),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ]),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 12),

                // Trailing badge
                if (_uploading)
                  SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                        strokeWidth: 2, color: color),
                  )
                else if (hasDoc && widget.canUpload)
                  // Landlord: tap to view, long-press to replace
                  Row(mainAxisSize: MainAxisSize.min, children: [
                    GestureDetector(
                      onTap: _open,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 9, vertical: 5),
                        decoration: BoxDecoration(
                          color: color.withValues(alpha: 0.10),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Row(mainAxisSize: MainAxisSize.min, children: [
                          Icon(Icons.open_in_new_rounded,
                              size: 11, color: color),
                          const SizedBox(width: 4),
                          Text('View',
                              style: TextStyle(
                                  color: color,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700)),
                        ]),
                      ),
                    ),
                    const SizedBox(width: 6),
                    GestureDetector(
                      onTap: _confirmReplace,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 9, vertical: 5),
                        decoration: BoxDecoration(
                          color: p.bg,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: p.border, width: 0.5),
                        ),
                        child: Icon(Icons.upload_rounded,
                            size: 13, color: p.muted),
                      ),
                    ),
                  ])
                else if (hasDoc)
                  // Tenant: view only
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.10),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      Icon(Icons.open_in_new_rounded,
                          size: 11, color: color),
                      const SizedBox(width: 4),
                      Text('View',
                          style: TextStyle(
                              color: color,
                              fontSize: 11,
                              fontWeight: FontWeight.w700)),
                    ]),
                  )
                else if (widget.canUpload)
                  // Landlord: upload prompt
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: const Color(0xFF3B82F6).withValues(alpha: 0.10),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                          color: const Color(0xFF3B82F6).withValues(alpha: 0.3),
                          width: 0.5),
                    ),
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      const Icon(Icons.upload_rounded,
                          size: 11, color: Color(0xFF3B82F6)),
                      const SizedBox(width: 4),
                      const Text('Upload',
                          style: TextStyle(
                              color: Color(0xFF3B82F6),
                              fontSize: 11,
                              fontWeight: FontWeight.w700)),
                    ]),
                  )
                else if (meta?.official != null)
                  // Abode provides this one — never "Pending".
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: const Color(0xFF3B82F6).withValues(alpha: 0.10),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                          color: const Color(0xFF3B82F6).withValues(alpha: 0.3),
                          width: 0.5),
                    ),
                    child: const Row(mainAxisSize: MainAxisSize.min, children: [
                      Icon(Icons.open_in_new_rounded,
                          size: 11, color: Color(0xFF3B82F6)),
                      SizedBox(width: 4),
                      Text('View guide',
                          style: TextStyle(
                              color: Color(0xFF3B82F6),
                              fontSize: 11,
                              fontWeight: FontWeight.w700)),
                    ]),
                  )
                else
                  // Tenant: not provided yet — tappable, explains itself.
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: p.bg,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: p.border, width: 0.5),
                    ),
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      Text(
                        'Not provided',
                        style: TextStyle(
                            color: p.muted,
                            fontSize: 11,
                            fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(width: 3),
                      Icon(Icons.chevron_right_rounded, size: 13, color: p.muted),
                    ]),
                  ),
              ],
            ),
          ),
          if (!widget.isLast)
            Divider(
              height: 1,
              indent: 72,
              endIndent: 0,
              color: p.border,
              thickness: 0.5,
            ),
        ],
      ),
    );
  }
}

// ─── Section header ───────────────────────────────────────────────────────────

class _SectionHeader extends StatelessWidget {
  final String title;
  const _SectionHeader({required this.title});

  @override
  Widget build(BuildContext context) {
    final p = AbodePalette.of(context);
    return Text(
      title.toUpperCase(),
      style: TextStyle(
        color: p.muted,
        fontSize: 10,
        fontWeight: FontWeight.w700,
        letterSpacing: 1.1,
      ),
    );
  }
}

// ─── List widget (used in landlord panel via ComplianceDocsPanel) ─────────────

class _DocList extends StatelessWidget {
  final List<ComplianceDoc> docs;
  final String tenancyId;
  final bool canUpload;
  final VoidCallback onRefresh;

  const _DocList({
    required this.docs,
    required this.tenancyId,
    required this.canUpload,
    required this.onRefresh,
  });

  @override
  Widget build(BuildContext context) {
    final sections = <String, List<String>>{};
    for (final type in kComplianceDocTypes) {
      final meta = _kDocMeta[type];
      if (meta == null) continue;
      sections.putIfAbsent(meta.section, () => []).add(type);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final entry in sections.entries) ...[
          _SectionHeader(title: entry.key),
          const SizedBox(height: 8),
          _DocSection(
            types: entry.value,
            docs: docs,
            tenancyId: tenancyId,
            canUpload: canUpload,
            onRefresh: onRefresh,
          ),
          const SizedBox(height: 16),
        ],
      ],
    );
  }
}
