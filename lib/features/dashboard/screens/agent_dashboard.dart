import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/app_router.dart';
import '../../../core/supabase/supabase_client.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/role_sidebar.dart';
import '../widgets/bento_stat.dart';
import '../models/incident.dart';
import '../models/tenancy.dart';
import '../providers/agent_providers.dart';
import '../providers/dashboard_providers.dart';
import '../widgets/agent_welcome_pack_sheet.dart';
import '../widgets/notifications_sheet.dart';
import '../widgets/settings_sheet.dart';
import 'agent_agreement_screen.dart';
import 'agent_arrears_screen.dart';
import 'agent_compliance_screen.dart';
import 'agent_incidents_screen.dart';
import 'agent_inspection_screen.dart';
import 'agent_people_screen.dart';
import 'agent_tenancies_screen.dart';
import 'messaging_screen.dart';

// ─── Role accent ──────────────────────────────────────────────────────────────
const _accent = Color(0xFFA855F7);

// ─── Tab enum ─────────────────────────────────────────────────────────────────
enum _Tab { overview, tenancies, incidents, compliance, people, messages }

// ─── Root widget ──────────────────────────────────────────────────────────────
class AgentDashboard extends ConsumerStatefulWidget {
  const AgentDashboard({super.key});

  @override
  ConsumerState<AgentDashboard> createState() => _AgentDashboardState();
}

class _AgentDashboardState extends ConsumerState<AgentDashboard> {
  _Tab _tab = _Tab.overview;

  bool get _isMobile => MediaQuery.of(context).size.width < 700;

  @override
  Widget build(BuildContext context) {
    final profileAsync = ref.watch(currentProfileProvider);
    return profileAsync.when(
      loading: () => const _LoadingScreen(),
      error:   (_, __) => const _LoadingScreen(),
      data:    (profile) => _isMobile
          ? _buildMobileLayout(profile)
          : _buildDesktopLayout(profile),
    );
  }

  Widget _buildDesktopLayout(UserProfile? profile) {
    final p = AbodePalette.of(context);
    final safeProfile = profile ?? const UserProfile(id: '', fullName: '', role: 'agent');
    return Material(
      color: p.bg,
      child: Row(
        children: [
          RoleSidebar<_Tab>(
            profile:     safeProfile,
            accent:      _accent,
            roleLabel:   'agent',
            tabs:        _Tab.values,
            activeTab:   _tab,
            onTabChange: (t) => setState(() => _tab = t),
            labelOf:     (t) => switch (t) {
              _Tab.overview   => 'Overview',
              _Tab.tenancies  => 'Tenancies',
              _Tab.incidents  => 'Incidents',
              _Tab.compliance => 'Compliance',
              _Tab.people     => 'People',
              _Tab.messages   => 'Messages',
            },
            iconOf:      (t) => switch (t) {
              _Tab.overview   => Icons.grid_view_rounded,
              _Tab.tenancies  => Icons.home_work_outlined,
              _Tab.incidents  => Icons.build_outlined,
              _Tab.compliance => Icons.verified_user_outlined,
              _Tab.people     => Icons.people_outline,
              _Tab.messages   => Icons.chat_bubble_outline_rounded,
            },
            onSignOut:  _signOut,
            onSettings: () => showSettingsSheet(context,
                role: 'agent', accent: _accent, onSignOut: _signOut),
          ),
          Expanded(child: _buildContent(profile)),
        ],
      ),
    );
  }

