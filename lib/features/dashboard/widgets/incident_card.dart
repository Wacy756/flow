import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/adaptive_sheet.dart';
import '../models/incident.dart';
import '../models/payment_state.dart';

class IncidentCard extends StatelessWidget {
  final Incident incident;
  final String role;
  final String? currentUserId;
  final Future<void> Function(String action)? onAction;
  final VoidCallback? onViewThread;

  const IncidentCard({
    super.key,
    required this.incident,
    required this.role,
    this.currentUserId,
    this.onAction,
    this.onViewThread,
  });

  @override
  Widget build(BuildContext context) {
    final p = AbodePalette.of(context);
    final statusColor = _statusColor(p);
    final age = DateTime.now().difference(incident.createdAt).inDays;
    final isOverdue = age >= 14;
    final isWarning = age >= 7 && age < 14;
    final ageColor   = isOverdue ? p.red : isWarning ? p.amber : p.muted;
    final ageLabel   = age == 0 ? 'Today' : age == 1 ? '1d ago' : '${age}d ago';

    // No coloured side-stripe: the status pill already carries the state, and
    // an accent stripe on every card reads as template noise, not signal.
    return Container(
      clipBehavior: Clip.hardEdge,
      decoration: BoxDecoration(
        color: p.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: p.border),
        boxShadow: p.cardShadow,
      ),
      child: IntrinsicHeight(
        child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          // ── Content ───────────────────────────────────────────────────
          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 13, 14, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [

                  // Title + status pill
                  Row(children: [
                    Expanded(
                      child: Text(
                        incident.title,
                        style: TextStyle(
                          color: p.text, fontSize: 14,
                          fontWeight: FontWeight.w600, letterSpacing: -0.2),
                      ),
                    ),
                    const SizedBox(width: 8),
                    _StatusPill(status: incident.status, color: statusColor),
                  ]),

                  // Description
                  if (incident.description.isNotEmpty) ...[
                    const SizedBox(height: 5),
                    Text(
                      incident.description,
                      style: TextStyle(color: p.sub, fontSize: 12, height: 1.4),
                      maxLines: 2, overflow: TextOverflow.ellipsis,
                    ),
                  ],

                  // Pipeline tracker
                  if (incident.status != 'disputed') ...[
                    const SizedBox(height: 10),
                    _PipelineTracker(status: incident.status),
                  ],

                  // Response clock — what the age actually means, and what to
                  // do about it. Previously a tenant saw only a red "56d ago"
                  // with no explanation and no escalation route.
                  if (incident.nextDeadline != null || incident.isStalled) ...[
                    const SizedBox(height: 10),
                    _ResponseClock(incident: incident, role: role),
                  ],

                  // Meta: address · age · Awaab's
                  const SizedBox(height: 8),
                  Row(children: [
                    if (incident.propertyAddress != null) ...[
                      Icon(Icons.location_on_outlined, size: 11, color: p.muted),
                      const SizedBox(width: 3),
                      Expanded(
                        child: Text(
                          incident.propertyAddress!,
                          style: TextStyle(color: p.muted, fontSize: 11),
                          maxLines: 1, overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ] else
                      const Spacer(),
                    if (incident.isAwaabsLaw)
                      Container(
                        margin: const EdgeInsets.only(left: 6),
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: p.red.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(4),
                          border: Border.all(color: p.red.withValues(alpha: 0.25))),
                        child: Text("Awaab's",
                          style: TextStyle(color: p.red, fontSize: 10, fontWeight: FontWeight.w700)),
                      ),
                    const SizedBox(width: 8),
                    Text(ageLabel,
                      style: TextStyle(
                        color: ageColor, fontSize: 11,
                        fontWeight: isOverdue || isWarning ? FontWeight.w600 : FontWeight.w400)),
                  ]),

                  // Action buttons
                  if (onViewThread != null || _actionLabel != null) ...[
                    const SizedBox(height: 10),
                    Row(children: [
                      // Thread — minimal text link, clearly secondary
                      if (onViewThread != null)
                        GestureDetector(
                          onTap: onViewThread,
                          child: Row(mainAxisSize: MainAxisSize.min, children: [
                            Icon(Icons.chat_bubble_outline_rounded,
                              size: 13, color: p.muted),
                            const SizedBox(width: 5),
                            Text('Thread',
                              style: TextStyle(
                                color: p.muted, fontSize: 12,
                                fontWeight: FontWeight.w500)),
                          ]),
                        ),
                      const Spacer(),
                      // Primary action — outlined, accented
                      if (_actionLabel != null)
                        _IncidentBtn(
                          icon: _urgentAction
                              ? Icons.verified_outlined
                              : Icons.check_circle_outline_rounded,
                          label: _actionLabel!,
                          onTap: () => onAction!(_primaryAction!),
                          p: p,
                          highlight: true,
                          highlightColor: _urgentAction ? p.green : statusColor,
                        ),
                    ]),
                  ],
                ],
              ),
            ),
          ),
        ]),
      ),
    );
  }

  Color _statusColor(AbodePalette p) => switch (incident.status) {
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

  String? get _actionLabel {
    if (role == 'landlord' && incident.status == 'reported')              return 'Approve';
    if (role == 'landlord' && incident.status == 'quoted')                return 'Review quote';
    if (role == 'landlord' && incident.status == 'work_submitted')        return 'Review work';
    if (role == 'landlord' && incident.status == 'disputed')              return 'View dispute';
    // Nobody has picked this up yet — hand it to one of my own contractors.
    if (role == 'landlord' && incident.status == 'approved'
        && incident.contractorId == null)                                 return 'Assign contractor';
    // Approved for payment but not yet settled. Abode moves no money, so the
    // landlord has to tell us when they have actually paid.
    if (role == 'landlord' && PaymentState.of(incident).isOutstanding)     return 'Mark as paid';
    if (role == 'tenant'   && incident.status == 'quoted')                return 'Review quote';
    if (role == 'contractor' && incident.status == 'approved')            return 'Accept job';
    if (role == 'contractor' && incident.status == 'disputed')            return 'View dispute';
    if (role == 'tenant' && incident.status == 'in_progress') {
      return incident.isContractorCompleted ? 'Confirm done' : 'Mark done';
    }
    if (role == 'tenant' && incident.status == 'visit_requested')         return 'Confirm visit';
    return null;
  }

  String? get _primaryAction {
    if (role == 'landlord' && incident.status == 'reported')              return 'approve_incident';
    if (role == 'landlord' && incident.status == 'quoted')                return 'review_quote';
    if (role == 'landlord' && incident.status == 'work_submitted')        return 'review_work';
    if (role == 'landlord' && incident.status == 'disputed')              return 'view_dispute';
    if (role == 'landlord' && incident.status == 'approved'
        && incident.contractorId == null)                                 return 'assign_contractor';
    if (role == 'landlord' && PaymentState.of(incident).isOutstanding)     return 'mark_paid';
    if (role == 'tenant'   && incident.status == 'quoted')                return 'review_quote';
    if (role == 'contractor' && incident.status == 'approved')            return 'accept_job';
    if (role == 'contractor' && incident.status == 'disputed')            return 'view_dispute';
    if (role == 'tenant' && incident.status == 'in_progress')             return 'tenant_complete';
    if (role == 'tenant' && incident.status == 'visit_requested')         return 'confirm_visit';
    return null;
  }

  bool get _urgentAction =>
      (role == 'tenant' && incident.status == 'in_progress' && incident.isContractorCompleted) ||
      (role == 'landlord' && incident.status == 'work_submitted');
}

