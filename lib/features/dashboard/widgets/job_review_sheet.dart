import 'package:flow_app/core/widgets/adaptive_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../models/incident.dart';
import '../providers/contractor_providers.dart';
import 'rate_job_sheet.dart';
import 'package:flow_app/core/widgets/abode_toast.dart';

void showJobReviewSheet(BuildContext context, {required Incident incident}) {
  showAdaptiveSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _JobReviewSheet(incident: incident),
  );
}

class _JobReviewSheet extends ConsumerStatefulWidget {
  final Incident incident;
  const _JobReviewSheet({required this.incident});
  @override
  ConsumerState<_JobReviewSheet> createState() => _JobReviewSheetState();
}

class _JobReviewSheetState extends ConsumerState<_JobReviewSheet> {
  final _disputeCtrl = TextEditingController();
  bool _showDisputeForm = false;

  @override
  void dispose() {
    _disputeCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p         = AbodePalette.of(context);
    final reviewState = ref.watch(reviewJobReportProvider);
    final reports   = ref.watch(contractorJobReportsProvider(widget.incident.id));

    return SafeArea(
      top: false,
      child: Container(
        margin: const EdgeInsets.fromLTRB(8, 0, 8, 8),
        decoration: BoxDecoration(
          color: p.surface,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: p.border),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
          // Header
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 4),
            child: Row(children: [
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Review Work', style: TextStyle(
                  color: p.text, fontSize: 18, fontWeight: FontWeight.w700)),
                const SizedBox(height: 2),
                Text(widget.incident.title, style: TextStyle(
                  color: p.sub, fontSize: 13)),
              ])),
              if (widget.incident.contractorName != null)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: p.blue.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: p.blue.withValues(alpha: 0.2)),
                  ),
                  child: Text(widget.incident.contractorName!,
                    style: TextStyle(color: p.blue, fontSize: 12, fontWeight: FontWeight.w600)),
                ),
            ]),
          ),
          Divider(color: p.border, height: 24),

          // Body
          Flexible(
            child: reports.when(
              loading: () => const Padding(
                padding: EdgeInsets.all(48),
                child: Center(child: CircularProgressIndicator())),
              error: (e, _) => Padding(
                padding: const EdgeInsets.all(24),
                child: Center(child: Text('Failed to load report',
                  style: TextStyle(color: p.sub)))),
              data: (reportList) {
                if (reportList.isEmpty) {
                  return Padding(
                    padding: const EdgeInsets.all(48),
                    child: Center(child: Text('No report submitted yet.',
                      style: TextStyle(color: p.sub))));
                }
                final report = reportList.first;
                return ListView(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                  children: [

                    // ── Contractor notes ─────────────────────────────────────
                    _SectionLabel(p: p, label: 'Contractor notes'),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: p.card,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: p.border),
                      ),
                      child: Text(report.reportText,
                        style: TextStyle(color: p.text, fontSize: 14, height: 1.5)),
                    ),

                    const SizedBox(height: 20),

                    // ── Photos ───────────────────────────────────────────────
                    _SectionLabel(p: p, label: 'Work photos (${report.photoUrls.length})'),
                    const SizedBox(height: 10),
                    if (report.photoUrls.isEmpty)
                      Text('No photos attached.',
                        style: TextStyle(color: p.muted, fontSize: 13))
                    else
                      GridView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 3,
                          crossAxisSpacing: 6,
                          mainAxisSpacing: 6,
                        ),
                        itemCount: report.photoUrls.length,
                        itemBuilder: (ctx, i) {
                          final url = report.photoUrls[i];
                          return GestureDetector(
                            onTap: () => _showPhotoFullscreen(context, url, p),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: Image.network(
                                url,
                                fit: BoxFit.cover,
                                errorBuilder: (_, __, ___) => Container(
                                  color: p.card,
                                  child: Icon(Icons.broken_image_outlined,
                                    color: p.muted, size: 24)),
                              ),
                            ),
                          );
                        },
                      ),

                    const SizedBox(height: 20),

                    // ── Submitted info ───────────────────────────────────────
                    Row(children: [
                      Icon(Icons.schedule_outlined, size: 13, color: p.muted),
                      const SizedBox(width: 5),
                      Text(
                        'Submitted ${_formatDate(report.submittedAt)}',
                        style: TextStyle(color: p.muted, fontSize: 12),
                      ),
                    ]),

                    const SizedBox(height: 28),

                    // ── Dispute form ─────────────────────────────────────────
                    if (_showDisputeForm) ...[
                      _SectionLabel(p: p, label: 'Reason for dispute'),
                      const SizedBox(height: 8),
                      TextField(
                        controller: _disputeCtrl,
                        maxLines: 4,
                        autofocus: true,
                        style: TextStyle(color: p.text, fontSize: 14),
                        decoration: InputDecoration(
                          hintText: 'Describe what was unsatisfactory — be specific. The contractor will see this.',
                          hintStyle: TextStyle(color: p.muted, fontSize: 13),
                          filled: true,
                          fillColor: p.card,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide(color: p.border),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide(color: p.border),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide(color: p.red),
                          ),
                          contentPadding: const EdgeInsets.all(14),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () => setState(() => _showDisputeForm = false),
                            style: OutlinedButton.styleFrom(
                              side: BorderSide(color: p.border),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12)),
                              padding: const EdgeInsets.symmetric(vertical: 14),
                            ),
                            child: Text('Cancel',
                              style: TextStyle(color: p.sub, fontWeight: FontWeight.w600)),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: FilledButton(
                            onPressed: reviewState.isLoading ? null : () => _submitDispute(report.id),
                            style: FilledButton.styleFrom(
                              backgroundColor: p.red,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12)),
                              padding: const EdgeInsets.symmetric(vertical: 14),
                            ),
                            child: reviewState.isLoading
                                ? const SizedBox(
                                    width: 18, height: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2, color: Colors.white))
                                : const Text('Raise dispute',
                                    style: TextStyle(fontWeight: FontWeight.w700)),
                          ),
                        ),
                      ]),
                    ] else ...[
                      // ── Action buttons ───────────────────────────────────────
                      FilledButton.icon(
                        onPressed: reviewState.isLoading ? null : () => _approveWork(report.id),
                        icon: reviewState.isLoading
                            ? const SizedBox(
                                width: 16, height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2, color: Colors.white))
                            : const Icon(Icons.check_circle_outline_rounded, size: 18),
                        label: const Text('Approve work & release payment',
                          style: TextStyle(fontWeight: FontWeight.w700)),
                        style: FilledButton.styleFrom(
                          backgroundColor: p.green,
                          minimumSize: const Size(double.infinity, 52),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14)),
                        ),
                      ),
                      const SizedBox(height: 10),
                      OutlinedButton.icon(
                        onPressed: reviewState.isLoading
                            ? null
                            : () => setState(() => _showDisputeForm = true),
                        icon: Icon(Icons.gavel_outlined, size: 16, color: p.red),
                        label: Text('Raise a dispute',
                          style: TextStyle(
                            color: p.red, fontWeight: FontWeight.w600)),
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(double.infinity, 48),
                          side: BorderSide(color: p.red.withValues(alpha: 0.4)),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14)),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        "Approving releases the contractor's payment. Raising a dispute withholds payment until resolved.",
                        style: TextStyle(color: p.muted, fontSize: 11, height: 1.4),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ],
                );
              },
            ),
          ),
        ]),
      ),
    );
  }

  Future<void> _approveWork(String reportId) async {
    final notifier = ref.read(reviewJobReportProvider.notifier);
    await notifier.approve(widget.incident.id, reportId);
    if (!mounted) return;
    Navigator.of(context).pop();
    // Prompt landlord to rate the contractor
    if (widget.incident.contractorId != null &&
        widget.incident.contractorName != null) {
      await showRateJobSheet(
        context,
        incidentId:     widget.incident.id,
        contractorId:   widget.incident.contractorId!,
        contractorName: widget.incident.contractorName!,
      );
    }
  }

  Future<void> _submitDispute(String reportId) async {
    final reason = _disputeCtrl.text.trim();
    if (reason.isEmpty) {
      showAbodeToast(context, 'Please enter a reason for the dispute.');
      return;
    }
    final notifier = ref.read(reviewJobReportProvider.notifier);
    await notifier.dispute(widget.incident.id, reportId, reason);
    if (mounted) Navigator.of(context).pop();
  }

  void _showPhotoFullscreen(BuildContext context, String url, AbodePalette p) {
    showDialog(
      context: context,
      builder: (_) => GestureDetector(
        onTap: () => Navigator.of(context).pop(),
        child: Dialog.fullscreen(
          backgroundColor: Colors.black,
          child: Stack(children: [
            Center(child: InteractiveViewer(
              child: Image.network(url, fit: BoxFit.contain),
            )),
            Positioned(
              top: 48, right: 20,
              child: GestureDetector(
                onTap: () => Navigator.of(context).pop(),
                child: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.black54,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Icon(Icons.close, color: Colors.white, size: 20),
                ),
              ),
            ),
          ]),
        ),
      ),
    );
  }

  String _formatDate(DateTime dt) {
    final now = DateTime.now();
    final diff = now.difference(dt);
    if (diff.inDays == 0) return 'today';
    if (diff.inDays == 1) return 'yesterday';
    return '${diff.inDays}d ago';
  }
}

class _SectionLabel extends StatelessWidget {
  final AbodePalette p;
  final String label;
  const _SectionLabel({required this.p, required this.label});

  @override
  Widget build(BuildContext context) => Text(
    label.toUpperCase(),
    style: TextStyle(
      color: p.muted, fontSize: 10,
      fontWeight: FontWeight.w700, letterSpacing: 0.8),
  );
}
