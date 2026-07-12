import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

/// Two-segment toggle control used across dashboard tabs.
class AbodeSegmentedControl extends StatelessWidget {
  final String left, right;
  final bool showLeft;
  final VoidCallback onLeft, onRight;

  const AbodeSegmentedControl({
    super.key,
    required this.left,
    required this.right,
    required this.showLeft,
    required this.onLeft,
    required this.onRight,
  });

  @override
  Widget build(BuildContext context) {
    final p = AbodePalette.of(context);
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: p.border),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        _Seg(label: left,  active: showLeft,  onTap: onLeft,  p: p),
        _Seg(label: right, active: !showLeft, onTap: onRight, p: p),
      ]),
    );
  }
}

class _Seg extends StatelessWidget {
  final String label;
  final bool active;
  final VoidCallback onTap;
  final AbodePalette p;
  const _Seg({required this.label, required this.active, required this.onTap, required this.p});

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: onTap,
    child: AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      decoration: BoxDecoration(
        color: active ? p.card : Colors.transparent,
        borderRadius: BorderRadius.circular(8),
        border: active ? Border.all(color: p.border) : null,
      ),
      child: Text(label,
        style: TextStyle(
          color: active ? p.text : p.muted,
          fontSize: 13,
          fontWeight: active ? FontWeight.w600 : FontWeight.w400)),
    ),
  );
}
