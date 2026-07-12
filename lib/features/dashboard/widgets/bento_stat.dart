import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';

/// Bento-style stat card with a large coloured number.
/// Always uses [Expanded] so place two in a [Row] with a [SizedBox(width: 10)] between.
class BentoStat extends StatelessWidget {
  final String value;
  final String label;
  final String? sub;
  final IconData icon;
  final Color color;
  final VoidCallback? onTap;

  const BentoStat({
    super.key,
    required this.value,
    required this.label,
    required this.icon,
    required this.color,
    this.sub,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final p = AbodePalette.of(context);
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: p.card,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: p.border),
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
              style: TextStyle(color: p.muted, fontSize: 11, fontWeight: FontWeight.w500),
              maxLines: 1, overflow: TextOverflow.ellipsis),
            if (sub != null) ...[
              const SizedBox(height: 2),
              Text(sub!,
                style: TextStyle(color: p.muted, fontSize: 10),
                maxLines: 1, overflow: TextOverflow.ellipsis),
            ],
          ]),
        ),
      ),
    );
  }
}
