import 'package:flow_app/core/widgets/abode_toast.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../models/incident.dart';
import '../models/payment_state.dart';
import '../providers/dashboard_providers.dart';
import 'contractor_job_detail_sheet.dart';
import 'contractor_visit_request_sheet.dart';
import 'dispute_detail_sheet.dart';

// ─── Public entry ─────────────────────────────────────────────────────────────

class ContractorJobCard extends ConsumerWidget {
  final Incident job;
  final bool isAvailable;
  final VoidCallback? onTap;
  final bool isSelected;

  const ContractorJobCard({
    super.key,
    required this.job,
    this.isAvailable = false,
    this.onTap,
    this.isSelected = false,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p   = AbodePalette.of(context);
    final age = DateTime.now().difference(job.createdAt).inDays;

    final statusColor = _statusColor(p);
    final ageColor = age >= 14 ? p.red : age >= 7 ? p.amber : p.muted;

    return GestureDetector(
      onTap: onTap ?? () => showContractorJobDetailSheet(context, job: job, isAvailable: isAvailable),
      child: Container(
        clipBehavior: Clip.hardEdge,
        decoration: BoxDecoration(
          color: p.card,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: isSelected ? p.orange : p.border, width: isSelected ? 1.5 : 1),
          boxShadow: p.cardShadow,
        ),
        child: IntrinsicHeight(
          child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Container(width: 4, color: statusColor),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14, 13, 14, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // ── Title + status pill ───────────────────────────────────
                    Row(children: [
                      Expanded(
                        child: Text(
                          job.title,
                          style: TextStyle(
                            color: p.text,
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            letterSpacing: -0.2,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      _StatusPill(status: job.status, color: statusColor),
                    ]),

                    // ── Category chip ─────────────────────────────────────────
                    if (job.category != null) ...[
                      const SizedBox(height: 6),
                      _CategoryChip(category: job.category!, p: p),
                    ],

                    // ── Description snippet ───────────────────────────────────
                    if (job.description.isNotEmpty) ...[
                      const SizedBox(height: 5),
                      Text(
                        job.description,
                        style: TextStyle(color: p.sub, fontSize: 12, height: 1.4),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],

                    // ── Payout row (for assigned jobs) ────────────────────────
                    if (!isAvailable && job.quoteAmount != null) ...[
                      const SizedBox(height: 8),
                      _PayoutRow(job: job, p: p),
                    ],

                    // ── Meta row ──────────────────────────────────────────────
                    const SizedBox(height: 8),
                    Row(children: [
                      if (job.propertyAddress != null) ...[
                        Icon(Icons.location_on_outlined, size: 11, color: p.muted),
                        const SizedBox(width: 3),
                        Flexible(
                          child: Text(
                            job.propertyAddress!,
                            style: TextStyle(color: p.muted, fontSize: 11),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ] else
                        const Spacer(),
                      if (job.mediaUrls.isNotEmpty) ...[
                        const SizedBox(width: 8),
                        Icon(Icons.photo_outlined, size: 11, color: p.muted),
                        const SizedBox(width: 2),
                        Text('${job.mediaUrls.length}',
                            style: TextStyle(color: p.muted, fontSize: 11)),
                      ],
                      if (job.isAwaabsLaw) ...[
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                          decoration: BoxDecoration(
                            color: p.red.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(4),
                            border: Border.all(color: p.red.withValues(alpha: 0.25)),
                          ),
                          child: Text("Awaab's",
                              style: TextStyle(
                                  color: p.red, fontSize: 10, fontWeight: FontWeight.w700)),
                        ),
                      ],
                      const Spacer(),
                      Text(
                        age == 0 ? 'Today' : age == 1 ? '1d ago' : '${age}d ago',
                        style: TextStyle(
                          color: ageColor,
                          fontSize: 11,
                          fontWeight: age >= 7 ? FontWeight.w600 : FontWeight.w400,
                        ),
                      ),
                    ]),

                    // ── Action buttons ────────────────────────────────────────
                    const SizedBox(height: 10),
                    _ActionRow(job: job, isAvailable: isAvailable, p: p),
                  ],
                ),
              ),
            ),
          ]),
        ),
      ),
    );
  }

  Color _statusColor(AbodePalette p) => switch (job.status) {
    'reported'        => p.amber,
    'approved'        => p.blue,
    'visit_requested' => p.amber,
    'visit_confirmed' => p.green,
    'quoted'          => p.purple,
    'in_progress'     => p.orange,
    'work_submitted'  => p.blue,
    'completed'       => p.green,
    'disputed'        => p.red,
    _                 => p.sub,
  };
}

// ─── Payout row ───────────────────────────────────────────────────────────────
class _PayoutRow extends StatelessWidget {
  final Incident job;
  final AbodePalette p;
  const _PayoutRow({required this.job, required this.p});

