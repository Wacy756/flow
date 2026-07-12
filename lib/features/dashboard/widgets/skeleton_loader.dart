import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';

class ListSkeleton extends StatelessWidget {
  final int itemCount;
  const ListSkeleton({super.key, this.itemCount = 3});

  @override
  Widget build(BuildContext context) {
    final c = AbodePalette.of(context);
    return Column(
      children: List.generate(
        itemCount,
        (_) => _SkeletonTile(color: c.border),
      ),
    );
  }
}

class _SkeletonTile extends StatelessWidget {
  final Color color;
  const _SkeletonTile({required this.color});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          _Box(w: 40, h: 40, r: 8, color: color),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _Box(w: double.infinity, h: 12, r: 4, color: color),
                const SizedBox(height: 6),
                _Box(w: 120, h: 10, r: 4, color: color),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Box extends StatelessWidget {
  final double w, h, r;
  final Color color;
  const _Box({required this.w, required this.h, required this.r, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: w,
      height: h,
      decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(r)),
    );
  }
}

class DashboardSkeleton extends StatelessWidget {
  const DashboardSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    final c = AbodePalette.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _Box(w: double.infinity, h: 80, r: 12, color: c.border),
        const SizedBox(height: 12),
        ListSkeleton(itemCount: 4),
      ],
    );
  }
}
