import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Holds the active [ThemeMode] for the whole app.
///
/// Defaults to [ThemeMode.system] and persists the user's explicit choice, so
/// the app respects the OS preference on first run and remembers any override.
/// Toggle via `ref.read(themeModeProvider.notifier).toggle()`.
final themeModeProvider = StateNotifierProvider<_ThemeModeNotifier, ThemeMode>(
    (_) => _ThemeModeNotifier());

class _ThemeModeNotifier extends StateNotifier<ThemeMode> {
  static const _prefsKey = 'abode.themeMode';

  _ThemeModeNotifier() : super(ThemeMode.system) {
    _restore();
  }

  Future<void> _restore() async {
    final prefs = await SharedPreferences.getInstance();
    switch (prefs.getString(_prefsKey)) {
      case 'dark':
        state = ThemeMode.dark;
      case 'light':
        state = ThemeMode.light;
      case 'system':
        state = ThemeMode.system;
      default:
        break; // no saved choice — stay on system
    }
  }

  Future<void> _persist() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefsKey, switch (state) {
      ThemeMode.dark => 'dark',
      ThemeMode.light => 'light',
      ThemeMode.system => 'system',
    });
  }

  void setDark() {
    state = ThemeMode.dark;
    _persist();
  }

  void setLight() {
    state = ThemeMode.light;
    _persist();
  }

  void setSystem() {
    state = ThemeMode.system;
    _persist();
  }

  /// Toggles between explicit dark and light. A `system` state resolves to
  /// whichever theme is currently active before flipping.
  void toggle() {
    final resolvedDark = state == ThemeMode.dark ||
        (state == ThemeMode.system &&
            WidgetsBinding.instance.platformDispatcher.platformBrightness ==
                Brightness.dark);
    state = resolvedDark ? ThemeMode.light : ThemeMode.dark;
    _persist();
  }

  bool get isDark => state == ThemeMode.dark;
}
