import 'package:flow_app/core/widgets/adaptive_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../models/notification_item.dart';
import '../providers/dashboard_providers.dart';

void showNotificationsSheet(BuildContext context) {
  showAdaptiveSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => const _NotificationsSheet(),
  );
}

class _NotificationsSheet extends ConsumerWidget {
  const _NotificationsSheet();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p     = AbodePalette.of(context);
    final items = ref.watch(notificationsStreamProvider).valueOrNull ?? [];
    final loading = ref.watch(notificationsStreamProvider).isLoading;
    final unread = items.where((n) => !n.isRead).length;

    return Container(
      height: MediaQuery.of(context).size.height * 0.78,
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24))),
      child: Column(children: [
        // Handle + header
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
          child: Column(children: [
            Row(children: [
              Text('Notifications',
                style: TextStyle(color: p.text, fontSize: 18,
                    fontWeight: FontWeight.w800)),
              if (unread > 0) ...[
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                  decoration: BoxDecoration(
                    color: p.red, borderRadius: BorderRadius.circular(10)),
                  child: Text('$unread',
                    style: const TextStyle(color: Colors.white, fontSize: 11,
                        fontWeight: FontWeight.w700)),
                ),
              ],
              const Spacer(),
              if (unread > 0)
                GestureDetector(
                  onTap: () => ref
                      .read(markAllNotificationsReadProvider.notifier)
                      .markAll(),
                  child: Text('Mark all read',
                    style: TextStyle(color: p.blue, fontSize: 13,
                        fontWeight: FontWeight.w600)),
                ),
            ]),
          ]),
        ),
        const SizedBox(height: 12),
        Divider(height: 1, color: p.border),
        Expanded(
          child: loading
              ? Center(child: CircularProgressIndicator(
                  color: p.green, strokeWidth: 2))
              : items.isEmpty
                  ? Center(child: Column(
                      mainAxisSize: MainAxisSize.min, children: [
                        Container(
                          width: 56, height: 56,
                          decoration: BoxDecoration(
                            color: p.card,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: p.border)),
                          child: Icon(Icons.notifications_none_rounded,
                              color: p.muted, size: 26)),
                        const SizedBox(height: 12),
                        Text("You're all caught up",
                          style: TextStyle(color: p.sub, fontSize: 15,
                              fontWeight: FontWeight.w600)),
                        const SizedBox(height: 4),
                        Text('No new notifications',
                          style: TextStyle(color: p.muted, fontSize: 13)),
                      ]))
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 40),
                      itemCount: items.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 8),
                      itemBuilder: (_, i) => _NotifTile(
                        item: items[i],
                        p: p,
                        onTap: () {
                          final notif = items[i];
                          if (!notif.isRead) {
                            ref.read(markNotificationReadProvider.notifier)
                                .mark(notif.id);
                          }
                          final incidentId = notif.data['incident_id'] as String?;
                          final tenancyId  = notif.data['tenancy_id']  as String?;
                          if (incidentId != null) {
                            ref.read(deepLinkIncidentIdProvider.notifier).state = incidentId;
                          } else if (tenancyId != null) {
                            ref.read(deepLinkTenancyIdProvider.notifier).state = tenancyId;
                          }
                          Navigator.of(context).pop();
                        },
                      ),
                    ),
        ),
      ]),
    );
  }
}

class _NotifTile extends StatelessWidget {
  final NotificationItem item;
  final AbodePalette p;
  final VoidCallback onTap;
  const _NotifTile({required this.item, required this.p, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final read  = item.isRead;
    final color = item.iconColor(context);

    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: read ? p.card : color.withValues(alpha: 0.05),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
              color: read ? p.border : color.withValues(alpha: 0.2))),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Container(
            width: 36, height: 36,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10)),
            child: Icon(item.icon, color: color, size: 18)),
          const SizedBox(width: 12),
          Expanded(child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(item.title,
                style: TextStyle(color: p.text, fontSize: 13,
                    fontWeight: read ? FontWeight.w500 : FontWeight.w700)),
              if (item.body.isNotEmpty) ...[
                const SizedBox(height: 3),
                Text(item.body,
                  style: TextStyle(color: p.sub, fontSize: 12, height: 1.4)),
              ],
              const SizedBox(height: 4),
              Text(item.timeFormatted,
                style: TextStyle(color: p.muted, fontSize: 11)),
            ],
          )),
          if (!read)
            Container(
              width: 8, height: 8,
              margin: const EdgeInsets.only(top: 4, left: 6),
              decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
        ]),
      ),
    );
  }
}
