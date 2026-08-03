import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../models/plan.dart';
import '../providers/dashboard_providers.dart';
import 'upgrade_sheet.dart';

/// Trial countdown / lapsed-account prompt.
///
/// Reads the server-computed [accountStateProvider] so it can never disagree
/// with `enforce_write_entitlement()`. Without this a lapsed landlord's first
/// clue that anything was wrong was a raw PostgrestException surfaced from a
/// failed insert.
///
/// Renders nothing for tenants, contractors and admins — they resolve to
/// `active` server-side and never pay.
class EntitlementBanner extends ConsumerWidget {
  const EntitlementBanner({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = AbodePalette.of(context);
    final stateAsync = ref.watch(accountStateProvider);

    return stateAsync.maybeWhen(
      orElse: () => const SizedBox.shrink(),
      data: (state) {
        if (state == AbodeAccountState.active) return const SizedBox.shrink();

        final lapsed = state == AbodeAccountState.readOnly;
        final days = ref.watch(trialDaysLeftProvider).valueOrNull;

        // Stay quiet for most of the trial; start nudging in the last fortnight.
        if (!lapsed && (days == null || days > 14)) return const SizedBox.shrink();

        final accent = lapsed ? p.red : p.amber;
        final title = lapsed
            ? 'Your free trial has ended'
            : days == 0
                ? 'Your trial ends today'
                : 'Trial ends in $days day${days == 1 ? '' : 's'}';
        final body = lapsed
            ? 'Everything stays visible, but you can\'t add properties or tenancies until you subscribe.'
            : 'Subscribe to keep adding properties and collecting rent. From ${AbodePricing.headline}/month.';

        return Container(
          margin: const EdgeInsets.fromLTRB(20, 12, 20, 0),
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
          decoration: BoxDecoration(
            color: accent.withValues(alpha: 0.06),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: accent.withValues(alpha: 0.25)),
          ),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Icon(lapsed ? Icons.lock_outline_rounded : Icons.schedule_rounded,
                size: 18, color: accent),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(title,
                    style: TextStyle(
                        color: p.text, fontSize: 14, fontWeight: FontWeight.w700)),
                const SizedBox(height: 3),
                Text(body,
                    style: TextStyle(color: p.sub, fontSize: 12.5, height: 1.45)),
              ]),
            ),
            const SizedBox(width: 12),
            GestureDetector(
              onTap: () => showUpgradeSheet(context),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                decoration: BoxDecoration(
                  color: accent,
                  borderRadius: BorderRadius.circular(9),
                ),
                child: Text(lapsed ? 'Subscribe' : 'Upgrade',
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 13,
                        fontWeight: FontWeight.w700)),
              ),
            ),
          ]),
        );
      },
    );
  }
}
