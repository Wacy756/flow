import 'package:flutter/foundation.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:purchases_flutter/purchases_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:flow_app/core/supabase/supabase_client.dart';

const _entitlementEssential = 'essential';
const _entitlementPro = 'Abode Pro';

const _offeringEssentialMonthly = 'essential_monthly';
const _offeringProMonthly = 'pro_monthly';

Future<void> initRevenueCat(String userId) async {
  final apiKey = dotenv.env['REVENUECAT_API_KEY'] ?? '';
  if (apiKey.isEmpty) return;

  await Purchases.setLogLevel(kDebugMode ? LogLevel.debug : LogLevel.error);
  await Purchases.configure(PurchasesConfiguration(apiKey)..appUserID = userId);
}

/// Returns the current plan string ('free' | 'essential' | 'pro')
/// by reading RevenueCat entitlements.
Future<String> getActivePlan() async {
  try {
    final info = await Purchases.getCustomerInfo();
    if (info.entitlements.active.containsKey(_entitlementPro)) return 'pro';
    if (info.entitlements.active.containsKey(_entitlementEssential)) return 'essential';
    return 'free';
  } catch (_) {
    return 'free';
  }
}

/// Purchase a plan. Returns the resulting plan string on success,
/// throws [PurchasesErrorCode] on failure.
Future<String> purchasePlan(String planId) async {
  final offerings = await Purchases.getOfferings();
  final identifier = planId == 'essential'
      ? _offeringEssentialMonthly
      : _offeringProMonthly;

  final offering = offerings.getOffering(identifier) ?? offerings.current;
  if (offering == null) throw Exception('No offering available');

  final package = offering.monthly ??
      offering.availablePackages.firstOrNull;
  if (package == null) throw Exception('No package available');

  final result = await Purchases.purchase(PurchaseParams.package(package));
  final info = result.customerInfo;

  // Sync to Supabase so the rest of the app can read it immediately
  final plan = info.entitlements.active.containsKey(_entitlementPro)
      ? 'pro'
      : info.entitlements.active.containsKey(_entitlementEssential)
          ? 'essential'
          : 'free';

  await _syncPlanToSupabase(plan);
  return plan;
}

/// Direct user to platform subscription management for downgrade / cancel.
/// RevenueCat does not allow programmatic cancellation — users must manage
/// subscriptions through the App Store or Play Store.
Future<void> openSubscriptionManagement() async {
  // iOS: opens App Store subscription management
  // Android: opens Play Store subscription management
  const iosUrl = 'itms-apps://apps.apple.com/account/subscriptions';
  const androidUrl =
      'https://play.google.com/store/account/subscriptions?sku=&package=com.abode.app';
  final uri = Uri.parse(
    defaultTargetPlatform == TargetPlatform.iOS ? iosUrl : androidUrl,
  );
  if (await canLaunchUrl(uri)) await launchUrl(uri);
}

Future<void> _syncPlanToSupabase(String plan) async {
  final user = supabase.auth.currentUser;
  if (user == null) return;
  await supabase
      .from('profiles')
      .update({'selected_plan': plan})
      .eq('id', user.id);
}