  Widget _buildMobileLayout(UserProfile? profile) {
    final p = AbodePalette.of(context);
    return Material(
      color: p.bg,
      child: SafeArea(
        bottom: false,
        child: Column(
          children: [
            _MobileHeader(profile: profile, onSignOut: _signOut),
            Expanded(child: _buildContent(profile)),
            _MobileBottomNav(
              activeTab:   _tab,
              onTabChange: (t) => setState(() => _tab = t),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildContent(UserProfile? profile) => switch (_tab) {
    _Tab.overview   => _OverviewContent(profile: profile,
        onGoToTenancies:  () => setState(() => _tab = _Tab.tenancies),
        onGoToIncidents:  () => setState(() => _tab = _Tab.incidents),
        onGoToCompliance: () => setState(() => _tab = _Tab.compliance)),
    _Tab.tenancies  => const AgentTenanciesScreen(),
    _Tab.incidents  => const AgentIncidentsScreen(),
    _Tab.compliance => const AgentComplianceScreen(),
    _Tab.people     => const AgentPeopleScreen(),
    _Tab.messages   => const MessagingScreen(role: 'agent'),
  };

  Future<void> _signOut() async {
    await supabase.auth.signOut();
    if (mounted) context.go(AppRoutes.landing);
  }
}

// ─── Mobile header ────────────────────────────────────────────────────────────
class _MobileHeader extends ConsumerWidget {
  final UserProfile? profile;
  final VoidCallback onSignOut;
  const _MobileHeader({required this.profile, required this.onSignOut});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p      = AbodePalette.of(context);
    final unread = ref.watch(unreadNotificationCountProvider);
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
      color: p.surface,
      child: Row(
        children: [
          abodeLogo(),
          const SizedBox(width: 8),
          Text('Abode',
            style: TextStyle(color: p.text, fontWeight: FontWeight.w700,
                fontSize: 17, letterSpacing: -0.3)),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: _accent.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: _accent.withValues(alpha: 0.35)),
            ),
            child: Text('AGENT',
              style: TextStyle(color: _accent, fontSize: 10,
                  fontWeight: FontWeight.w700, letterSpacing: 0.5)),
          ),
          const Spacer(),
          // Notification bell
          GestureDetector(
            onTap: () => showNotificationsSheet(context),
            child: Stack(clipBehavior: Clip.none, children: [
              Container(
                width: 44, height: 44,
                decoration: BoxDecoration(
                  color: p.card,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: p.border),
                ),
                child: Icon(Icons.notifications_outlined, color: p.sub, size: 20),
              ),
              if (unread > 0)
                Positioned(
                  top: -3, right: -3,
                  child: Container(
                    padding: const EdgeInsets.all(3),
                    decoration: BoxDecoration(color: p.red, shape: BoxShape.circle),
                    child: Text(
                      unread > 9 ? '9+' : '$unread',
                      style: const TextStyle(
                        color: Colors.white, fontSize: 9,
                        fontWeight: FontWeight.w700)),
                  ),
                ),
            ]),
          ),
          const SizedBox(width: 8),
          // Settings gear
          GestureDetector(
            onTap: () => context.push(AppRoutes.settings),
            child: Container(
              width: 44, height: 44,
              decoration: BoxDecoration(
                color: p.card,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: p.border),
              ),
              child: Icon(Icons.settings_outlined, color: p.sub, size: 20),
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Mobile bottom nav ────────────────────────────────────────────────────────
class _MobileBottomNav extends StatelessWidget {
  final _Tab activeTab;
  final ValueChanged<_Tab> onTabChange;
  const _MobileBottomNav({required this.activeTab, required this.onTabChange});

  static const _icons = {
    _Tab.overview:    Icons.grid_view_rounded,
    _Tab.tenancies:   Icons.home_work_outlined,
    _Tab.incidents:   Icons.build_outlined,
    _Tab.compliance:  Icons.verified_user_outlined,
    _Tab.people:      Icons.people_outline,
    _Tab.messages:    Icons.chat_bubble_outline_rounded,
  };
  static const _labels = {
    _Tab.overview:    'Overview',
    _Tab.tenancies:   'Tenancies',
    _Tab.incidents:   'Incidents',
    _Tab.compliance:  'Compliance',
    _Tab.people:      'People',
    _Tab.messages:    'Messages',
  };

  @override
  Widget build(BuildContext context) {
    final p = AbodePalette.of(context);
    return Container(
      decoration: BoxDecoration(
        color: p.surface,
        border: Border(top: BorderSide(color: p.border)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
          child: Row(
            children: _Tab.values.map((t) {
              final active = t == activeTab;
              return Expanded(
                child: GestureDetector(
                  onTap: () => onTabChange(t),
                  behavior: HitTestBehavior.opaque,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 150),
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    decoration: BoxDecoration(
                      color: active ? _accent.withValues(alpha: 0.12) : Colors.transparent,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(_icons[t]!, size: 22,
                          color: active ? _accent : p.muted),
                        const SizedBox(height: 3),
                        Text(_labels[t]!,
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: active ? FontWeight.w600 : FontWeight.w400,
                            color: active ? _accent : p.muted,
                          )),
                      ],
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ),
      ),
    );
  }
}

// ─── Section header ───────────────────────────────────────────────────────────
class _DkSectionHeader extends StatelessWidget {
  final String title;
  const _DkSectionHeader({required this.title});

  @override
  Widget build(BuildContext context) {
    final p = AbodePalette.of(context);
    return Text(title,
      style: TextStyle(
        color: p.text, fontSize: 18,
        fontWeight: FontWeight.w700, letterSpacing: -0.3));
  }
}

// ─── Profile stat chip ────────────────────────────────────────────────────────
class _ProfileStatChip extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;
  const _ProfileStatChip({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final p = AbodePalette.of(context);
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: color.withValues(alpha: 0.2)),
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 16),
            const SizedBox(height: 4),
            Text(value,
                style: TextStyle(
                    color: color,
                    fontSize: 15,
                    fontWeight: FontWeight.w700)),
            Text(label,
                style: TextStyle(
                    color: p.muted, fontSize: 10)),
          ],
        ),
      ),
    );
  }
}

// ─── Overview content ─────────────────────────────────────────────────────────
class _OverviewContent extends ConsumerWidget {
  final UserProfile? profile;
  final VoidCallback onGoToTenancies;
  final VoidCallback onGoToIncidents;
  final VoidCallback onGoToCompliance;
  const _OverviewContent({
    required this.profile,
    required this.onGoToTenancies,
    required this.onGoToIncidents,
    required this.onGoToCompliance,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = AbodePalette.of(context);
    final statsAsync = ref.watch(agentStatsProvider);
    final incidentsAsync = ref.watch(agentRecentIncidentsProvider);
    final isMobile = MediaQuery.of(context).size.width < 700;
    final hPad = isMobile ? 16.0 : 32.0;
    final vPad = isMobile ? 20.0 : 28.0;

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(hPad, vPad, hPad, 48),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 860),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Welcome ──────────────────────────────────────────────────
              Text(
                'Welcome back, ${profile?.fullName.split(' ').first ?? 'Agent'}',
                style: TextStyle(color: p.text, fontSize: 24,
                    fontWeight: FontWeight.w700, letterSpacing: -0.4)),
              const SizedBox(height: 4),
              Text('Here\'s your portfolio at a glance.',
                style: TextStyle(color: p.sub, fontSize: 14)),
              const SizedBox(height: 24),

              // ── Stats grid ───────────────────────────────────────────────
              statsAsync.when(
                loading: () => _statsLoadingGrid(p),
                error: (_, __) => const SizedBox.shrink(),
                data: (stats) => _StatsGrid(
                  stats: stats,
                  onGoToTenancies:  onGoToTenancies,
                  onGoToIncidents:  onGoToIncidents,
                  onGoToCompliance: onGoToCompliance,
                ),
              ),
              const SizedBox(height: 20),

              // ── Alerts panel ─────────────────────────────────────────────
              _AlertsPanel(
                onGoToCompliance: onGoToCompliance,
                onGoToIncidents:  onGoToIncidents,
              ),

              const SizedBox(height: 20),

              // ── Portfolio health + quick actions ──────────────────────────
              statsAsync.maybeWhen(
                data: (stats) => Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _AgentPortfolioHealthCard(
                      stats: stats,
                      onGoToCompliance: onGoToCompliance,
                      onGoToIncidents:  onGoToIncidents,
                    ),
                    const SizedBox(height: 12),
                    _QuickActionsRow(
                      onGoToIncidents:  onGoToIncidents,
                      onGoToCompliance: onGoToCompliance,
                      onGoToTenancies:  onGoToTenancies,
                    ),
                    const SizedBox(height: 8),
                    const _PortfolioActionsRow(),
                  ],
                ),
                orElse: () => const SizedBox.shrink(),
              ),
              const SizedBox(height: 12),

              // ── Agent tools ───────────────────────────────────────────────
              const _AgentToolsRow(),
              const SizedBox(height: 20),

              // ── Expiring tenancies ────────────────────────────────────────
              _ExpiringTenanciesSection(onGoToTenancies: onGoToTenancies),
              const SizedBox(height: 20),

              // ── Recent incidents ──────────────────────────────────────────
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const _DkSectionHeader(title: 'Recent Incidents'),
                  GestureDetector(
                    onTap: onGoToIncidents,
                    child: Text('View all',
                      style: TextStyle(color: _accent, fontSize: 13,
                          fontWeight: FontWeight.w500)),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text('Latest maintenance across your managed portfolio.',
                style: TextStyle(color: p.sub, fontSize: 13)),
              const SizedBox(height: 16),
              incidentsAsync.when(
                loading: () => Center(
                  child: Padding(
                    padding: const EdgeInsets.all(32),
                    child: CircularProgressIndicator(color: _accent, strokeWidth: 2),
                  ),
                ),
                error: (_, __) => const SizedBox.shrink(),
                data: (incidents) {
                  if (incidents.isEmpty) {
                    return _emptyStateCard(context,
                      icon: Icons.check_circle_outline,
                      message: 'No incidents yet.',
                    );
                  }
                  return Column(
                    children: incidents.map((i) => _IncidentTile(incident: i)).toList(),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _statsLoadingGrid(AbodePalette p) {
    Widget skel() => Expanded(child: Container(
      height: 88,
      decoration: BoxDecoration(
        color: p.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: p.border),
      ),
    ));
    return Column(children: [
      Row(children: [skel(), const SizedBox(width: 12), skel()]),
      const SizedBox(height: 12),
      Row(children: [skel(), const SizedBox(width: 12), skel()]),
    ]);
  }
}

Widget _emptyStateCard(BuildContext context,
    {required IconData icon, required String message}) {
  final p = AbodePalette.of(context);
  return Container(
    padding: const EdgeInsets.all(32),
    decoration: BoxDecoration(
      color: p.card, borderRadius: BorderRadius.circular(14),
      border: Border.all(color: p.border),
      boxShadow: p.cardShadow,
    ),
    child: Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: p.muted, size: 36),
          const SizedBox(height: 10),
          Text(message,
            style: TextStyle(color: p.sub, fontSize: 14)),
        ],
      ),
    ),
  );
}

// ─── Alerts panel ────────────────────────────────────────────────────────────
class _AlertsPanel extends ConsumerWidget {
  final VoidCallback onGoToCompliance;
  final VoidCallback onGoToIncidents;
  const _AlertsPanel(
      {required this.onGoToCompliance, required this.onGoToIncidents});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = AbodePalette.of(context);
    final alertsAsync = ref.watch(agentAlertsProvider);
    return alertsAsync.maybeWhen(
      data: (alerts) {
        if (alerts.isEmpty) return const SizedBox.shrink();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 6, height: 6,
                  decoration: BoxDecoration(
                      color: p.red, shape: BoxShape.circle),
                ),
                const SizedBox(width: 8),
                Text('Action Required',
                    style: TextStyle(
                        color: p.text,
                        fontSize: 15,
                        fontWeight: FontWeight.w700)),
                const SizedBox(width: 6),
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 7, vertical: 2),
                  decoration: BoxDecoration(
                    color: p.red.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text('${alerts.length}',
                      style: TextStyle(
                          color: p.red,
                          fontSize: 11,
                          fontWeight: FontWeight.w700)),
                ),
              ],
            ),
            const SizedBox(height: 10),
            ...alerts.take(4).map((a) => Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: GestureDetector(
                onTap: a.type == 'awaabs'
                    ? onGoToIncidents
                    : onGoToCompliance,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 12, vertical: 10),
                  decoration: BoxDecoration(
                    color: a.color.withValues(alpha: 0.06),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                        color: a.color.withValues(alpha: 0.25)),
                  ),
                  child: Row(
                    children: [
                      Icon(a.icon, color: a.color, size: 16),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment:
                              CrossAxisAlignment.start,
                          children: [
                            Text(a.title,
                                style: TextStyle(
                                    color: a.color,
                                    fontSize: 13,
                                    fontWeight:
                                        FontWeight.w600)),
                            Text(a.subtitle,
                                style: TextStyle(
                                    color: p.sub,
                                    fontSize: 11),
                                overflow:
                                    TextOverflow.ellipsis),
                          ],
                        ),
                      ),
                      Icon(Icons.chevron_right_rounded,
                          color: a.color.withValues(alpha: 0.5),
                          size: 16),
                    ],
                  ),
                ),
              ),
            )),
          ],
        );
      },
      orElse: () => const SizedBox.shrink(),
    );
  }
}

