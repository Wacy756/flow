import 'package:flow_app/core/widgets/abode_date_picker.dart';
import 'package:flow_app/core/widgets/adaptive_sheet.dart';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/cert_requirements.dart';
import '../../../core/supabase/supabase_client.dart';
import '../../../core/theme/app_colors.dart';
import '../providers/contractor_providers.dart';
import 'package:flow_app/core/widgets/abode_toast.dart';

void showCertUploadSheet(
  BuildContext context, {
  required String certType,
  String? currentCertNumber,
  String? rejectionReason,
}) {
  showAdaptiveSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _CertUploadSheet(
      certType: certType,
      currentCertNumber: currentCertNumber,
      rejectionReason: rejectionReason,
    ),
  );
}

class _CertUploadSheet extends ConsumerStatefulWidget {
  final String certType;
  final String? currentCertNumber;
  final String? rejectionReason;

  const _CertUploadSheet({
    required this.certType,
    this.currentCertNumber,
    this.rejectionReason,
  });

  @override
  ConsumerState<_CertUploadSheet> createState() => _CertUploadSheetState();
}

class _CertUploadSheetState extends ConsumerState<_CertUploadSheet> {
  AbodePalette get p => AbodePalette.of(context);

  late final TextEditingController _numberCtrl;
  DateTime? _expiryDate;
  PlatformFile? _pickedFile;
  bool _uploading = false;

  @override
  void initState() {
    super.initState();
    _numberCtrl = TextEditingController(text: widget.currentCertNumber ?? '');
  }

  @override
  void dispose() {
    _numberCtrl.dispose();
    super.dispose();
  }

  CertMeta get meta => kCertMeta[widget.certType]!;

