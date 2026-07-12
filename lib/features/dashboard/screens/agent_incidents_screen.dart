import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/segmented_control.dart';
import '../../../core/widgets/shimmer.dart';
import '../providers/agent_providers.dart';
import '../widgets/incident_card.dart';
import '../widgets/incident_comments_sheet.dart';

const _accent = Color(0xFFA855F7);

class AgentIncidentsScreen extends ConsumerStatefulWidget {
  const AgentIncidentsScreen({super.key});

  @override
  ConsumerState<AgentIncidentsScreen> createState() =>
      _AgentIncidentsScreenState();
}

class _AgentIncidentsScreenState
    extends ConsumerState<AgentIncidentsScreen> {
  bool _showOpen = true;

  @override
  Widget build(BuildContext context) {
    final p = AbodePalette.of(context);
    final isDesktop = MediaQuery.of(context).size.width >= 700;
    final incidentsAsync = ref.watch(agentRecentIncidentsProvider);

    return RefreshIndicator(
      color: _accent,
      onRefresh: () async => ref.invalidate(agentRecentIncidentsProvider),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [

        // ── Header ──────────────────────────────────────────────────────
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
          child: Row(children: [
            Text('Maintenance',
              style: TextStyle(
                color: p.text,
                fontSize: 22,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.5,
              )),
            const Spacer(),
            AbodeSegmentedControl(
              left: 'Open',
              right: 'Done',
              showLeft: _showOpen,
              onLeft:  () => setState(() => _showOpen = true),
              onRight: () => setState(() => _showOpen = false),
            ),
          ]),
        ),

        // ── Awaab's Law warning ──────────────────────────────────────────
        if (_showOpen)
          incidentsAsync.maybeWhen(
            data: (all) {
              final open    = all.where((i) => i.status != 'completed').toList();
              final overdue = open.where((i) =>
                DateTime.now().difference(i.createdAt).inDays >= 14).length;
              final urgent  = open.where((i) {
                final d = DateTime.now().difference(i.createdAt).inDays;
                return d >= 7 && d < 14;
              }).length;
              if (overdue == 0 && urgent == 0) return const SizedBox.shrink();
              final isRed = overdue > 0;
              final col   = isRed ? p.red : p.amber;
              return Container(
                margin: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
                decoration: BoxDecoration(
                  color: col.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: col.withValues(alpha: 0.2)),
                ),
                child: Row(children: [
                  Icon(Icons.timer_outlined, color: col, size: 15),
                  const SizedBox(width: 8),
                  Expanded(child: Text(
                    [
                      if (overdue > 0) '$overdue overdue — Awaab\'s Law risk',
                      if (urgent > 0)  '$urgent approaching 14-day limit',
                    ].join(' · '),
                    style: TextStyle(color: col, fontSize: 13, fontWeight: FontWeight.w500),
                  )),
                ]),
              );
            },
            orElse: () => const SizedBox.shrink(),
          ),

        // ── List ────────────────────────────────────────────────────────
        Expanded(child: incidentsAsync.when(
          loading: () => const SkeletonIncidentList(),
          error: (_, __) => _errorState(context, p,
            onRetry: () => ref.invalidate(agentRecentIncidentsProvider)),
          data: (all) {
            final list = all.where((i) => _showOpen
                ? i.status != 'completed'
                : i.status == 'completed').toList();

            if (list.isEmpty) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(48),
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    Container(
                      width: 52, height: 52,
                      decoration: BoxDecoration(
                        color: p.card,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: p.border),
                      ),
                      child: Icon(Icons.check_circle_outline_rounded,
                        color: _showOpen ? p.muted : p.green, size: 24),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      _showOpen
                          ? 'No open maintenance requests'
                          : 'No completed maintenance yet',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: p.sub, fontSize: 14, height: 1.5),
                    ),
                  ]),
                ),
              );
            }

            if (isDesktop) {
              return LayoutBuilder(builder: (_, constraints) {
                final colW = (constraints.maxWidth - 52) / 2;
                return SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
                  child: Wrap(
                    spacing: 12, runSpacing: 12,
                    children: list.map((incident) => SizedBox(
                      width: colW,
                      child: IncidentCard(
                        incident: incident,
                        role: 'agent',
                        onViewThread: () => showIncidentCommentsSheet(
                          context,
                          incidentId:    incident.id,
                          incidentTitle: incident.title,
                          role:          'agent',
                        ),
                      ),
                    )).toList(),
                  ),
                );
              });
            }

            return ListView.separated(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
              itemCount: list.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (_, i) => IncidentCard(
                incident: list[i],
                role: 'agent',
                onViewThread: () => showIncidentCommentsSheet(
                  context,
                  incidentId:    list[i].id,
                  incidentTitle: list[i].title,
                  role:          'agent',
                ),
              ),
            );
          },
        )),
      ]),
    );
  }
}

Widget _errorState(BuildContext context, AbodePalette p, {required VoidCallback onRetry}) {
  return Center(
    child: Padding(
      padding: const EdgeInsets.all(48),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Container(
          width: 56, height: 56,
          decoration: BoxDecoration(
            color: p.red.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: p.red.withValues(alpha: 0.2)),
          ),
          child: Icon(Icons.error_outline, color: p.red, size: 26),
        ),
        const SizedBox(height: 16),
        Text('Could not load incidents',
          textAlign: TextAlign.center,
          style: TextStyle(color: p.sub, fontSize: 14, height: 1.5)),
        const SizedBox(height: 14),
        GestureDetector(
          onTap: onRetry,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 9),
            decoration: BoxDecoration(
              color: p.card,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: p.border),
            ),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Icon(Icons.refresh_rounded, size: 14, color: p.sub),
              const SizedBox(width: 6),
              Text('Try again',
                style: TextStyle(color: p.sub, fontSize: 13, fontWeight: FontWeight.w600)),
            ]),
          ),
        ),
      ]),
    ),
  );
}