// ─── Stats grid ───────────────────────────────────────────────────────────────
class _StatsGrid extends StatelessWidget {
  final Map<String, int> stats;
  final VoidCallback onGoToTenancies;
  final VoidCallback onGoToIncidents;
  final VoidCallback onGoToCompliance;
  const _StatsGrid({
    required this.stats,
    required this.onGoToTenancies,
    required this.onGoToIncidents,
    required this.onGoToCompliance,
  });

  @override
  Widget build(BuildContext context) {
    final p = AbodePalette.of(context);
    final awaabsOpen = stats['awaabs_open'] ?? 0;
    final certIssues = stats['cert_issues'] ?? 0;
    final petPending = stats['pet_pending'] ?? 0;
    return Column(children: [
      Row(children: [
        BentoStat(
          value: '${stats['tenancies'] ?? 0}',
          label: 'Active Tenancies',
          sub: 'Across all landlords',
          icon: Icons.home_work_outlined,
          color: p.blue,
          onTap: onGoToTenancies,
        ),
        const SizedBox(width: 12),
        BentoStat(
          value: '${stats['open_incidents'] ?? 0}',
          label: 'Open Incidents',
          sub: awaabsOpen > 0 ? '$awaabsOpen Awaab\'s Law' : 'Awaiting resolution',
          icon: Icons.build_outlined,
          color: awaabsOpen > 0 ? p.red : p.orange,
          onTap: onGoToIncidents,
        ),
      ]),
      const SizedBox(height: 12),
      Row(children: [
        BentoStat(
          value: certIssues > 0 ? '$certIssues' : '✓',
          label: 'Compliance',
          sub: certIssues > 0
              ? '$certIssues cert${certIssues > 1 ? 's' : ''} expiring/expired'
              : 'All certs valid',
          icon: Icons.verified_user_outlined,
          color: certIssues > 0 ? p.amber : p.green,
          onTap: onGoToCompliance,
        ),
        const SizedBox(width: 12),
        BentoStat(
          value: '$petPending',
          label: 'Pet Requests',
          sub: petPending > 0 ? 'Awaiting response' : 'None pending',
          icon: Icons.pets_outlined,
          color: petPending > 0 ? p.amber : p.muted,
          onTap: onGoToCompliance,
        ),
      ]),
    ]);
  }
}

