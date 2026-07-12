import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/supabase/supabase_client.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/adaptive_sheet.dart';
import '../models/contractor_profile.dart';
import '../providers/dashboard_providers.dart';

class ContractorPendingReviewScreen extends ConsumerStatefulWidget {
  final UserProfile profile;
  final ContractorDetails cp;
  const ContractorPendingReviewScreen({
    super.key,
    required this.profile,
    required this.cp,
  });

  @override
  ConsumerState<ContractorPendingReviewScreen> createState() =>
      _ContractorPendingReviewScreenState();
}

class _ContractorPendingReviewScreenState
    extends ConsumerState<ContractorPendingReviewScreen> {
  bool _uploading = false;

  static const _docTypes = [
    ('public_liability', 'Public Liability Insurance', Icons.shield_outlined),
    ('gas_safe',         'Gas Safe Certificate',       Icons.local_fire_department_outlined),
    ('niceic',           'Electrical Competency Cert', Icons.bolt_outlined),
    ('other',            'Other document',             Icons.upload_file_outlined),
  ];

  Future<void> _addDocument() async {
    final p = AbodePalette.of(context);

    // Step 1: pick a doc type
    final picked = await showAdaptiveSheet<String>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (_) => _DocTypeSheet(p: p, docTypes: _docTypes),
    );
    if (picked == null || !mounted) return;

    // Step 2: pick a file (withData so bytes are available on web,
    // where file paths don't exist)
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf', 'jpg', 'jpeg', 'png'],
      withData: kIsWeb,
    );
    if (result == null || result.files.isEmpty || !mounted) return;
    final file = result.files.first;
    final bytes = file.bytes ??
        (file.path != null ? File(file.path!).readAsBytesSync() : null);
    if (bytes == null) return;

    setState(() => _uploading = true);
    try {
      final userId = Supabase.instance.client.auth.currentUser!.id;
      final ext = file.name.split('.').last;
      final storagePath =
          'contractor-docs/$userId/${picked}_${DateTime.now().millisecondsSinceEpoch}.$ext';

      await Supabase.instance.client.storage
          .from('contractor-docs')
          .uploadBinary(storagePath, bytes,
              fileOptions: const FileOptions(upsert: true));

      final url = Supabase.instance.client.storage
          .from('contractor-docs')
          .getPublicUrl(storagePath);

      await supabase.from('contractor_documents').insert({
        'contractor_id': userId,
        'doc_type': picked,
        'file_url': url,
        'file_name': file.name,
      });

      ref.invalidate(contractorDocumentsProvider);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Document uploaded'),
            behavior: SnackBarBehavior.floating,
            backgroundColor: p.green,
            duration: const Duration(seconds: 3),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Upload failed: $e'),
            behavior: SnackBarBehavior.floating,
            backgroundColor: p.red,
            duration: const Duration(seconds: 4),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p        = AbodePalette.of(context);
    final docsAsync = ref.watch(contractorDocumentsProvider);

    return Scaffold(
      backgroundColor: p.bg,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            const SizedBox(height: 32),

            // ── Icon ──────────────────────────────────────────────────────────
            Center(
              child: Container(
                width: 80, height: 80,
                decoration: BoxDecoration(
                  color: p.orange.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                  border: Border.all(color: p.orange.withValues(alpha: 0.3), width: 2),
                ),
                child: Icon(Icons.hourglass_top_rounded, color: p.orange, size: 36),
              ),
            ),
            const SizedBox(height: 20),

            // ── Heading ───────────────────────────────────────────────────────
            Text(
              'Application Under Review',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: p.text,
                fontSize: 24,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.5,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'We typically respond within 1–2 working days.',
              textAlign: TextAlign.center,
              style: TextStyle(color: p.sub, fontSize: 14, height: 1.5),
            ),
            const SizedBox(height: 32),

            // ── Submitted docs ────────────────────────────────────────────────
            docsAsync.when(
              loading: () => const SizedBox.shrink(),
              error: (error, stack) => const SizedBox.shrink(),
              data: (docs) {
                if (docs.isEmpty) return const SizedBox.shrink();
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Documents submitted',
                      style: TextStyle(
                        color: p.sub,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0.4,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      decoration: BoxDecoration(
                        color: p.card,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: p.border),
                      ),
                      child: Column(
                        children: docs.asMap().entries.map((entry) {
                          final i   = entry.key;
                          final doc = entry.value;
                          final isLast = i == docs.length - 1;
                          final isVerified = doc.status == 'approved';
                          return Column(children: [
                            Padding(
                              padding: const EdgeInsets.all(14),
                              child: Row(children: [
                                Container(
                                  width: 36, height: 36,
                                  decoration: BoxDecoration(
                                    color: (isVerified ? p.green : p.amber)
                                        .withValues(alpha: 0.12),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Icon(
                                    Icons.description_outlined,
                                    color: isVerified ? p.green : p.amber,
                                    size: 18,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        doc.docTypeLabel,
                                        style: TextStyle(
                                          color: p.text,
                                          fontSize: 13,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                      if (doc.certNumber?.isNotEmpty == true)
                                        Text(
                                          'Cert: ${doc.certNumber}',
                                          style: TextStyle(color: p.sub, fontSize: 11),
                                        ),
                                    ],
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 8, vertical: 3),
                                  decoration: BoxDecoration(
                                    color: (isVerified ? p.green : p.amber)
                                        .withValues(alpha: 0.12),
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: Text(
                                    isVerified ? 'Approved' : 'Pending',
                                    style: TextStyle(
                                      color: isVerified ? p.green : p.amber,
                                      fontSize: 10,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ]),
                            ),
                            if (!isLast) Divider(color: p.border, height: 1),
                          ]);
                        }).toList(),
                      ),
                    ),
                    const SizedBox(height: 24),
                  ],
                );
              },
            ),

            // ── What happens next ─────────────────────────────────────────────
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: p.card,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: p.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'What happens next',
                    style: TextStyle(
                      color: p.text,
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 12),
                  _Step(
                    number: '1',
                    title: 'Document review',
                    subtitle: 'Our team verifies your documents and certifications.',
                    p: p,
                  ),
                  _Step(
                    number: '2',
                    title: 'Approval decision',
                    subtitle: 'You\'ll receive a notification with the outcome.',
                    p: p,
                  ),
                  _Step(
                    number: '3',
                    title: 'Start earning',
                    subtitle: 'Once approved, you can view and quote on available jobs.',
                    p: p,
                    isLast: true,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // ── Add more documents ────────────────────────────────────────────
            FilledButton.icon(
              onPressed: _uploading ? null : _addDocument,
              icon: _uploading
                  ? const SizedBox(
                      width: 15, height: 15,
                      child: CircularProgressIndicator(
                        strokeWidth: 2, color: Colors.white))
                  : const Icon(Icons.upload_file_outlined, size: 16),
              label: Text(_uploading ? 'Uploading…' : 'Add more documents'),
              style: FilledButton.styleFrom(
                backgroundColor: p.orange,
                minimumSize: const Size(double.infinity, 48),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
              ),
            ),
            const SizedBox(height: 10),

            // ── Contact support ───────────────────────────────────────────────
            OutlinedButton.icon(
              onPressed: () async {
                final uri = Uri.parse(
                  'mailto:hello@useabode.co.uk?subject=Application%20Query');
                if (await canLaunchUrl(uri)) launchUrl(uri);
              },
              icon: Icon(Icons.mail_outline_rounded, size: 16, color: p.sub),
              label: Text('Contact support', style: TextStyle(color: p.sub)),
              style: OutlinedButton.styleFrom(
                side: BorderSide(color: p.border),
                minimumSize: const Size(double.infinity, 44),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
              ),
            ),
            const SizedBox(height: 32),

            // ── Sign out ──────────────────────────────────────────────────────
            OutlinedButton.icon(
              onPressed: () async => supabase.auth.signOut(),
              icon: Icon(Icons.logout_outlined, size: 16, color: p.muted),
              label: Text('Sign out', style: TextStyle(color: p.muted)),
              style: OutlinedButton.styleFrom(
                side: BorderSide(color: p.muted.withValues(alpha: 0.4)),
                minimumSize: const Size(double.infinity, 44),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
              ),
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }
}

// ─── Doc type picker sheet ────────────────────────────────────────────────────

class _DocTypeSheet extends StatelessWidget {
  final AbodePalette p;
  final List<(String, String, IconData)> docTypes;
  const _DocTypeSheet({required this.p, required this.docTypes});

  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(
      color: p.surface,
      borderRadius: const BorderRadius.vertical(top: Radius.circular(20))),
    padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Center(
          child: Container(
            width: 36, height: 4,
            margin: const EdgeInsets.only(bottom: 18),
            decoration: BoxDecoration(
              color: p.border, borderRadius: BorderRadius.circular(2)))),
        Text('What type of document?',
          style: TextStyle(
            color: p.text, fontSize: 16,
            fontWeight: FontWeight.w800)),
        const SizedBox(height: 4),
        Text('Select the type that best matches your document.',
          style: TextStyle(color: p.sub, fontSize: 13)),
        const SizedBox(height: 16),
        ...docTypes.map((entry) {
          final (key, label, icon) = entry;
          return Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Material(
              color: p.card,
              borderRadius: BorderRadius.circular(12),
              child: InkWell(
                onTap: () => Navigator.of(context).pop(key),
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16, vertical: 14),
                  decoration: BoxDecoration(
                    border: Border.all(color: p.border),
                    borderRadius: BorderRadius.circular(12)),
                  child: Row(children: [
                    Icon(icon, size: 18, color: p.orange),
                    const SizedBox(width: 12),
                    Text(label,
                      style: TextStyle(
                        color: p.text, fontSize: 14,
                        fontWeight: FontWeight.w600)),
                    const Spacer(),
                    Icon(Icons.arrow_forward_ios_rounded,
                      size: 13, color: p.muted),
                  ]),
                ),
              ),
            ),
          );
        }),
      ],
    ),
  );
}

// ─── Steps ───────────────────────────────────────────────────────────────────

class _Step extends StatelessWidget {
  final String number;
  final String title;
  final String subtitle;
  final AbodePalette p;
  final bool isLast;
  const _Step({
    required this.number,
    required this.title,
    required this.subtitle,
    required this.p,
    this.isLast = false,
  });

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(bottom: isLast ? 0 : 12),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 24, height: 24,
          decoration: BoxDecoration(
            color: p.orange.withValues(alpha: 0.15),
            shape: BoxShape.circle,
          ),
          child: Center(
            child: Text(number,
              style: TextStyle(
                color: p.orange,
                fontSize: 11,
                fontWeight: FontWeight.w800)),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title,
                style: TextStyle(
                  color: p.text,
                  fontSize: 13,
                  fontWeight: FontWeight.w600)),
              const SizedBox(height: 2),
              Text(subtitle,
                style: TextStyle(color: p.sub, fontSize: 12, height: 1.4)),
            ],
          ),
        ),
      ],
    ),
  );
}