  @override
  Widget build(BuildContext context) {
    final gross = job.quoteAmount ?? 0;
    final net   = job.contractorPayout ?? gross;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: p.green.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: p.green.withValues(alpha: 0.15)),
      ),
      child: Row(children: [
        Icon(Icons.payments_outlined, size: 13, color: p.green),
        const SizedBox(width: 6),
        Text(
          '£${net.toStringAsFixed(0)} net',
          style: TextStyle(color: p.green, fontSize: 12, fontWeight: FontWeight.w700),
        ),
        const SizedBox(width: 6),
        Text(
          '(£${gross.toStringAsFixed(0)} quote)',
          style: TextStyle(color: p.sub, fontSize: 11),
        ),
        const Spacer(),
        // Only two states earn a badge here: money actually received, and
        // money the landlord has approved but not yet sent. Never conflate them.
        if (PaymentState.of(job).isPaid)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(
              color: p.green.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(4),
            ),
            child: Text('PAID',
                style: TextStyle(
                    color: p.green, fontSize: 10, fontWeight: FontWeight.w700)),
          )
        else if (PaymentState.of(job).isApproved)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(
              color: p.amber.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(4),
            ),
            child: Text('APPROVED',
                style: TextStyle(
                    color: p.amber, fontSize: 10, fontWeight: FontWeight.w700)),
          ),
      ]),
    );
  }
}

// ─── Action row ───────────────────────────────────────────────────────────────
class _ActionRow extends ConsumerWidget {
  final Incident job;
  final bool isAvailable;
  final AbodePalette p;

  const _ActionRow({required this.job, required this.isAvailable, required this.p});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (isAvailable && job.status == 'approved') {
      return Row(children: [
        _Btn(
          label: 'Pass',
          icon: Icons.close_rounded,
          color: p.muted,
          onTap: () => _decline(context, ref),
        ),
        const Spacer(),
        _Btn(
          label: 'Request Visit',
          icon: Icons.calendar_today_outlined,
          color: p.orange,
          filled: true,
          onTap: () =>
              showContractorVisitRequestSheet(context, job: job),
        ),
      ]);
    }

    if (job.status == 'visit_requested') {
      return Row(children: [
        Icon(Icons.hourglass_top_rounded, size: 12, color: p.amber),
        const SizedBox(width: 5),
        Text('Awaiting tenant confirmation',
            style: TextStyle(
                color: p.amber, fontSize: 12, fontWeight: FontWeight.w500)),
      ]);
    }

    if (job.status == 'visit_confirmed') {
      final slot = job.confirmedVisitSlot;
      final slotLabel = slot?['label'] as String?;
      return Row(children: [
        Icon(Icons.event_available_outlined, size: 12, color: p.green),
        const SizedBox(width: 5),
        Expanded(
          child: Text(
            slotLabel != null ? 'Visit: $slotLabel' : 'Visit confirmed',
            style: TextStyle(
                color: p.green, fontSize: 12, fontWeight: FontWeight.w500),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        const SizedBox(width: 8),
        _Btn(
          label: 'Quote',
          icon: Icons.receipt_long_outlined,
          color: p.orange,
          filled: true,
          onTap: () => showContractorJobDetailSheet(
              context, job: job, isAvailable: false, openQuote: true),
        ),
      ]);
    }

    if (job.status == 'in_progress') {
      // Already marked done — waiting for tenant sign-off
      if (job.isContractorCompleted) {
        return Row(children: [
          Icon(Icons.hourglass_top_rounded, size: 12, color: p.amber),
          const SizedBox(width: 5),
          Expanded(child: Text(
            'Awaiting tenant sign-off',
            style: TextStyle(color: p.amber, fontSize: 12,
                fontWeight: FontWeight.w600),
          )),
          _Btn(
            label: 'Message',
            icon: Icons.chat_bubble_outline_rounded,
            color: p.sub,
            filled: false,
            onTap: () => showContractorJobDetailSheet(context, job: job,
                isAvailable: false),
          ),
        ]);
      }
      // Normal in-progress
      return Row(children: [
        Icon(Icons.timer_outlined, size: 12, color: p.sub),
        const SizedBox(width: 5),
        Text('Work in progress',
            style: TextStyle(color: p.sub, fontSize: 12,
                fontWeight: FontWeight.w500)),
        const Spacer(),
        _Btn(
          label: 'Message',
          icon: Icons.chat_bubble_outline_rounded,
          color: p.sub,
          filled: false,
          onTap: () => showContractorJobDetailSheet(context, job: job,
              isAvailable: false),
        ),
        const SizedBox(width: 8),
        _Btn(
          label: 'Mark Complete',
          icon: Icons.check_circle_outline_rounded,
          color: p.green,
          filled: true,
          onTap: () => _markComplete(context, ref),
        ),
      ]);
    }

    if (job.status == 'quoted') {
      return Row(children: [
        Icon(Icons.hourglass_top_rounded, size: 12, color: p.purple),
        const SizedBox(width: 5),
        Text(
          'Awaiting approval',
          style: TextStyle(
              color: p.purple,
              fontSize: 12,
              fontWeight: FontWeight.w500),
        ),
      ]);
    }

    if (job.status == 'work_submitted') {
      return Row(children: [
        Icon(Icons.hourglass_top_rounded, size: 12, color: p.blue),
        const SizedBox(width: 5),
        Expanded(child: Text('Awaiting landlord review',
            style: TextStyle(color: p.blue, fontSize: 12,
                fontWeight: FontWeight.w500))),
      ]);
    }

    if (job.status == 'disputed') {
      return Row(children: [
        Icon(Icons.gavel_outlined, size: 12, color: p.red),
        const SizedBox(width: 5),
        Expanded(child: Text(
          job.contractorDisputeResponse != null ? 'Response submitted' : 'Respond to dispute',
          style: TextStyle(color: p.red, fontSize: 12, fontWeight: FontWeight.w600),
        )),
        const SizedBox(width: 8),
        _Btn(
          label: 'View',
          icon: Icons.open_in_new_rounded,
          color: p.red,
          filled: true,
          onTap: () => showDisputeDetailSheet(context,
              incident: job, role: 'contractor'),
        ),
      ]);
    }

    if (job.status == 'completed') {
      return Row(children: [
        Icon(Icons.check_circle_rounded, size: 12, color: p.green),
        const SizedBox(width: 5),
        Text('Completed',
            style: TextStyle(
                color: p.green, fontSize: 12, fontWeight: FontWeight.w500)),
      ]);
    }

    return const SizedBox.shrink();
  }

  Future<void> _decline(BuildContext context, WidgetRef ref) async {
    final ok = await ref.read(declineJobProvider.notifier).decline(job.id);
    if (!ok && context.mounted) {
      showAbodeToast(context, 'Failed to pass on job.', isError: true);
    }
  }

  Future<void> _markComplete(BuildContext context, WidgetRef ref) async {
    final ok =
        await ref.read(contractorMarkCompleteProvider.notifier).markComplete(job.id);
    if (!ok && context.mounted) {
      showAbodeToast(context, 'Failed to mark job complete.', isError: true);
    }
  }
}

// ─── Status pill ──────────────────────────────────────────────────────────────
class _StatusPill extends StatelessWidget {
  final String status;
  final Color color;
  const _StatusPill({required this.status, required this.color});

