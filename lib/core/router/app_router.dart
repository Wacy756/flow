import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:sentry_flutter/sentry_flutter.dart';

import '../../features/auth/screens/auth_screen.dart';
import '../../features/dashboard/screens/dashboard_screen.dart';
import '../../features/marketing/screens/landing_screen.dart';
import '../../features/marketing/screens/landlords_screen.dart';
import '../../features/marketing/screens/tenants_screen.dart';
import '../../features/marketing/screens/contractors_screen.dart';
import '../../features/marketing/screens/agents_screen.dart';
import '../../features/marketing/screens/pricing_screen.dart';
import '../../features/inspect/screens/inspect_screen.dart';
import '../../features/settings/screens/settings_screen.dart';
import '../../features/splash/splash_screen.dart';
import '../../features/splash/mobile_welcome_screen.dart';
import '../../features/dashboard/screens/dd_redirect_screen.dart';
import '../supabase/supabase_client.dart';

part 'app_router.g.dart';

// ---------------------------------------------------------------------------
// Route names
// ---------------------------------------------------------------------------
class AppRoutes {
  static const String splash      = '/splash';
  static const String welcome     = '/welcome';
  static const String landing     = '/';
  static const String auth        = '/auth';
  static const String dashboard   = '/dashboard';
  static const String settings    = '/settings';
  static const String landlords   = '/landlords';
  static const String tenants     = '/tenants';
  static const String contractors = '/contractors';
  static const String agents      = '/agents';
  static const String pricing     = '/pricing';
  static const String inspect     = '/inspect/:token';
  static const String ddComplete  = '/dd-complete';
  static const String ddCancel    = '/dd-cancel';
}

// ---------------------------------------------------------------------------
// Page builder helpers
// ---------------------------------------------------------------------------
Page<void> _noTransitionPage(Widget child) =>
    NoTransitionPage<void>(child: child);

Page<void> _fadePage(LocalKey key, Widget child, {Duration duration = const Duration(milliseconds: 250)}) =>
    CustomTransitionPage<void>(
      key: key,
      child: child,
      transitionDuration: duration,
      reverseTransitionDuration: const Duration(milliseconds: 200),
      transitionsBuilder: (context, animation, secondaryAnimation, child) {
        return FadeTransition(
          opacity: CurvedAnimation(parent: animation, curve: Curves.easeOut),
          child: child,
        );
      },
    );

/// Right-to-left slide used for the sign-up flow.
Page<void> _slidePage(LocalKey key, Widget child) =>
    CustomTransitionPage<void>(
      key: key,
      child: child,
      transitionDuration: const Duration(milliseconds: 380),
      reverseTransitionDuration: const Duration(milliseconds: 300),
      transitionsBuilder: (context, animation, secondaryAnimation, child) {
        return SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(1, 0),
            end: Offset.zero,
          ).animate(CurvedAnimation(
            parent: animation,
            curve: Curves.easeOutCubic,
          )),
          child: child,
        );
      },
    );

