import 'package:flutter/material.dart';

/// The Abode logo — flat green rounded square with two wave arcs.
/// Matches the original _LogoPainter in landing_screen.dart exactly.
class AbodeLogo extends StatelessWidget {
  final double size;

  const AbodeLogo({super.key, this.size = 28});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: const Color(0xFF22C55E),
        borderRadius: BorderRadius.circular(size * 0.28),
      ),
      child: CustomPaint(
        painter: _AbodeWavePainter(size: size),
      ),
    );
  }
}

// Keep FlowLogo as a backward-compat alias
typedef FlowLogo = AbodeLogo;

class _AbodeWavePainter extends CustomPainter {
  final double size;
  const _AbodeWavePainter({required this.size});

  @override
  void paint(Canvas canvas, Size canvasSize) {
    final f = size / 48.0;

    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = size * 0.055
      ..strokeCap = StrokeCap.round;

    // Wave 1 — full white
    stroke.color = Colors.white.withValues(alpha: 1.0);
    canvas.drawPath(
      Path()
        ..moveTo(14 * f, 24 * f)
        ..cubicTo(14 * f, 24 * f, 24 * f, 18 * f, 34 * f, 24 * f),
      stroke,
    );

    // Wave 2 — 45% white
    stroke.color = Colors.white.withValues(alpha: 0.45);
    canvas.drawPath(
      Path()
        ..moveTo(14 * f, 31 * f)
        ..cubicTo(14 * f, 31 * f, 24 * f, 25 * f, 34 * f, 31 * f),
      stroke,
    );
  }

  @override
  bool shouldRepaint(_AbodeWavePainter old) => old.size != size;
}