// ─── Incident tile ────────────────────────────────────────────────────────────
class _IncidentTile extends StatelessWidget {
  final Incident incident;
  const _IncidentTile({required this.incident});

  @override
  Widget build(BuildContext context) {
    final p = AbodePalette.of(context);
    final sc = _statusColor(p, incident.status);
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: p.card, borderRadius: BorderRadius.circular(12),
        border: Border.all(color: p.border),
        boxShadow: p.cardShadow,
      ),
      child: Row(
        children: [
          Container(
            width: 8, height: 8,
            decoration: BoxDecoration(color: sc, shape: BoxShape.circle),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(incident.title,
                  style: TextStyle(color: p.text, fontSize: 14,
                      fontWeight: FontWeight.w600),
                  maxLines: 1, overflow: TextOverflow.ellipsis),
                if (incident.propertyAddress != null)
                  Text(incident.propertyAddress!,
                    style: TextStyle(color: p.sub, fontSize: 12),
                    maxLines: 1, overflow: TextOverflow.ellipsis),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: sc.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(_statusLabel(incident.status),
              style: TextStyle(color: sc, fontSize: 11,
                  fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );
  }

  Color _statusColor(AbodePalette p, String s) => switch (s) {
    'reported'    => p.blue,
    'approved'    => p.amber,
    'quoted'      => _accent,
    'in_progress' => p.orange,
    'completed'   => p.green,
    _             => p.sub,
  };

  String _statusLabel(String s) =>
    s.replaceAll('_', ' ').split(' ')
      .map((w) => w.isEmpty ? '' : '${w[0].toUpperCase()}${w.substring(1)}')
      .join(' ');
}

// ─── Expiring tenancies section ───────────────────────────────────────────────
class _ExpiringTenanciesSection extends ConsumerWidget {
  final VoidCallback onGoToTenancies;
  const _ExpiringTenanciesSection({required this.onGoToTenancies});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = AbodePalette.of(context);
    final tenanciesAsync = ref.watch(agentTenanciesProvider);
    return tenanciesAsync.maybeWhen(
      data: (all) {
        final now = DateTime.now();
        final expiring = all.where((t) {
          if (t.endDate == null) return false;
          final days = t.endDate!.difference(now).inDays;
          return days >= 0 && days <= 90;
        }).toList()
          ..sort((a, b) => a.endDate!.compareTo(b.endDate!));

        if (expiring.isEmpty) return const SizedBox.shrink();

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(children: [
                  const _DkSectionHeader(title: 'Expiring Tenancies'),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                    decoration: BoxDecoration(
                      color: p.amber.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text('${expiring.length}',
                        style: TextStyle(
                            color: p.amber,
                            fontSize: 11,
                            fontWeight: FontWeight.w700)),
                  ),
                ]),
                GestureDetector(
                  onTap: onGoToTenancies,
                  child: Text('View all',
                    style: TextStyle(
                        color: _accent, fontSize: 13, fontWeight: FontWeight.w500)),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text('Tenancies ending within the next 90 days.',
              style: TextStyle(color: p.sub, fontSize: 13)),
            const SizedBox(height: 12),
            ...expiring.take(4).map((t) => _ExpiryTile(tenancy: t)),
          ],
        );
      },
      orElse: () => const SizedBox.shrink(),
    );
  }
}

class _ExpiryTile extends StatelessWidget {
  final Tenancy tenancy;
  const _ExpiryTile({required this.tenancy});

