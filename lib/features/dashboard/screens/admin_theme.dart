import 'package:flutter/material.dart';

/// Fixed dark palette used across all admin screens.
/// Not theme-aware by design — admin always looks like a fintech tool.
abstract final class AP {
  static const bg      = Color(0xFF0B0B0D);
  static const surface = Color(0xFF131316);
  static const card    = Color(0xFF1C1C22);
  static const el      = Color(0xFF26262F); // elevated / divider
  static const text    = Color(0xFFFFFFFF);
  static const sub     = Color(0xFF8A8A9B);
  static const muted   = Color(0xFF4A4A58);
  static const accent  = Color(0xFFFF6B2B); // admin orange
  static const green   = Color(0xFF00D68F);
  static const red     = Color(0xFFFF4757);
  static const blue    = Color(0xFF5B6CF9);
  static const amber   = Color(0xFFFFB800);

  static const cardBorder = Color(0xFF22222B);

  /// Subtle orange gradient for hero elements.
  static const heroGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF1F1008), Color(0xFF0B0B0D)],
  );

  static ThemeData appBarTheme(BuildContext context) => Theme.of(context).copyWith(
    colorScheme: const ColorScheme.dark(surface: AP.surface),
    appBarTheme: const AppBarTheme(
      backgroundColor: AP.surface,
      foregroundColor: AP.text,
      elevation: 0,
      titleTextStyle: TextStyle(
        color: AP.text, fontSize: 17, fontWeight: FontWeight.w700),
      iconTheme: IconThemeData(color: AP.sub),
    ),
  );
}

/// Constrains admin screen content to 700px max-width, centred, on desktop.
class AdminConstraint extends StatelessWidget {
  final Widget child;
  const AdminConstraint({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    final w = MediaQuery.of(context).size.width;
    if (w <= 700) return child;
    final hp = (w - 700) / 2;
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: hp),
      child: child,
    );
  }
}
