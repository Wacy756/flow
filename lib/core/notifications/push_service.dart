import 'dart:developer' as dev;

// ─── Push notifications — stub until Firebase is configured ──────────────────
//
// Setup checklist (do once, then uncomment the full implementation below):
//
// 1. Create Firebase project: console.firebase.google.com
// 2. Add Android app (package: uk.co.flowsapp.flow_app)
//    → download google-services.json → android/app/
// 3. Add iOS app → download GoogleService-Info.plist → ios/Runner/
// 4. Add APNs Auth Key: Firebase Console → Project Settings → Cloud Messaging
//    (requires Apple Developer account — Settings → Certificates → Keys → +)
// 5. Run: dart pub global activate flutterfire_cli && flutterfire configure
//    This generates lib/firebase_options.dart
// 6. In pubspec.yaml re-enable:
//      firebase_core, firebase_messaging, flutter_local_notifications
// 7. Replace this stub with the full implementation (kept in git history)
// 8. In main.dart add:
//      await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
//      await PushService.init();

/// Deep-link targets set when app is opened from a notification.
class PushDeepLink {
  PushDeepLink._();
  static String? incidentId;
  static String? tenancyId;
}

class PushService {
  PushService._();

  /// No-op until Firebase is configured.
  static Future<void> init() async {
    dev.log('[Push] Firebase not yet configured — push notifications disabled');
  }

  /// No-op until Firebase is configured.
  static Future<void> removeToken() async {}
}