  @override
  Widget build(BuildContext context) {
    final p = AbodePalette.of(context);
    final now  = DateTime.now();
    final days = tenancy.endDate!.difference(now).inDays;
    final color = days <= 14 ? p.red : days <= 30 ? p.amber : p.green;
    final label = days == 0 ? 'Today'
        : days == 1 ? 'Tomorrow'
        : 'in $days days';

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
      decoration: BoxDecoration(
        color: p.card,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.3)),
        boxShadow: p.cardShadow,
      ),
      child: Row(
        children: [
          Container(
            width: 8, height: 8,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(tenancy.addressLine1,
                  style: TextStyle(
                      color: p.text, fontSize: 13, fontWeight: FontWeight.w600),
                  maxLines: 1, overflow: TextOverflow.ellipsis),
                if (tenancy.tenants.isNotEmpty)
                  Text(tenancy.tenants.first.fullName ?? tenancy.shortAddress,
                    style: TextStyle(color: p.sub, fontSize: 11),
                    maxLines: 1, overflow: TextOverflow.ellipsis),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(label,
                style: TextStyle(
                    color: color, fontSize: 12, fontWeight: FontWeight.w700)),
              Text('Expires ${tenancy.endDate!.day}/${tenancy.endDate!.month}/${tenancy.endDate!.year}',
                style: TextStyle(color: p.muted, fontSize: 10)),
            ],
          ),
        ],
      ),
    );
  }
}