// ─── Incident action button ───────────────────────────────────────────────────
class _IncidentBtn extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final AbodePalette p;
  final bool highlight;
  final Color? highlightColor;

  const _IncidentBtn({
    required this.icon,
    required this.label,
    required this.onTap,
    required this.p,
    this.highlight = false,
    this.highlightColor,
  });

  @override
  Widget build(BuildContext context) {
    final fg = highlight ? (highlightColor ?? p.green) : p.sub;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: highlight ? fg.withValues(alpha: 0.08) : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: highlight ? fg.withValues(alpha: 0.3) : p.border),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, size: 13, color: fg),
          const SizedBox(width: 5),
          Text(label,
            style: TextStyle(color: fg, fontSize: 12, fontWeight: FontWeight.w600)),
        ]),
      ),
    );
  }
}

// ─── Pipeline step tracker ────────────────────────────────────────────────────
class _PipelineTracker extends StatelessWidget {
  final String status;
  const _PipelineTracker({required this.status});

  static const _labels = ['Reported', 'Approved', 'Scheduled', 'Working', 'Done'];

  int get _step => switch (status) {
    'reported'        => 0,
    'approved'        => 1,
    'visit_requested' => 2,
    'visit_confirmed' => 2,
    'quoted'          => 2,
    'in_progress'     => 3,
    'work_submitted'  => 3,
    'completed'       => 4,
    _                 => 0,
  };