// ---------------------------------------------------------------------------
// Router provider
// ---------------------------------------------------------------------------
@riverpod
GoRouter appRouter(Ref ref) {
  return GoRouter(
    observers: [SentryNavigatorObserver()],
    initialLocation: kIsWeb ? AppRoutes.landing : AppRoutes.splash,
    redirect: (context, state) {
      final session = supabase.auth.currentSession;
      final isAuthed = session != null;
      final loc = state.matchedLocation;

      // Splash handles its own auth check and navigates — don't intercept it
      if (loc == AppRoutes.splash) return null;

      const publicRoutes = {
        AppRoutes.landing,
        AppRoutes.welcome,
        AppRoutes.auth,
        AppRoutes.landlords,
        AppRoutes.tenants,
        AppRoutes.contractors,
        AppRoutes.agents,
        AppRoutes.pricing,
        AppRoutes.ddComplete,
        AppRoutes.ddCancel,
      };
      final isPublic = publicRoutes.contains(loc) || loc.startsWith('/inspect/');

      // Unknown locations fall through to the 404 screen instead of
      // bouncing unauthenticated visitors to the sign-in page.
      const knownRoutes = {
        AppRoutes.splash,
        AppRoutes.dashboard,
        AppRoutes.settings,
        ...publicRoutes,
      };
      final isKnown = knownRoutes.contains(loc) || loc.startsWith('/inspect/');
      if (!isKnown) return null;

      if (!isAuthed && !isPublic) return AppRoutes.auth;
      if (isAuthed && (loc == AppRoutes.auth || loc == AppRoutes.landing || loc == AppRoutes.welcome)) {
        return AppRoutes.dashboard;
      }
      return null;
    },
    routes: [
      GoRoute(
        path: AppRoutes.splash,
        pageBuilder: (context, state) =>
            _noTransitionPage(const SplashScreen()),
      ),
      GoRoute(
        path: AppRoutes.welcome,
        // 480ms crossfade — long enough for the Hero logo to fly into position
        pageBuilder: (context, state) => _fadePage(
          state.pageKey,
          const MobileWelcomeScreen(),
          duration: const Duration(milliseconds: 480),
        ),
      ),
      GoRoute(
        path: AppRoutes.landing,
        pageBuilder: (context, state) =>
            _noTransitionPage(const LandingScreen()),
      ),
      GoRoute(
        path: AppRoutes.auth,
        pageBuilder: (context, state) {
          final role = state.uri.queryParameters['role'];
          final mode = state.uri.queryParameters['mode'] ?? 'signup';
          final screen = AuthScreen(initialRole: role, initialMode: mode);
          return _slidePage(state.pageKey, screen);
        },
      ),
      GoRoute(
        path: AppRoutes.dashboard,
        pageBuilder: (context, state) =>
            _fadePage(state.pageKey, const DashboardScreen()),
      ),
      GoRoute(
        path: AppRoutes.settings,
        pageBuilder: (context, state) =>
            _noTransitionPage(const SettingsScreen()),
      ),
      GoRoute(
        path: AppRoutes.landlords,
        pageBuilder: (context, state) =>
            _noTransitionPage(const LandlordsScreen()),
      ),
      GoRoute(
        path: AppRoutes.tenants,
        pageBuilder: (context, state) =>
            _noTransitionPage(const TenantsScreen()),
      ),
      GoRoute(
        path: AppRoutes.contractors,
        pageBuilder: (context, state) =>
            _noTransitionPage(const ContractorsScreen()),
      ),
      GoRoute(
        path: AppRoutes.agents,
        pageBuilder: (context, state) =>
            _noTransitionPage(const AgentsScreen()),
      ),
      GoRoute(
        path: AppRoutes.pricing,
        pageBuilder: (context, state) =>
            _noTransitionPage(const PricingScreen()),
      ),
      GoRoute(
        path: AppRoutes.inspect,
        pageBuilder: (context, state) {
          final token = state.pathParameters['token'] ?? '';
          return _noTransitionPage(InspectScreen(token: token));
        },
      ),
      GoRoute(
        path: AppRoutes.ddComplete,
        pageBuilder: (context, state) {
          final tenancyId = state.uri.queryParameters['tenancy'];
          return _fadePage(
            state.pageKey,
            DdRedirectScreen(success: true, tenancyId: tenancyId),
          );
        },
      ),
      GoRoute(
        path: AppRoutes.ddCancel,
        pageBuilder: (context, state) {
          final tenancyId = state.uri.queryParameters['tenancy'];
          return _fadePage(
            state.pageKey,
            DdRedirectScreen(success: false, tenancyId: tenancyId),
          );
        },
      ),
    ],
    errorBuilder: (context, state) => const _NotFoundScreen(),
  );
}

// ---------------------------------------------------------------------------
// 404
// ---------------------------------------------------------------------------
class _NotFoundScreen extends StatelessWidget {
  const _NotFoundScreen();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final onSurface = theme.colorScheme.onSurface;
    final isAuthed = supabase.auth.currentSession != null;

    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('404',
                  style: TextStyle(
                      fontSize: 56,
                      fontWeight: FontWeight.w200,
                      letterSpacing: -2,
                      color: onSurface.withValues(alpha: 0.35))),
              const SizedBox(height: 12),
              Text('This page doesn’t exist',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.4,
                      color: onSurface)),
              const SizedBox(height: 8),
              Text(
                'The link may be old, or the address was mistyped.',
                textAlign: TextAlign.center,
                style: TextStyle(
                    fontSize: 14,
                    height: 1.5,
                    color: onSurface.withValues(alpha: 0.6)),
              ),
              const SizedBox(height: 28),
              FilledButton(
                onPressed: () => context.go(
                    isAuthed ? AppRoutes.dashboard : AppRoutes.landing),
                style: FilledButton.styleFrom(
                  minimumSize: const Size(220, 52),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
                child: Text(isAuthed ? 'Back to your dashboard' : 'Back to home'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