// ─── Agent tools row ─────────────────────────────────────────────────────────
class _AgentToolsRow extends StatelessWidget {
  const _AgentToolsRow();

  @override
  Widget build(BuildContext context) {
    final p = AbodePalette.of(context);
    return GestureDetector(
      onTap: () => showWelcomePackSheet(context),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: p.card,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: p.border),
          boxShadow: p.cardShadow,
        ),
        child: Row(
          children: [
            Container(
              width: 34, height: 34,
              decoration: BoxDecoration(
                color: _accent.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(9),
              ),
              child: Icon(Icons.mail_outline_rounded,
                  color: _accent, size: 18),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Tenant Welcome Pack',
                      style: TextStyle(
                          color: p.text,
                          fontSize: 13,
                          fontWeight: FontWeight.w600)),
                  Text(
                    'Generate a move-in welcome letter for a new tenant',
                    style: TextStyle(color: p.sub, fontSize: 11),
                    maxLines: 1, overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            Icon(Icons.arrow_forward_ios_rounded,
                color: p.muted, size: 12),
          ],
        ),
      ),
    );
  }
}

// ─── Agent portfolio health card ──────────────────────────────────────────────
class _AgentPortfolioHealthCard extends StatelessWidget {
  final Map<String, int> stats;
  final VoidCallback onGoToCompliance;
  final VoidCallback onGoToIncidents;
  const _AgentPortfolioHealthCard({
    required this.stats,
    required this.onGoToCompliance,
    required this.onGoToIncidents,
  });

