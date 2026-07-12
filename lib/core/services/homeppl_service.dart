import 'dart:convert';
import 'package:http/http.dart' as http;
import '../supabase/supabase_client.dart';

// Homeppl API base URL — swap to production when live
// Sandbox: https://sandbox.homeppl.com/api/v1
// Production: https://api.homeppl.com/v1
const _kBaseUrl = 'https://sandbox.homeppl.com/api/v1';

// Set via environment / build config — replace with your actual key once onboarded
const _kApiKey = String.fromEnvironment('HOMEPPL_API_KEY', defaultValue: '');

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

    // If Homeppl is not yet configured, mark tenancy as in_progress and return
    // success — an agent will follow up manually until the integration goes live.
    if (_kApiKey.isEmpty) {
      await supabase.from('tenancies').update({
        'referencing_status':       'in_progress',
        'referencing_requested_at': DateTime.now().toIso8601String(),
      }).eq('id', tenancyId);

      return HomepplRequestResult.success('manual-pending');
    }

    // Homeppl API is configured — call it.
    final response = await http.post(
      Uri.parse('$_kBaseUrl/applications'),
      headers: {
        'Authorization': 'Bearer $_kApiKey',
        'Content-Type': 'application/json',
        'Accept': 'application/json',
      },
      body: jsonEncode({
        'applicant': {
          'email': tenantEmail,
          'full_name': tenantFullName,
        },
        'tenancy': {
          'monthly_rent': monthlyRent.toInt(),
          'address': propertyAddress,
        },
        'webhook_url': '${const String.fromEnvironment('SUPABASE_URL')}/functions/v1/homeppl-webhook',
        'reference': tenancyId,
      }),
    );

    if (response.statusCode == 201 || response.statusCode == 200) {
      final body = jsonDecode(response.body) as Map<String, dynamic>;
      final applicationId = body['application_id'] as String?;
      if (applicationId == null) {
        return HomepplRequestResult.error('No application_id in Homeppl response');
      }

      await supabase.from('tenancies').update({
        'homeppl_application_id':   applicationId,
        'referencing_status':       'in_progress',
        'referencing_requested_at': DateTime.now().toIso8601String(),
      }).eq('id', tenancyId);

      // Update the referencing_request record with the Homeppl ID.
      await supabase.from('referencing_requests')
          .update({'status': 'submitted', 'notes': 'Homeppl ref: $applicationId'})
          .eq('tenancy_id', tenancyId)
          .eq('status', 'pending');

      return HomepplRequestResult.success(applicationId);
    }

    return HomepplRequestResult.error(
      'Homeppl error ${response.statusCode}: ${response.body}',
    );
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
