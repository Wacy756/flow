import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../core/theme/app_colors.dart';

/// The landlord dashboard's portfolio summary card.
///
/// Lives here rather than inside `landlord_dashboard.dart` because the
/// marketing landing page renders the *same widget* with demo figures. That is
/// deliberate: the product shots on the marketing site used to be a hand-drawn
/// approximation that drifted from the real dashboard (different type scale,
/// different accent colours, a stat row the app never had). Sharing the widget
/// makes drift impossible.
///
/// Takes primitives rather than `List<Tenancy>` so it has no domain coupling.
class PortfolioHeroCard extends StatelessWidget {
  final double monthlyIncome;
  final int activeCount;
  final int totalProperties;
  final int totalTenants;
  final EdgeInsets margin;

  /// Pinned date for the marketing shot; defaults to the current month in-app.
  final DateTime? asOf;

  const PortfolioHeroCard({
    super.key,
    required this.monthlyIncome,
    required this.activeCount,
    required this.totalProperties,
    required this.totalTenants,
    this.margin = const EdgeInsets.fromLTRB(20, 12, 20, 0),
    this.asOf,
  });

  @override
  Widget build(BuildContext context) {
    final p = AbodePalette.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final fmt = NumberFormat.currency(symbol: '£', decimalDigits: 0);
    final annualIncome = monthlyIncome * 12;
    final bigNumColor = isDark ? Colors.white : p.text;

    return Container(
      margin: margin,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: isDark
              ? [const Color(0xFF0E0F10), const Color(0xFF070708)]
              : [p.card, p.surface],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: p.green.withValues(alpha: 0.15)),
        boxShadow: [BoxShadow(
          color: p.green.withValues(alpha: 0.08),
          blurRadius: 32, offset: const Offset(0, 10),
        )],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [

        // Top row — label + date
        Row(children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
            decoration: BoxDecoration(
              color: p.green.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: p.green.withValues(alpha: 0.2)),
            ),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Container(
                width: 6, height: 6,
                decoration: BoxDecoration(
                  color: p.green, shape: BoxShape.circle,
                  boxShadow: [BoxShadow(color: p.green.withValues(alpha: 0.6), blurRadius: 4)],
                ),
              ),
              const SizedBox(width: 5),
              Text('PORTFOLIO',
                style: TextStyle(color: p.green, fontSize: 10, fontWeight: FontWeight.w700, letterSpacing: 0.8)),
            ]),
          ),
          const Spacer(),
          Text(DateFormat('MMM yyyy').format(asOf ?? DateTime.now()),
            style: TextStyle(color: p.sub, fontSize: 12)),
        ]),
        const SizedBox(height: 14),

        // Big number
        monthlyIncome > 0
          ? Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('MONTHLY RENT',
                style: TextStyle(color: p.sub, fontSize: 11, fontWeight: FontWeight.w600, letterSpacing: 1.1)),
              const SizedBox(height: 3),
              Text(fmt.format(monthlyIncome),
                style: TextStyle(
                  color: bigNumColor,
                  fontSize: 48,
                  fontWeight: FontWeight.w200,
                  letterSpacing: -2.5,
                  height: 1.0,
                  fontFeatures: const [FontFeature.tabularFigures()],
                )),
              const SizedBox(height: 4),
              Text('${fmt.format(annualIncome)} / year · $activeCount active',
                style: TextStyle(color: p.sub, fontSize: 13)),
            ])
          : Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('PROPERTIES',
                style: TextStyle(color: p.sub, fontSize: 11, fontWeight: FontWeight.w600, letterSpacing: 1.1)),
              const SizedBox(height: 3),
              Text('$totalProperties',
                style: TextStyle(
                  color: bigNumColor, fontSize: 48,
                  fontWeight: FontWeight.w200, letterSpacing: -2.5, height: 1.0)),
              const SizedBox(height: 4),
              Text(totalProperties == 0
                  ? 'Add your first property to get started'
                  : '$totalTenants tenant${totalTenants == 1 ? "" : "s"} across $totalProperties propert${totalProperties == 1 ? "y" : "ies"}',
                style: TextStyle(color: p.sub, fontSize: 13)),
            ]),

        // Progress bar
        if (totalProperties > 0) ...[
          const SizedBox(height: 18),
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Text('$activeCount of $totalProperties properties active',
              style: TextStyle(color: p.sub, fontSize: 11)),
            Text('${(activeCount / totalProperties * 100).round()}%',
              style: TextStyle(color: p.green, fontSize: 11, fontWeight: FontWeight.w600)),
          ]),
          const SizedBox(height: 7),
          ClipRRect(
            borderRadius: BorderRadius.circular(3),
            child: LinearProgressIndicator(
              value: activeCount / totalProperties,
              backgroundColor: bigNumColor.withValues(alpha: 0.06),
              valueColor: AlwaysStoppedAnimation(p.green),
              minHeight: 3,
            ),
          ),
        ],
      ]),
    );
  }
}

/// Dashboard bento stat tile. Returns an [Expanded] — place inside a [Row].
///
/// Shared with the marketing site for the same reason as [PortfolioHeroCard].
class BentoStat extends StatelessWidget {
  final String value, label;
  final IconData icon;
  final Color color;
  final VoidCallback? onTap;
  final AbodePalette? p;

  const BentoStat({
    super.key,
    required this.value,
    required this.label,
    required this.icon,
    required this.color,
    this.onTap,
    this.p,
  });

  @override
  Widget build(BuildContext context) {
    final palette = p ?? AbodePalette.of(context);
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: palette.card,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: palette.border),
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Container(
              width: 32, height: 32,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(9),
              ),
              child: Icon(icon, color: color, size: 16),
            ),
            const SizedBox(height: 12),
            Text(value,
              style: TextStyle(color: color, fontSize: 26, fontWeight: FontWeight.w700, letterSpacing: -0.8)),
            const SizedBox(height: 3),
            Text(label,
              style: TextStyle(color: palette.muted, fontSize: 11, fontWeight: FontWeight.w500),
              maxLines: 1, overflow: TextOverflow.ellipsis),
          ]),
        ),
      ),
    );
  }
}