  Future<void> _pickDocument() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf', 'jpg', 'jpeg', 'png', 'heic'],
      withData: true,
    );
    if (result == null || result.files.isEmpty) return;
    setState(() => _pickedFile = result.files.first);
  }

  Future<void> _submit() async {
    final certNumber = _numberCtrl.text.trim();
    if (certNumber.isEmpty) {
      showAbodeToast(context, 'Please enter your registration or certificate number.');
      return;
    }

    if (widget.certType == 'gas_safe' &&
        !RegExp(r'^\d{6}$').hasMatch(certNumber)) {
      showAbodeToast(context, 'Gas Safe numbers are exactly 6 digits (e.g. 123456)', isError: true);
      return;
    }

    if (_pickedFile == null) {
      showAbodeToast(context, 'Please attach a copy of your certificate or registration document.');
      return;
    }

    setState(() => _uploading = true);

    String? documentUrl;
    try {
      final user = supabase.auth.currentUser;
      final bytes = _pickedFile!.bytes ??
          (_pickedFile!.path != null
              ? File(_pickedFile!.path!).readAsBytesSync()
              : null);
      if (bytes != null && user != null) {
        final ext = _pickedFile!.extension ?? 'pdf';
        final path =
            '${user.id}/${widget.certType}_${DateTime.now().millisecondsSinceEpoch}.$ext';
        await supabase.storage
            .from('contractor-certs')
            .uploadBinary(path, bytes);
        documentUrl =
            supabase.storage.from('contractor-certs').getPublicUrl(path);
      }
    } catch (_) {
      // Document upload failed — submit the number alone so admin can still review
    }

    if (!mounted) return;

    final ok = await ref.read(submitCertificationProvider.notifier).submit(
          certType: widget.certType,
          certNumber: certNumber,
          expiryDate: _expiryDate,
          documentUrl: documentUrl,
        );

    setState(() => _uploading = false);
    if (!mounted) return;

    if (ok) {
      Navigator.of(context).pop();
      showAbodeToast(context, '${meta.shortLabel} submitted — Abode will verify within 1–2 business days.');
    } else {
      showAbodeToast(context, 'Submission failed. Please try again.', isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = AbodePalette.of(context);
    final submitState = ref.watch(submitCertificationProvider);
    final busy = _uploading || submitState is AsyncLoading;

    return DraggableScrollableSheet(
      initialChildSize: 0.88,
      maxChildSize: 0.95,
      minChildSize: 0.5,
      builder: (_, sc) => Container(
        decoration: BoxDecoration(
          color: p.card,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: ListView(
          controller: sc,
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 16,
            bottom: MediaQuery.of(context).viewInsets.bottom + 32,
          ),
          children: [
            // Drag handle
            Center(
              child: Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                    color: p.border,
                    borderRadius: BorderRadius.circular(2)),
              ),
            ),
            const SizedBox(height: 16),

            // Header
            Row(children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: meta.color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(meta.icon, color: meta.color, size: 21),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Upload ${meta.shortLabel}',
                          style: TextStyle(
                              color: p.text,
                              fontSize: 17,
                              fontWeight: FontWeight.w700)),
                      Text(meta.label,
                          style: TextStyle(color: p.sub, fontSize: 12)),
                    ]),
              ),
              GestureDetector(
                onTap: () => Navigator.of(context).pop(),
                child: Icon(Icons.close, color: p.muted, size: 20),
              ),
            ]),
            const SizedBox(height: 14),

            // Rejection reason (if resubmitting)
            if (widget.rejectionReason?.isNotEmpty == true) ...[
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: p.red.withValues(alpha: 0.07),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: p.red.withValues(alpha: 0.3)),
                ),
                child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(Icons.cancel_outlined, color: p.red, size: 14),
                      const SizedBox(width: 8),
                      Expanded(
                          child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                            Text('Previously rejected',
                                style: TextStyle(
                                    color: p.red,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700)),
                            const SizedBox(height: 2),
                            Text(widget.rejectionReason!,
                                style:
                                    TextStyle(color: p.sub, fontSize: 12)),
                          ])),
                    ]),
              ),
              const SizedBox(height: 12),
            ],

            // Legal note
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: meta.color.withValues(alpha: 0.06),
                borderRadius: BorderRadius.circular(10),
                border:
                    Border.all(color: meta.color.withValues(alpha: 0.25)),
              ),
              child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.info_outline, color: meta.color, size: 14),
                    const SizedBox(width: 8),
                    Expanded(
                        child: Text(meta.legalNote,
                            style: TextStyle(
                                color: p.sub,
                                fontSize: 12,
                                height: 1.45))),
                  ]),
            ),
            const SizedBox(height: 20),

            // Registration number
            Text('${meta.shortLabel} Number *',
                style: TextStyle(
                    color: p.text,
                    fontSize: 13,
                    fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            Container(
              decoration: BoxDecoration(
                color: p.surface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: p.border),
              ),
              child: TextField(
                controller: _numberCtrl,
                style: TextStyle(color: p.text, fontSize: 14),
                textCapitalization: TextCapitalization.characters,
                decoration: InputDecoration(
                  hintText: meta.numberHint,
                  hintStyle: TextStyle(color: p.muted, fontSize: 13),
                  contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14, vertical: 13),
                  border: InputBorder.none,
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Expiry date
            Text('Expiry Date (optional)',
                style: TextStyle(
                    color: p.text,
                    fontSize: 13,
                    fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            GestureDetector(
              onTap: () async {
                final picked = await showAbodeDatePicker(
                  context,
                  initialDate: DateTime.now().add(const Duration(days: 365)),
                  firstDate: DateTime.now(),
                  lastDate: DateTime.now().add(const Duration(days: 365 * 10)),
                );
                if (picked != null) setState(() => _expiryDate = picked);
              },
              child: Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 14, vertical: 13),
                decoration: BoxDecoration(
                  color: p.surface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: p.border),
                ),
                child: Row(children: [
                  Icon(Icons.calendar_today_outlined,
                      size: 16,
                      color: _expiryDate != null ? p.amber : p.muted),
                  const SizedBox(width: 10),
                  Text(
                    _expiryDate != null
                        ? '${_expiryDate!.day.toString().padLeft(2, '0')}/'
                            '${_expiryDate!.month.toString().padLeft(2, '0')}/'
                            '${_expiryDate!.year}'
                        : 'Select expiry date',
                    style: TextStyle(
                        color:
                            _expiryDate != null ? p.text : p.muted,
                        fontSize: 14),
                  ),
                ]),
              ),
            ),
            const SizedBox(height: 16),

            // Document upload
            Row(children: [
              Text('Certificate Document *',
                  style: TextStyle(
                      color: p.text,
                      fontSize: 13,
                      fontWeight: FontWeight.w600)),
              const Spacer(),
              GestureDetector(
                onTap: _pickDocument,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: p.amber.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                    border:
                        Border.all(color: p.amber.withValues(alpha: 0.3)),
                  ),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    Icon(Icons.upload_file_outlined,
                        color: p.amber, size: 16),
                    const SizedBox(width: 5),
                    Text('Choose File',
                        style: TextStyle(
                            color: p.amber,
                            fontSize: 12,
                            fontWeight: FontWeight.w600)),
                  ]),
                ),
              ),
            ]),
            const SizedBox(height: 8),
            if (_pickedFile == null)
              GestureDetector(
                onTap: _pickDocument,
                child: Container(
                  height: 80,
                  decoration: BoxDecoration(
                    color: p.surface,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: p.border),
                  ),
                  child: Center(
                      child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                        Icon(Icons.upload_file_outlined,
                            color: p.muted, size: 28),
                        const SizedBox(height: 6),
                        Text('PDF, JPG, or PNG',
                            style:
                                TextStyle(color: p.muted, fontSize: 12)),
                      ])),
                ),
              )
            else
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: p.amber.withValues(alpha: 0.07),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                      color: p.amber.withValues(alpha: 0.25)),
                ),
                child: Row(children: [
                  Icon(Icons.description_outlined,
                      color: p.amber, size: 22),
                  const SizedBox(width: 10),
                  Expanded(
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                        Text(_pickedFile!.name,
                            style: TextStyle(
                                color: p.text,
                                fontSize: 13,
                                fontWeight: FontWeight.w500),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis),
                        Text(
                            '${(_pickedFile!.size / 1024).toStringAsFixed(0)} KB',
                            style:
                                TextStyle(color: p.sub, fontSize: 11)),
                      ])),
                  GestureDetector(
                    onTap: () => setState(() => _pickedFile = null),
                    child:
                        Icon(Icons.close, color: p.muted, size: 18),
                  ),
                ]),
              ),
            const SizedBox(height: 20),

            // Verification process explainer
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: p.surface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: p.border),
              ),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                Text('How verification works',
                    style: TextStyle(
                        color: p.text,
                        fontSize: 12,
                        fontWeight: FontWeight.w700)),
                const SizedBox(height: 10),
                ...[
                  ('1. Submit',
                      'Your number & document go to the Abode team'),
                  ('2. Review',
                      'We cross-reference against the trade body register'),
                  ('3. Verified',
                      'Approval confirmed within 1–2 business days'),
                ].map((step) => Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child:
                          Row(crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color:
                                p.amber.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(step.$1,
                              style: TextStyle(
                                  color: p.amber,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700)),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                            child: Text(step.$2,
                                style: TextStyle(
                                    color: p.sub, fontSize: 12))),
                      ]),
                    )),
                if (meta.verifyUrl.isNotEmpty) ...[
                  Container(
                      height: 1,
                      color: p.border,
                      margin:
                          const EdgeInsets.symmetric(vertical: 8)),
                  Text('Public lookup: ${meta.verifyUrl}',
                      style: TextStyle(
                          color: p.muted, fontSize: 11),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis),
                ],
              ]),
            ),

            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton(
                onPressed: busy ? null : _submit,
                style: ElevatedButton.styleFrom(
                  backgroundColor: p.amber,
                  foregroundColor: Colors.white,
                  disabledBackgroundColor:
                      p.amber.withValues(alpha: 0.5),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14)),
                  elevation: 0,
                ),
                child: busy
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                            strokeWidth: 2, color: Colors.white))
                    : Text('Submit ${meta.shortLabel} for Verification',
                        style: const TextStyle(
                            fontWeight: FontWeight.w700, fontSize: 15)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
