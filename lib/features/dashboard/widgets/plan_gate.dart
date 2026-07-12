import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../models/plan.dart';
import '../providers/dashboard_providers.dart';
import 'upgrade_sheet.dart';

/// Wraps a widget behind a plan gate.
/// If the user's plan doesn't meet [requiredFeature], a blur+lock overlay
/// is shown instead. Tapping the overlay opens the upgrade sheet.
class PlanGate extends ConsumerWidget {
  final PlanFeature requiredFeature;
  final Widget child;

  const PlanGate({
    super.key,
    required this.requiredFeature,
    required this.child,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final planAsync = ref.watch(currentPlanProvider);

    return planAsync.when(
      loading: () => child,
      error: (_, __) => child,
      data: (plan) {
        if (plan.can(requiredFeature)) return child;
        return _LockedOverlay(feature: requiredFeature, child: child);
      },
    );
  }
}

class _LockedOverlay extends StatelessWidget {
  final PlanFeature feature;
  final Widget child;
  const _LockedOverlay({required this.feature, required this.child});

  @override
  Widget build(BuildContext context) {
    final p = AbodePalette.of(context);
    return GestureDetector(
      onTap: () => showUpgradeSheet(context, requiredFeature: feature),
      child: Stack(
        children: [
          // Blurred content underneath
          IgnorePointer(
            child: ImageFiltered(
              imageFilter: ImageFilter.blur(sigmaX: 3, sigmaY: 3),
              child: Opacity(opacity: 0.4, child: child),
            ),
          ),
          // Lock overlay
          Positioned.fill(
            child: Container(
              decoration: BoxDecoration(
                color: p.bg.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 52, height: 52,
                      decoration: BoxDecoration(
                        color: p.card,
                        shape: BoxShape.circle,
                        border: Border.all(color: p.border),
                        boxShadow: p.cardShadow,
                      ),
                      child: Icon(Icons.lock_outline_rounded,
                          color: p.sub, size: 22),
                    ),
                    const SizedBox(height: 10),
                    Text(feature.label,
                        style: TextStyle(
                            color: p.text,
                            fontSize: 14,
                            fontWeight: FontWeight.w700)),
                    const SizedBox(height: 4),
                    Text(
                      'Requires ${feature.requiredPlan.displayName} plan',
                      style: TextStyle(color: p.sub, fontSize: 12),
                    ),
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 8),
                      decoration: BoxDecoration(
                        color: const Color(0xFF3B82F6),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Text('Upgrade',
                          style: TextStyle(
                              color: Colors.white,
                              fontSize: 13,
                              fontWeight: FontWeight.w600)),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Inline upgrade nudge — a small banner shown inside a tab/section
/// rather than overlaying content.
class PlanNudge extends ConsumerWidget {
  final PlanFeature requiredFeature;
  final String message;

  const PlanNudge({
    super.key,
    required this.requiredFeature,
    required this.message,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final planAsync = ref.watch(currentPlanProvider);
    return planAsync.maybeWhen(
      data: (plan) {
        if (plan.can(requiredFeature)) return const SizedBox.shrink();
        return _NudgeBanner(feature: requiredFeature, message: message);
      },
      orElse: () => const SizedBox.shrink(),
    );
  }
}

class _NudgeBanner extends StatelessWidget {
  final PlanFeature feature;
  final String message;
  const _NudgeBanner({required this.feature, required this.message});

  @override
  Widget build(BuildContext context) {
    final p = AbodePalette.of(context);
    const accent = Color(0xFF3B82F6);
    return GestureDetector(
      onTap: () => showUpgradeSheet(context, requiredFeature: feature),
      child: Container(
        margin: const EdgeInsets.fromLTRB(20, 0, 20, 12),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: accent.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: accent.withValues(alpha: 0.25)),
        ),
        child: Row(children: [
          Icon(Icons.lock_outline_rounded, size: 15, color: accent),
          const SizedBox(width: 10),
          Expanded(child: Text(message,
              style: TextStyle(color: p.text, fontSize: 13))),
          Text('Upgrade →',
              style: const TextStyle(
                  color: accent, fontSize: 13, fontWeight: FontWeight.w600)),
        ]),
      ),
    );
  }
}