  @override
  Widget build(BuildContext context) {
    final p = AbodePalette.of(context);
    final tenancies     = stats['tenancies']      ?? 0;
    final openIncidents = stats['open_incidents'] ?? 0;
    final awaabsOpen    = stats['awaabs_open']    ?? 0;
    final certIssues    = stats['cert_issues']    ?? 0;
    final petPending    = stats['pet_pending']    ?? 0;

    final bool critical = awaabsOpen > 0 || certIssues > 2;
    final bool warning  = certIssues > 0 ||
        (tenancies > 0 && openIncidents / tenancies > 0.3);
    final healthLabel = critical ? 'Needs Attention' : warning ? 'Good' : 'Excellent';
    final healthColor = critical ? p.red : warning ? p.amber : p.green;
    final healthIcon  = critical
        ? Icons.warning_amber_rounded
        : warning ? Icons.info_outline : Icons.check_circle_outline;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: p.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: healthColor.withValues(alpha: 0.28)),
        boxShadow: p.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 32, height: 32,
                decoration: BoxDecoration(
                  color: healthColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(9),
                ),
                child: Icon(Icons.health_and_safety_outlined,
                    color: healthColor, size: 17),
              ),
              const SizedBox(width: 10),
              Text('Portfolio Health',
                  style: TextStyle(
                      color: p.text,
                      fontSize: 15,
                      fontWeight: FontWeight.w700)),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: healthColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                      color: healthColor.withValues(alpha: 0.3)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(healthIcon, color: healthColor, size: 11),
                    const SizedBox(width: 4),
                    Text(healthLabel,
                        style: TextStyle(
                            color: healthColor,
                            fontSize: 11,
                            fontWeight: FontWeight.w700)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          _HealthMetricRow(
            icon: Icons.verified_user_outlined,
            label: 'Compliance',
            value: certIssues == 0 ? '✓' : '$certIssues',
            detail: certIssues == 0
                ? 'All certs valid across portfolio'
                : '$certIssues certificate${certIssues > 1 ? 's' : ''} expiring or expired',
            color: certIssues == 0 ? p.green : certIssues > 2 ? p.red : p.amber,
            onTap: onGoToCompliance,
          ),
          const SizedBox(height: 10),
          _HealthMetricRow(
            icon: Icons.balance_outlined,
            label: "Awaab's Law",
            value: awaabsOpen == 0 ? '✓' : '$awaabsOpen',
            detail: awaabsOpen == 0
                ? 'No housing hazard SLA breaches'
                : '$awaabsOpen incident${awaabsOpen > 1 ? 's' : ''} require urgent hazard response',
            color: awaabsOpen == 0 ? p.green : p.red,
            onTap: onGoToIncidents,
          ),
          const SizedBox(height: 10),
          _HealthMetricRow(
            icon: Icons.build_outlined,
            label: 'Open Incidents',
            value: '$openIncidents',
            detail: tenancies > 0
                ? '${(openIncidents / tenancies * 100).round()}% of tenancies have active issues'
                : '$openIncidents total open maintenance requests',
            color: tenancies > 0 && openIncidents / tenancies > 0.3
                ? p.amber
                : p.sub,
            onTap: onGoToIncidents,
          ),
          if (petPending > 0) ...[
            const SizedBox(height: 10),
            _HealthMetricRow(
              icon: Icons.pets_outlined,
              label: 'Pet Requests',
              value: '$petPending',
              detail:
                  '$petPending request${petPending > 1 ? 's' : ''} awaiting your decision',
              color: p.amber,
              onTap: onGoToCompliance,
            ),
          ],
        ],
      ),
    );
  }
}

