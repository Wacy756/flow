import '../supabase/supabase_client.dart';

// Referencing requests are recorded here and fulfilled server-side.
//
// SECURITY NOTE: this service used to call the Homeppl API directly from the
// client with an API key compiled into the binary (String.fromEnvironment).
// Any key shipped that way can be extracted from the APK/IPA/web build, so the
// direct client call was removed. Live referencing must go through the
// `start-referencing` Supabase edge function, which holds the provider key in
// server-side secrets and verifies that the caller is the tenancy's landlord,
// a linked agent, or an admin.
class HomepplService {
  static Future<HomepplRequestResult> requestReferencing({
    required String tenancyId,
    required String tenantEmail,
    required String tenantFullName,
    required double monthlyRent,
    required String propertyAddress,
  }) async {
    final requestedBy = supabase.auth.currentUser?.id;

    // Always record the request in referencing_requests (audit log / manual fallback).
    await supabase.from('referencing_requests').insert({
      'tenancy_id':    tenancyId,
      if (requestedBy != null) 'requested_by': requestedBy,
      'status':        'pending',
      'notes':         'Requested for $tenantEmail via Abode',
    });

    await supabase.from('tenancies').update({
      'referencing_status':       'in_progress',
      'referencing_requested_at': DateTime.now().toIso8601String(),
    }).eq('id', tenancyId);

    return HomepplRequestResult.success('manual-pending');
  }
}

class HomepplRequestResult {
  final bool ok;
  final String? applicationId;
  final String? errorMessage;

  const HomepplRequestResult._({required this.ok, this.applicationId, this.errorMessage});

  factory HomepplRequestResult.success(String applicationId) =>
      HomepplRequestResult._(ok: true, applicationId: applicationId);

  factory HomepplRequestResult.error(String message) =>
      HomepplRequestResult._(ok: false, errorMessage: message);
}
