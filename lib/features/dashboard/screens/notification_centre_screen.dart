import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../providers/dashboard_providers.dart';

class NotificationCentreScreen extends ConsumerWidget {
  const NotificationCentreScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p       = AbodePalette.of(context);
    final items   = ref.watch(notificationsStreamProvider).valueOrNull ?? [];
    final loading = ref.watch(notificationsStreamProvider).isLoading;
    final unread  = items.where((n) => !n.isRead).length;

    return Scaffold(
      backgroundColor: p.bg,
      appBar: AppBar(
        backgroundColor: p.surface,
        foregroundColor: p.text,
        elevation: 0,
        title: Row(children: [
          Text('Notifications',
            style: TextStyle(color: p.text, fontSize: 17, fontWeight: FontWeight.w700)),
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
        ]),
        actions: [
          if (unread > 0)
            TextButton(
              onPressed: () =>
                  ref.read(markAllNotificationsReadProvider.notifier).markAll(),
              child: Text('Mark all read',
                style: TextStyle(color: p.blue, fontSize: 13,
                    fontWeight: FontWeight.w600)),
            ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Divider(color: p.border, height: 1),
        ),
      ),
      body: loading
          ? Center(child: CircularProgressIndicator(
              color: const Color(0xFFF97316), strokeWidth: 2))
          : items.isEmpty
              ? Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Container(
                    width: 64, height: 64,
                    decoration: BoxDecoration(
                      color: p.card, borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: p.border)),
                    child: Icon(Icons.notifications_none_rounded,
                        color: p.muted, size: 30)),
                  const SizedBox(height: 16),
                  Text("You're all caught up",
                    style: TextStyle(color: p.text, fontSize: 17,
                        fontWeight: FontWeight.w700)),
                  const SizedBox(height: 6),
                  Text('No new notifications',
                    style: TextStyle(color: p.muted, fontSize: 14)),
                ]))
              : ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: items.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 8),
                  itemBuilder: (_, i) {
                    final item  = items[i];
                    final color = item.iconColor(context);
                    return GestureDetector(
                      onTap: () {
                        if (!item.isRead) {
                          ref.read(markNotificationReadProvider.notifier)
                              .mark(item.id);
                        }
                      },
                      child: Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: item.isRead
                              ? p.card
                              : color.withValues(alpha: 0.05),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                              color: item.isRead
                                  ? p.border
                                  : color.withValues(alpha: 0.2))),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              width: 40, height: 40,
                              decoration: BoxDecoration(
                                color: color.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(12)),
                              child: Icon(item.icon, color: color, size: 20)),
                            const SizedBox(width: 12),
                            Expanded(child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(item.title,
                                  style: TextStyle(
                                    color: p.text, fontSize: 14,
                                    fontWeight: item.isRead
                                        ? FontWeight.w500
                                        : FontWeight.w700)),
                                if (item.body.isNotEmpty) ...[
                                  const SizedBox(height: 4),
                                  Text(item.body,
                                    style: TextStyle(color: p.sub, fontSize: 13,
                                        height: 1.4)),
                                ],
                                const SizedBox(height: 4),
                                Text(item.timeFormatted,
                                  style: TextStyle(color: p.muted, fontSize: 12)),
                              ],
                            )),
                            if (!item.isRead)
                              Container(
                                width: 8, height: 8,
                                margin: const EdgeInsets.only(top: 4, left: 8),
                                decoration: BoxDecoration(
                                    color: color, shape: BoxShape.circle)),
                          ],
                        ),
                      ),
                    );
                  },
                ),
    );
  }
}