  @override
  Widget build(BuildContext context) {
    final label = switch (status) {
      'approved'        => 'Open',
      'visit_requested' => 'Visit requested',
      'visit_confirmed' => 'Visit confirmed',
      'quoted'          => 'Quoted',
      'in_progress'     => 'In progress',
      'work_submitted'  => 'Submitted',
      'completed'       => 'Done',
      'disputed'        => 'Disputed',
      _                 => status,
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: Text(label,
          style: TextStyle(
              color: color,
              fontSize: 10,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.2)),
    );
  }
}

// ─── Button ───────────────────────────────────────────────────────────────────
class _Btn extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;
  final bool filled;
  final VoidCallback onTap;

  const _Btn({
    required this.label,
    required this.icon,
    required this.color,
    required this.onTap,
    this.filled = false,
  });

  @override
  Widget build(BuildContext context) {
    final p = AbodePalette.of(context);
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: filled ? color.withValues(alpha: 0.1) : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
              color: filled ? color.withValues(alpha: 0.3) : p.border),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, size: 13, color: filled ? color : p.muted),
          const SizedBox(width: 5),
          Text(label,
              style: TextStyle(
                  color: filled ? color : p.muted,
                  fontSize: 12,
                  fontWeight: FontWeight.w600)),
        ]),
      ),
    );
  }
}

// ─── Category chip ────────────────────────────────────────────────────────────

class _CategoryChip extends StatelessWidget {
  final String category;
  final AbodePalette p;
  const _CategoryChip({required this.category, required this.p});

  static const _icons = {
    'plumbing':     (Icons.water_drop_outlined,       Color(0xFF3B82F6)),
    'electrical':   (Icons.bolt_outlined,             Color(0xFFFBBF24)),
    'gas':          (Icons.local_fire_department_outlined, Color(0xFFF97316)),
    'roofing':      (Icons.roofing_outlined,          Color(0xFF8B5CF6)),
    'carpentry':    (Icons.carpenter,                 Color(0xFF92400E)),
    'painting':     (Icons.format_paint_outlined,     Color(0xFF14B8A6)),
    'pest_control': (Icons.bug_report_outlined,       Color(0xFFEF4444)),
    'cleaning':     (Icons.cleaning_services_outlined,Color(0xFF10B981)),
    'locksmith':    (Icons.lock_outline,              Color(0xFF6B7280)),
    'appliance':    (Icons.electrical_services_outlined, Color(0xFF6366F1)),
  };

  @override
  Widget build(BuildContext context) {
    final key = category.toLowerCase().replaceAll(' ', '_');
    final style = _icons[key] ?? (Icons.build_outlined, p.orange);
    final icon = style.$1;
    final color = style.$2;
    final label = category[0].toUpperCase() + category.substring(1).replaceAll('_', ' ');

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, size: 11, color: color),
        const SizedBox(width: 4),
        Text(label,
            style: TextStyle(
                color: color, fontSize: 11, fontWeight: FontWeight.w600)),
      ]),
    );
  }
}
