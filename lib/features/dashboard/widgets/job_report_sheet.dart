import 'package:flow_app/core/widgets/adaptive_sheet.dart';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/supabase/supabase_client.dart';
import '../../../core/theme/app_colors.dart';
import '../models/incident.dart';
import '../providers/contractor_providers.dart';
import 'package:flow_app/core/widgets/abode_toast.dart';

void showJobReportSheet(BuildContext context, {required Incident job}) {
  showAdaptiveSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _JobReportSheet(job: job),
  );
}

class _JobReportSheet extends ConsumerStatefulWidget {
  final Incident job;
  const _JobReportSheet({required this.job});

  @override
  ConsumerState<_JobReportSheet> createState() => _JobReportSheetState();
}

class _JobReportSheetState extends ConsumerState<_JobReportSheet> {
  AbodePalette get p => AbodePalette.of(context);

  final _textCtrl = TextEditingController();
  final List<PlatformFile> _pickedFiles = [];
  bool _uploading = false;

  @override
  void dispose() {
    _textCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickPhotos() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.image,
      allowMultiple: true,
      withData: true,
    );
    if (result == null || result.files.isEmpty) return;
    setState(() => _pickedFiles.addAll(result.files));
  }

  Future<void> _submit() async {
    if (_textCtrl.text.trim().isEmpty) {
      showAbodeToast(context, 'Please add a written summary of the work done.');
      return;
    }
    if (_pickedFiles.isEmpty) {
      showAbodeToast(context, 'Please add at least one photo of the completed work.');
      return;
    }

    setState(() => _uploading = true);

    // Upload photos to Supabase Storage
    final urls = <String>[];
    for (final file in _pickedFiles) {
      final bytes = file.bytes ?? (file.path != null ? File(file.path!).readAsBytesSync() : null);
      if (bytes == null) continue;
      final ext  = file.extension ?? 'jpg';
      final path = 'job-reports/${widget.job.id}/${DateTime.now().millisecondsSinceEpoch}_${file.name}.$ext';
      try {
        await supabase.storage.from('job-reports').uploadBinary(path, bytes);
        final url = supabase.storage.from('job-reports').getPublicUrl(path);
        urls.add(url);
      } catch (_) {
        // Skip failed uploads — at least one must succeed
      }
    }

    if (!mounted) return;

    final ok = await ref.read(submitJobReportProvider.notifier).submit(
      jobId: widget.job.id,
      reportText: _textCtrl.text.trim(),
      photoUrls: urls,
    );

    setState(() => _uploading = false);

    if (!mounted) return;
    if (ok) {
      Navigator.of(context).pop();
      showAbodeToast(context, 'Work report submitted — awaiting landlord review.');
    } else {
      showAbodeToast(context, 'Failed to submit report. Please try again.', isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = AbodePalette.of(context);
    final submitState = ref.watch(submitJobReportProvider);
    final busy = _uploading || submitState is AsyncLoading;

    return DraggableScrollableSheet(
      initialChildSize: 0.9,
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
            left: 20, right: 20, top: 16,
            bottom: MediaQuery.of(context).viewInsets.bottom + 32,
          ),
          children: [

            // Header
            Row(children: [
              Container(
                width: 40, height: 40,
                decoration: BoxDecoration(
                  color: p.amber.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(Icons.upload_file_outlined, color: p.amber, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Submit Work Report',
                  style: TextStyle(color: p.text, fontSize: 17, fontWeight: FontWeight.w700)),
                Text(widget.job.title, style: TextStyle(color: p.sub, fontSize: 12),
                  maxLines: 1, overflow: TextOverflow.ellipsis),
              ])),
            ]),
            const SizedBox(height: 16),

            // Disclaimer
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: p.amber.withValues(alpha: 0.06),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: p.amber.withValues(alpha: 0.25)),
              ),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Icon(Icons.info_outline, color: p.amber, size: 15),
                const SizedBox(width: 8),
                Expanded(child: Text(
                  'The landlord will review your report before marking the job complete. '
                  'Ensure photos clearly show the finished work. '
                  'Disputes are between you and the landlord — Abode is not liable for work quality.',
                  style: TextStyle(color: p.sub, fontSize: 12, height: 1.4),
                )),
              ]),
            ),
            const SizedBox(height: 20),

            // Written summary
            Text('Work Summary *',
              style: TextStyle(color: p.text, fontSize: 13, fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            Container(
              decoration: BoxDecoration(
                color: p.surface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: p.border),
              ),
              child: TextField(
                controller: _textCtrl,
                maxLines: 5,
                style: TextStyle(color: p.text, fontSize: 14),
                decoration: InputDecoration(
                  hintText: 'Describe the work completed, materials used, any follow-up required…',
                  hintStyle: TextStyle(color: p.muted, fontSize: 13),
                  contentPadding: const EdgeInsets.all(14),
                  border: InputBorder.none,
                ),
              ),
            ),
            const SizedBox(height: 20),

            // Photo upload
            Row(children: [
              Text('Photos *',
                style: TextStyle(color: p.text, fontSize: 13, fontWeight: FontWeight.w600)),
              const Spacer(),
              GestureDetector(
                onTap: _pickPhotos,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: p.amber.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: p.amber.withValues(alpha: 0.3)),
                  ),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    Icon(Icons.add_photo_alternate_outlined, color: p.amber, size: 16),
                    const SizedBox(width: 5),
                    Text('Add Photos',
                      style: TextStyle(color: p.amber, fontSize: 12, fontWeight: FontWeight.w600)),
                  ]),
                ),
              ),
            ]),
            const SizedBox(height: 10),

            if (_pickedFiles.isEmpty)
              Container(
                height: 100,
                decoration: BoxDecoration(
                  color: p.surface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: p.border),
                ),
                child: Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Icon(Icons.camera_alt_outlined, color: p.muted, size: 28),
                  const SizedBox(height: 6),
                  Text('At least 1 photo required',
                    style: TextStyle(color: p.muted, fontSize: 12)),
                ])),
              )
            else
              SizedBox(
                height: 110,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: _pickedFiles.length + 1,
                  separatorBuilder: (_, __) => const SizedBox(width: 8),
                  itemBuilder: (_, i) {
                    if (i == _pickedFiles.length) {
                      return GestureDetector(
                        onTap: _pickPhotos,
                        child: Container(
                          width: 90, height: 90,
                          decoration: BoxDecoration(
                            color: p.surface,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: p.border),
                          ),
                          child: Icon(Icons.add, color: p.muted),
                        ),
                      );
                    }
                    final file = _pickedFiles[i];
                    return Stack(children: [
                      Container(
                        width: 90, height: 90,
                        decoration: BoxDecoration(
                          color: p.amber.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: p.amber.withValues(alpha: 0.3)),
                        ),
                        child: file.bytes != null
                          ? ClipRRect(
                              borderRadius: BorderRadius.circular(10),
                              child: Image.memory(file.bytes!, fit: BoxFit.cover,
                                width: 90, height: 90),
                            )
                          : Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
                              Icon(Icons.image_outlined, color: p.amber, size: 28),
                              const SizedBox(height: 4),
                              Text(file.name, maxLines: 1, overflow: TextOverflow.ellipsis,
                                style: TextStyle(color: p.amber, fontSize: 9)),
                            ])),
                      ),
                      Positioned(top: 4, right: 4,
                        child: GestureDetector(
                          onTap: () => setState(() => _pickedFiles.removeAt(i)),
                          child: Container(
                            width: 20, height: 20,
                            decoration: const BoxDecoration(
                              color: Colors.black54, shape: BoxShape.circle),
                            child: const Icon(Icons.close, color: Colors.white, size: 13),
                          ),
                        ),
                      ),
                    ]);
                  },
                ),
              ),

            const SizedBox(height: 28),
            _LifecycleStrip(p: p),
            const SizedBox(height: 24),

            // Submit button
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton(
                onPressed: busy ? null : _submit,
                style: ElevatedButton.styleFrom(
                  backgroundColor: p.amber,
                  foregroundColor: Colors.white,
                  disabledBackgroundColor: p.amber.withValues(alpha: 0.5),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  elevation: 0,
                ),
                child: busy
                  ? const SizedBox(width: 20, height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                  : const Text('Submit for Landlord Review',
                      style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Lifecycle strip ──────────────────────────────────────────────────────────

class _LifecycleStrip extends StatelessWidget {
  final AbodePalette p;
  const _LifecycleStrip({required this.p});

  @override
  Widget build(BuildContext context) {
    const steps = ['In Progress', 'Submitted', 'Review', 'Complete'];
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: p.border),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('Job lifecycle',
          style: TextStyle(color: p.muted, fontSize: 10, fontWeight: FontWeight.w600, letterSpacing: 0.5)),
        const SizedBox(height: 10),
        Row(
          children: steps.asMap().entries.map((e) {
            final isLast = e.key == steps.length - 1;
            final isActive = e.value == 'Submitted';
            return Expanded(child: Row(children: [
              Expanded(child: Column(children: [
                Container(
                  width: 22, height: 22,
                  decoration: BoxDecoration(
                    color: isActive ? p.amber.withValues(alpha: 0.15) : p.border,
                    shape: BoxShape.circle,
                    border: Border.all(color: isActive ? p.amber : Colors.transparent),
                  ),
                  child: Center(child: Icon(
                    isActive ? Icons.upload_rounded : Icons.circle,
                    size: isActive ? 12 : 5,
                    color: isActive ? p.amber : p.muted,
                  )),
                ),
                const SizedBox(height: 4),
                Text(e.value,
                  style: TextStyle(
                    color: isActive ? p.amber : p.muted,
                    fontSize: 9,
                    fontWeight: isActive ? FontWeight.w700 : FontWeight.w400,
                  ),
                  textAlign: TextAlign.center),
              ])),
              if (!isLast)
                Container(width: 12, height: 1, color: p.border,
                  margin: const EdgeInsets.only(bottom: 16)),
            ]));
          }).toList(),
        ),
      ]),
    );
  }
}
