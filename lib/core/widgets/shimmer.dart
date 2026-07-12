import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';

// ─── Core shimmer engine ──────────────────────────────────────────────────────

class AbodeShimmer extends StatefulWidget {
  final Widget child;
  const AbodeShimmer({super.key, required this.child});

  @override
  State<AbodeShimmer> createState() => _AbodeShimmerState();
}

class _AbodeShimmerState extends State<AbodeShimmer>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<double> _anim;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat();
    _anim = Tween<double>(begin: -2, end: 2).animate(
      CurvedAnimation(parent: _ctrl, curve: Curves.easeInOutSine),
    );
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _anim,
      builder: (_, __) => _ShimmerScope(offset: _anim.value, child: widget.child),
    );
  }
}

class _ShimmerScope extends InheritedWidget {
  final double offset;
  const _ShimmerScope({required this.offset, required super.child});

  static double of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_ShimmerScope>()?.offset ?? 0;

  @override
  bool updateShouldNotify(_ShimmerScope old) => old.offset != offset;
}

// ─── Single shimmer box ───────────────────────────────────────────────────────

class ShimmerBox extends StatelessWidget {
  final double width;
  final double height;
  final double radius;

  const ShimmerBox({
    super.key,
    this.width = double.infinity,
    required this.height,
    this.radius = 10,
  });

  @override
  Widget build(BuildContext context) {
    final p = AbodePalette.of(context);
    final offset = _ShimmerScope.of(context);
    final base  = p.card;
    final shine = p.border.withValues(alpha: 0.6);

    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        gradient: LinearGradient(
          begin: Alignment(offset - 1, 0),
          end:   Alignment(offset + 1, 0),
          colors: [base, shine, base],
          stops:  const [0.0, 0.5, 1.0],
        ),
      ),
    );
  }
}

// ─── Pre-built skeleton layouts ───────────────────────────────────────────────

/// Overview tab skeleton
class SkeletonOverview extends StatelessWidget {
  const SkeletonOverview({super.key});

  @override
  Widget build(BuildContext context) {
    return AbodeShimmer(
      child: SingleChildScrollView(
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          // Portfolio hero card
          _card(radius: 16, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              ShimmerBox(width: 90, height: 20, radius: 20),
              const Spacer(),
              ShimmerBox(width: 60, height: 14),
            ]),
            const SizedBox(height: 16),
            ShimmerBox(width: 120, height: 14),
            const SizedBox(height: 8),
            ShimmerBox(width: 180, height: 48, radius: 8),
            const SizedBox(height: 8),
            ShimmerBox(width: 160, height: 14),
            const SizedBox(height: 16),
            ShimmerBox(height: 4, radius: 4),
          ])),
          const SizedBox(height: 16),
          // Stat bento grid
          Row(children: [
            _statBox(), const SizedBox(width: 10),
            _statBox(), const SizedBox(width: 10),
            _statBox(), const SizedBox(width: 10),
            _statBox(),
          ]),
          const SizedBox(height: 20),
          // Section title
          ShimmerBox(width: 100, height: 16),
          const SizedBox(height: 12),
          // Quick action chips
          Row(children: [
            _chip(), const SizedBox(width: 10),
            _chip(), const SizedBox(width: 10),
            _chip(),
          ]),
          const SizedBox(height: 20),
          ShimmerBox(width: 120, height: 16),
          const SizedBox(height: 12),
          _incidentRow(),
          const SizedBox(height: 10),
          _incidentRow(),
        ]),
      ),
    );
  }

  Widget _card({required Widget child, double radius = 14}) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(borderRadius: BorderRadius.circular(radius)),
    child: child,
  );

  Widget _statBox() => Expanded(
    child: AspectRatio(
      aspectRatio: 0.9,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(borderRadius: BorderRadius.circular(14)),
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          ShimmerBox(width: 28, height: 28, radius: 8),
          const SizedBox(height: 8),
          ShimmerBox(width: 24, height: 18, radius: 4),
          const SizedBox(height: 6),
          ShimmerBox(width: 44, height: 11, radius: 4),
        ]),
      ),
    ),
  );

  Widget _chip() => Expanded(
    child: ShimmerBox(height: 40, radius: 20),
  );

  Widget _incidentRow() => Container(
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
    decoration: BoxDecoration(borderRadius: BorderRadius.circular(14)),
    child: Row(children: [
      ShimmerBox(width: 8, height: 40, radius: 4),
      const SizedBox(width: 12),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        ShimmerBox(height: 14),
        const SizedBox(height: 6),
        ShimmerBox(width: 100, height: 12),
      ])),
      const SizedBox(width: 12),
      ShimmerBox(width: 40, height: 12),
    ]),
  );
}

/// Tenancy card list skeleton
class SkeletonTenancyList extends StatelessWidget {
  final int count;
  const SkeletonTenancyList({super.key, this.count = 3});

  @override
  Widget build(BuildContext context) {
    return AbodeShimmer(
      child: ListView.separated(
        physics: const NeverScrollableScrollPhysics(),
        shrinkWrap: true,
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        itemCount: count,
        separatorBuilder: (_, __) => const SizedBox(height: 10),
        itemBuilder: (_, __) => _TenancyCardSkeleton(),
      ),
    );
  }
}