  Color _color(AbodePalette p) => switch (status) {
    'reported'        => p.amber,
    'approved'        => p.blue,
    'visit_requested' => p.amber,
    'visit_confirmed' => p.green,
    'quoted'          => p.purple,
    'in_progress'     => p.orange,
    'work_submitted'  => p.blue,
    'completed'       => p.green,
    _                 => p.sub,
  };

  @override
  Widget build(BuildContext context) {
    final p = AbodePalette.of(context);
    final step = _step;
    final accent = _color(p);

    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(
        children: List.generate(_labels.length * 2 - 1, (i) {
          if (i.isOdd) {
            final lineIdx = i ~/ 2;
            final done = lineIdx < step;
            return Expanded(
              child: Container(
                height: 2,
                decoration: BoxDecoration(
                  color: done ? accent.withValues(alpha: 0.6) : p.border,
                  borderRadius: BorderRadius.circular(1),
                ),
              ),
            );
          }
          final dotIdx = i ~/ 2;
          final done   = dotIdx < step;
          final active = dotIdx == step;
          return AnimatedContainer(
            duration: const Duration(milliseconds: 300),
            width:  active ? 9 : 6,
            height: active ? 9 : 6,
            decoration: BoxDecoration(
              color:  done || active ? accent : p.border,
              shape:  BoxShape.circle,
              boxShadow: active ? [BoxShadow(color: accent.withValues(alpha: 0.4), blurRadius: 4)] : null,
            ),
          );
        }),
      ),
      const SizedBox(height: 4),
      Text(
        _labels[step],
        style: TextStyle(color: accent, fontSize: 10, fontWeight: FontWeight.w600, letterSpacing: 0.1),
      ),
    ]);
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
      'reported'        => 'Reported',
      'approved'        => 'Approved',
      'visit_requested' => 'Visit requested',
      'visit_confirmed' => 'Visit confirmed',
      'quoted'          => 'Quoted',
      'in_progress'     => 'In progress',
      'work_submitted'  => 'Work submitted',
      'completed'       => 'Completed',
      'disputed'        => 'Disputed',
      _                 => status,
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.25))),
      child: Text(label,
        style: TextStyle(
          color: color, fontSize: 10,
          fontWeight: FontWeight.w700, letterSpacing: 0.2)),
    );
  }
}

// ─── Response clock ──────────────────────────────────────────────────────────
// Shows the live Awaab's Law deadline (or a stalled-repair warning) in plain
// English, and gives the tenant somewhere to go when it has been missed.
class _ResponseClock extends StatelessWidget {
  final Incident incident;
  final String role;
  const _ResponseClock({required this.incident, required this.role});

