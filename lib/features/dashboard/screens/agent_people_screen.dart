import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../providers/agent_providers.dart';
import 'agent_clients_screen.dart';

class AgentPeopleScreen extends ConsumerWidget {
  const AgentPeopleScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = AbodePalette.of(context);
    final peopleAsync  = ref.watch(agentPeopleProvider);
    final clientsAsync = ref.watch(agentManagedLandlordsProvider);
    final isDesktop = MediaQuery.of(context).size.width >= 700;

    void openClients() => isDesktop
        ? showAgentClientsSheet(context)
        : Navigator.push(context,
            MaterialPageRoute(builder: (_) => const AgentClientsScreen()));

    return ListView(
      padding: EdgeInsets.fromLTRB(isDesktop ? 24 : 16, 20, isDesktop ? 24 : 16, 32),
      children: [

        // ── Managed Landlord Clients ──────────────────────────────────
        Row(children: [
          Text('Managed Clients',
            style: TextStyle(color: p.text, fontSize: 16, fontWeight: FontWeight.w700)),
          const Spacer(),
          GestureDetector(
            onTap: openClients,
            child: Text('See all',
              style: TextStyle(color: p.green, fontSize: 13, fontWeight: FontWeight.w600)),
          ),
        ]),
        const SizedBox(height: 12),

        clientsAsync.when(
          loading: () => Center(child: CircularProgressIndicator(color: p.green, strokeWidth: 2)),
          error: (_, __) => const SizedBox.shrink(),
          data: (clients) {
            if (clients.isEmpty) {
              return GestureDetector(
                onTap: openClients,
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: p.card,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: p.border)),
                  child: Row(children: [
                    Icon(Icons.group_add_outlined, color: p.green, size: 22),
                    const SizedBox(width: 12),
                    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('Invite your first landlord client',
                        style: TextStyle(color: p.text, fontSize: 14, fontWeight: FontWeight.w600)),
                      Text('Manage their properties and tenancies from here.',
                        style: TextStyle(color: p.muted, fontSize: 12)),
                    ])),
                    Icon(Icons.chevron_right_rounded, color: p.muted),
                  ]),
                ),
              );
            }

            final active  = clients.where((c) => c.status == 'active').length;
            final pending = clients.where((c) => c.status == 'pending').length;

            return GestureDetector(
              onTap: openClients,
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: p.card,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: p.border)),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Text('${clients.length} landlord${clients.length == 1 ? "" : "s"}',
                      style: TextStyle(color: p.text, fontSize: 14, fontWeight: FontWeight.w700)),
                    const Spacer(),
                    Icon(Icons.chevron_right_rounded, color: p.muted),
                  ]),
                  const SizedBox(height: 10),
                  Row(children: [
                    _Pill('$active active', p.green, p),
                    if (pending > 0) ...[
                      const SizedBox(width: 8),
                      _Pill('$pending pending', p.amber, p),
                    ],
                  ]),
                ]),
              ),
            );
          },
        ),

        const SizedBox(height: 28),

        // ── All Tenants ───────────────────────────────────────────────
        Text('All Tenants',
          style: TextStyle(color: p.text, fontSize: 16, fontWeight: FontWeight.w700)),
        const SizedBox(height: 12),

        peopleAsync.when(
          loading: () => Center(
            child: Padding(
              padding: const EdgeInsets.all(32),
              child: CircularProgressIndicator(color: p.green, strokeWidth: 2),
            ),
          ),
          error: (e, _) => Text('Error: $e', style: TextStyle(color: p.red)),
          data: (people) {
            if (people.isEmpty) {
              return Center(child: Padding(
                padding: const EdgeInsets.all(32),
                child: Text('No tenants yet', style: TextStyle(color: p.muted, fontSize: 14)),
              ));
            }
            Widget personCard(person) => Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: p.card,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: p.border)),
              child: Row(children: [
                Container(
                  width: 38, height: 38,
                  decoration: BoxDecoration(
                    color: p.blue.withValues(alpha: 0.1),
                    shape: BoxShape.circle),
                  child: Center(child: Text(
                    person.fullName.isNotEmpty ? person.fullName[0].toUpperCase() : '?',
                    style: TextStyle(color: p.blue, fontWeight: FontWeight.w700)))),
                const SizedBox(width: 12),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(person.fullName.isEmpty ? 'Unknown' : person.fullName,
                    style: TextStyle(color: p.text, fontSize: 13, fontWeight: FontWeight.w600)),
                  Text(person.email ?? '', style: TextStyle(color: p.muted, fontSize: 12)),
                ])),
              ]),
            );
            if (isDesktop) {
              return LayoutBuilder(builder: (_, constraints) {
                final colW = (constraints.maxWidth - 12) / 2;
                return Wrap(
                  spacing: 12, runSpacing: 8,
                  children: people.map((person) => SizedBox(
                    width: colW,
                    child: personCard(person),
                  )).toList(),
                );
              });
            }
            return Column(children: people.map((person) =>
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: personCard(person),
              ),
            ).toList());
          },
        ),
      ],
    );
  }
}

class _Pill extends StatelessWidget {
  final String label;
  final Color color;
  final AbodePalette p;
  const _Pill(this.label, this.color, this.p);

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
    decoration: BoxDecoration(
      color: color.withValues(alpha: 0.1),
      borderRadius: BorderRadius.circular(20)),
    child: Text(label,
      style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.w600)),
  );
}