class _TenancyCardSkeleton extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(borderRadius: BorderRadius.circular(16)),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        ShimmerBox(width: 4, height: 50, radius: 4),
        const SizedBox(width: 12),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          ShimmerBox(width: 200, height: 15),
          const SizedBox(height: 6),
          ShimmerBox(width: 120, height: 12),
        ])),
        ShimmerBox(width: 60, height: 24, radius: 20),
      ]),
      const SizedBox(height: 14),
      Row(children: [
        ShimmerBox(width: 70, height: 28, radius: 8),
        const SizedBox(width: 8),
        ShimmerBox(width: 70, height: 28, radius: 8),
        const SizedBox(width: 8),
        ShimmerBox(width: 70, height: 28, radius: 8),
      ]),
    ]),
  );
}

/// Incident/maintenance list skeleton
class SkeletonIncidentList extends StatelessWidget {
  final int count;
  const SkeletonIncidentList({super.key, this.count = 4});

  @override
  Widget build(BuildContext context) {
    return AbodeShimmer(
      child: ListView.separated(
        physics: const NeverScrollableScrollPhysics(),
        shrinkWrap: true,
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        itemCount: count,
        separatorBuilder: (_, __) => const SizedBox(height: 10),
        itemBuilder: (_, __) => _IncidentCardSkeleton(),
      ),
    );
  }
}

class _IncidentCardSkeleton extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(borderRadius: BorderRadius.circular(14)),
    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      ShimmerBox(width: 4, height: 70, radius: 4),
      const SizedBox(width: 12),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          ShimmerBox(width: 60, height: 20, radius: 20),
          const Spacer(),
          ShimmerBox(width: 40, height: 12),
        ]),
        const SizedBox(height: 8),
        ShimmerBox(height: 14),
        const SizedBox(height: 5),
        ShimmerBox(width: 180, height: 12),
        const SizedBox(height: 12),
        Row(children: [
          ShimmerBox(width: 80, height: 30, radius: 8),
          const SizedBox(width: 8),
          ShimmerBox(width: 80, height: 30, radius: 8),
        ]),
      ])),
    ]),
  );
}

/// Compliance cert list skeleton
class SkeletonCertList extends StatelessWidget {
  final int count;
  const SkeletonCertList({super.key, this.count = 4});

  @override
  Widget build(BuildContext context) {
    return AbodeShimmer(
      child: ListView.separated(
        physics: const NeverScrollableScrollPhysics(),
        shrinkWrap: true,
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        itemCount: count,
        separatorBuilder: (_, __) => const SizedBox(height: 10),
        itemBuilder: (_, __) => _CertCardSkeleton(),
      ),
    );
  }
}

class _CertCardSkeleton extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(borderRadius: BorderRadius.circular(14)),
    child: Row(children: [
      ShimmerBox(width: 4, height: 52, radius: 4),
      const SizedBox(width: 12),
      ShimmerBox(width: 40, height: 40, radius: 10),
      const SizedBox(width: 12),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        ShimmerBox(width: 120, height: 14),
        const SizedBox(height: 6),
        ShimmerBox(width: 160, height: 12),
      ])),
      ShimmerBox(width: 70, height: 24, radius: 20),
    ]),
  );
}

/// Messages list skeleton
class SkeletonMessageList extends StatelessWidget {
  final int count;
  const SkeletonMessageList({super.key, this.count = 5});

  @override
  Widget build(BuildContext context) {
    return AbodeShimmer(
      child: ListView.separated(
        physics: const NeverScrollableScrollPhysics(),
        shrinkWrap: true,
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        itemCount: count,
        separatorBuilder: (_, __) => Padding(
          padding: const EdgeInsets.only(left: 72),
          child: ShimmerBox(height: 0.5, radius: 0),
        ),
        itemBuilder: (_, i) => _MessageRowSkeleton(alignRight: i.isEven),
      ),
    );
  }
}

class _MessageRowSkeleton extends StatelessWidget {
  final bool alignRight;
  const _MessageRowSkeleton({required this.alignRight});

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 16),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (!alignRight) ...[
          ShimmerBox(width: 36, height: 36, radius: 18),
          const SizedBox(width: 10),
        ],
        Expanded(child: Column(
          crossAxisAlignment: alignRight ? CrossAxisAlignment.end : CrossAxisAlignment.start,
          children: [
            ShimmerBox(width: alignRight ? 160 : 200, height: 14, radius: 12),
            const SizedBox(height: 5),
            ShimmerBox(width: alignRight ? 100 : 140, height: 14, radius: 12),
          ],
        )),
        if (alignRight) ...[
          const SizedBox(width: 10),
          ShimmerBox(width: 36, height: 36, radius: 18),
        ],
      ],
    ),
  );
}

/// Generic list row skeleton (rent reviews, section 8, pet requests)
class SkeletonGenericList extends StatelessWidget {
  final int count;
  const SkeletonGenericList({super.key, this.count = 4});

  @override
  Widget build(BuildContext context) {
    return AbodeShimmer(
      child: ListView.separated(
        physics: const NeverScrollableScrollPhysics(),
        shrinkWrap: true,
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        itemCount: count,
        separatorBuilder: (_, __) => const SizedBox(height: 10),
        itemBuilder: (_, __) => Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(borderRadius: BorderRadius.circular(14)),
          child: Row(children: [
            ShimmerBox(width: 40, height: 40, radius: 10),
            const SizedBox(width: 12),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              ShimmerBox(width: 160, height: 14),
              const SizedBox(height: 6),
              ShimmerBox(width: 100, height: 12),
            ])),
            ShimmerBox(width: 60, height: 24, radius: 20),
          ]),
        ),
      ),
    );
  }
}
