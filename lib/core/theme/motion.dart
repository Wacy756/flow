import 'package:flutter/material.dart';

/// Abode motion system — four named durations, three easings.
///
/// Rules of use:
/// - Entrances: fade + 8–12px slide with [enter]; exits fade-only at ~60% of
///   the entrance duration.
/// - [spring] is reserved for money and compliance success moments — scarcity
///   is what makes it read as meaningful.
/// - Never animate a parent and its children simultaneously.
/// - List staggers: 40ms per item, capped at 6 items.
/// - All durations must pass through [AbodeMotion.of] so reduced-motion users
///   (MediaQuery.disableAnimations) get instant transitions.
abstract final class AbodeMotion {
  /// Hover, press, toggles — feedback that must feel instant.
  static const swift = Duration(milliseconds: 120);

  /// State changes, tab content cross-fades, chips, selection.
  static const standard = Duration(milliseconds: 200);

  /// Sheets, dialogs, route fades, list entrances.
  static const deliberate = Duration(milliseconds: 320);

  /// Once-per-session ceremonies: splash, first rent collected,
  /// mandate activated. Use sparingly.
  static const landmark = Duration(milliseconds: 600);

  /// Things arriving on screen.
  static const Curve enter = Curves.easeOutCubic;

  /// In-place changes (colour, size, position morphs).
  static const Curve morph = Curves.easeInOut;

  /// Success + money moments ONLY. Clamped overshoot — confident, not bouncy.
  static const Curve spring = Curves.easeOutBack;

  /// Per-item list stagger. Cap the staggered count at [staggerCap].
  static const stagger = Duration(milliseconds: 40);
  static const staggerCap = 6;

  /// Resolve a duration against the user's reduced-motion preference.
  /// Returns [Duration.zero] when animations are disabled system-wide.
  static Duration of(BuildContext context, Duration duration) =>
      MediaQuery.maybeDisableAnimationsOf(context) == true
          ? Duration.zero
          : duration;
}