  @override
  Widget build(BuildContext context) {
    final p = AbodePalette.of(context);
    final i = incident;
    final days = i.daysToDeadline;
    final breached = i.isDeadlineBreached;

    final Color color;
    final String text;

    if (i.nextDeadline != null) {
      final label = i.nextDeadline!.label;
      if (breached) {
        color = p.red;
        final over = days == null ? null : -days;
        text = over == null || over <= 0
            ? '$label — overdue'
            : '$label — ${over}d overdue';
      } else if (days != null && days <= 2) {
        color = p.amber;
        text = days == 0 ? '$label — today' : '$label in ${days}d';
      } else {
        color = p.sub;
        text = '$label in ${days}d';
      }
    } else {
      // Stalled non-Awaab repair.
      color = p.amber;
      text = 'Open ${i.ageInDays} days with no completion';
    }

    final isTenant = role == 'tenant';

    return GestureDetector(
      onTap: isTenant ? () => _showEscalation(context, i) : null,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.07),
          borderRadius: BorderRadius.circular(9),
          border: Border.all(color: color.withValues(alpha: 0.22)),
        ),
        child: Row(children: [
          Icon(breached ? Icons.error_outline : Icons.schedule_rounded,
              size: 13, color: color),
          const SizedBox(width: 7),
          Expanded(child: Text(text,
              style: TextStyle(color: color, fontSize: 11.5,
                  fontWeight: FontWeight.w600))),
          if (isTenant) ...[
            Text('What can I do?',
                style: TextStyle(color: p.muted, fontSize: 10.5)),
            Icon(Icons.chevron_right_rounded, size: 14, color: p.muted),
          ],
        ]),
      ),
    );
  }
}

void _showEscalation(BuildContext context, Incident i) {
  showAdaptiveSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) {
      final p = AbodePalette.of(ctx);
      final breached = i.isDeadlineBreached;
      final steps = <(String, String)>[
        ('Chase it in writing',
         'Message your landlord in Abode. Everything here is timestamped, so '
         'you have a record of when you reported it and what was said.'),
        ('Keep evidence',
         'Photos, dates, and any effect on your health or belongings. Add '
         'photos to the repair thread so they stay attached to the job.'),
        ('Contact your council',
         "Environmental health can inspect and order a landlord to act. Search "
         "your council's name plus 'report a housing problem'."),
        ('Get free advice',
         'Shelter and Citizens Advice give free housing advice, including when '
         'a landlord is not meeting repair obligations.'),
      ];
      return Container(
        decoration: BoxDecoration(
          color: p.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        padding: const EdgeInsets.fromLTRB(22, 20, 22, 32),
        child: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(breached ? 'This repair is overdue' : 'Waiting on a repair',
                style: TextStyle(color: p.text, fontSize: 18,
                    fontWeight: FontWeight.w700, letterSpacing: -0.3)),
            const SizedBox(height: 6),
            Text(
              i.isAwaabsLaw
                  ? 'This has been flagged as a health hazard, which carries '
                    'legal response times for landlords in social housing under '
                    "Awaab's Law. Private landlords still have repair duties."
                  : 'Your landlord must keep the structure, and the water, gas, '
                    'electricity, heating and sanitation installations, in repair.',
              style: TextStyle(color: p.sub, fontSize: 13, height: 1.5)),
            const SizedBox(height: 18),
            ...steps.map((s) => Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(s.$1, style: TextStyle(color: p.text, fontSize: 13.5,
                    fontWeight: FontWeight.w700)),
                const SizedBox(height: 3),
                Text(s.$2, style: TextStyle(color: p.sub, fontSize: 12.5, height: 1.45)),
              ]),
            )),
            Text(
              'Abode is not a legal adviser. This is general guidance for England.',
              style: TextStyle(color: p.muted, fontSize: 11, height: 1.4)),
          ]),
        ),
      );
    },
  );
}
