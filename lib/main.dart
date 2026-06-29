import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_stripe/flutter_stripe.dart';
import 'package:sentry_flutter/sentry_flutter.dart';

import 'core/router/app_router.dart';
import 'core/router/url_strategy.dart';
import 'package:flow_app/core/supabase/supabase_client.dart';
import 'core/theme/app_theme.dart';
import 'core/theme/theme_provider.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  configureUrlStrategy();
  await dotenv.load(fileName: '.env');

  try {
    final stripeKey = dotenv.env['STRIPE_PUBLISHABLE_KEY'] ?? '';
    if (stripeKey.isNotEmpty) {
      Stripe.publishableKey = stripeKey;
      if (!kIsWeb) await Stripe.instance.applySettings();
    }
  } catch (_) {}

  await SupabaseService.initialize();

  // Capture Flutter framework errors (widget build failures, etc.)
  FlutterError.onError = (details) {
    Sentry.captureException(details.exception, stackTrace: details.stack);
  };

  // Capture async errors not caught by the Flutter framework
  PlatformDispatcher.instance.onError = (error, stack) {
    Sentry.captureException(error, stackTrace: stack);
    return true;
  };

  await SentryFlutter.init(
    (options) {
      options.dsn         = dotenv.env['SENTRY_DSN'] ?? '';
      options.environment = kReleaseMode ? 'production' : 'development';
      // 100% trace sampling until the first real users are in — drop to 0.2 at scale
      options.tracesSampleRate = kReleaseMode ? 1.0 : 0.0;
      options.debug       = !kReleaseMode;
    },
    // appRunner inside init so Sentry catches startup crashes too
    appRunner: () => runApp(
      SentryWidget(
        child: const ProviderScope(child: AbodeApp()),
      ),
    ),
  );
}

class AbodeApp extends ConsumerWidget {
  const AbodeApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themeModeProvider);
    final router = ref.watch(appRouterProvider);

    return MaterialApp.router(
      title: 'Abode',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: themeMode,
      routerConfig: router,
    );
  }
}