class _HealthMetricRow extends StatelessWidget {
  final IconData icon;
  final String label, value, detail;
  final Color color;
  final VoidCallback onTap;
  const _HealthMetricRow({
    required this.icon,
    required this.label,
    required this.value,
    required this.detail,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final p = AbodePalette.of(context);
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Row(
        children: [
          Container(
            width: 30, height: 30,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, color: color, size: 15),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label,
                    style: TextStyle(color: p.sub, fontSize: 11)),
                Text(detail,
                    style: TextStyle(
                        color: p.text,
                        fontSize: 12,
                        fontWeight: FontWeight.w500),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis),
              ],
            ),
          ),
          Text(value,
              style: TextStyle(
                  color: color,
                  fontSize: 16,
                  fontWeight: FontWeight.w700)),
          const SizedBox(width: 4),
          Icon(Icons.chevron_right_rounded, color: p.muted, size: 14),
        ],
      ),
    );
  }
}

// ─── Quick actions row ────────────────────────────────────────────────────────
class _QuickActionsRow extends StatelessWidget {
  final VoidCallback onGoToIncidents;
  final VoidCallback onGoToCompliance;
  final VoidCallback onGoToTenancies;
  const _QuickActionsRow({
    required this.onGoToIncidents,
    required this.onGoToCompliance,
    required this.onGoToTenancies,
  });

  @override
  Widget build(BuildContext context) {
    final p = AbodePalette.of(context);
    return Row(
      children: [
        _ActionButton(
          icon: Icons.build_circle_outlined,
          label: 'Incidents',
          color: p.orange,
          onTap: onGoToIncidents,
        ),
        const SizedBox(width: 8),
        _ActionButton(
          icon: Icons.verified_user_outlined,
          label: 'Compliance',
          color: p.green,
          onTap: onGoToCompliance,
        ),
        const SizedBox(width: 8),
        _ActionButton(
          icon: Icons.home_work_outlined,
          label: 'Tenancies',
          color: p.blue,
          onTap: onGoToTenancies,
        ),
      ],
    );
  }
}

class _PortfolioActionsRow extends StatelessWidget {
  const _PortfolioActionsRow();

  @override
  Widget build(BuildContext context) {
    final p = AbodePalette.of(context);
    return Row(children: [
      _ActionButton(
        icon: Icons.receipt_long_outlined,
        label: 'Arrears',
        color: p.red,
        onTap: () => Navigator.of(context).push(MaterialPageRoute(
          builder: (_) => const AgentArrearsScreen())),
      ),
      const SizedBox(width: 8),
      _ActionButton(
        icon: Icons.home_work_outlined,
        label: 'Inspections',
        color: p.blue,
        onTap: () => Navigator.of(context).push(MaterialPageRoute(
          builder: (_) => const AgentInspectionScreen())),
      ),
      const SizedBox(width: 8),
      _ActionButton(
        icon: Icons.handshake_outlined,
        label: 'Agreements',
        color: const Color(0xFFA855F7),
        onTap: () => Navigator.of(context).push(MaterialPageRoute(
          builder: (_) => const AgentAgreementScreen())),
      ),
    ]);
  }
}

class _ActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;
  const _ActionButton({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: color.withValues(alpha: 0.2)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, color: color, size: 20),
              const SizedBox(height: 4),
              Text(label,
                  style: TextStyle(
                      color: color,
                      fontSize: 11,
                      fontWeight: FontWeight.w600)),
            ],
          ),
        ),
      ),
    );
  }
}

// ─── Loading screen ───────────────────────────────────────────────────────────
class _LoadingScreen extends StatelessWidget {
  const _LoadingScreen();

  @override
  Widget build(BuildContext context) {
    final p = AbodePalette.of(context);
    return Material(
      color: p.bg,
      child: const Center(
        child: CircularProgressIndicator(color: _accent, strokeWidth: 2),
      ),
    );
  }
}
