import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/supabase/supabase_client.dart';
import '../models/payment_state.dart';
import 'dashboard_providers.dart';

part 'contractor_providers.g.dart';

// ─── Job Report model ─────────────────────────────────────────────────────────

class JobReport {
  final String id;
  final String jobId;
  final String contractorId;
  final String reportText;
  final List<String> photoUrls;
  final DateTime submittedAt;
  final bool? landlordApproved;
  final DateTime? reviewedAt;
  final String? disputeReason;
  final String payoutStatus;

  const JobReport({
    required this.id,
    required this.jobId,
    required this.contractorId,
    required this.reportText,
    required this.photoUrls,
    required this.submittedAt,
    this.landlordApproved,
    this.reviewedAt,
    this.disputeReason,
    required this.payoutStatus,
  });

  factory JobReport.fromJson(Map<String, dynamic> json) {
    final photos = json['photo_urls'];
    return JobReport(
      id: json['id'] as String,
      jobId: json['job_id'] as String,
      contractorId: json['contractor_id'] as String,
      reportText: json['report_text'] as String? ?? '',
      photoUrls: photos is List ? photos.map((e) => e.toString()).toList() : [],
      submittedAt: DateTime.tryParse(json['submitted_at'] as String? ?? '') ?? DateTime.now(),
      landlordApproved: json['landlord_approved'] as bool?,
      reviewedAt: json['reviewed_at'] == null
          ? null
          : DateTime.tryParse(json['reviewed_at'] as String),
      disputeReason: json['dispute_reason'] as String?,
      payoutStatus: json['payout_status'] as String? ?? 'pending',
    );
  }
}

// ─── Contractor Rating model ──────────────────────────────────────────────────

class ContractorRating {
  final String id;
  final String contractorId;
  final String jobId;
  final String landlordId;
  final int stars;
  final String? comment;
  final DateTime createdAt;

  const ContractorRating({
    required this.id,
    required this.contractorId,
    required this.jobId,
    required this.landlordId,
    required this.stars,
    this.comment,
    required this.createdAt,
  });

  factory ContractorRating.fromJson(Map<String, dynamic> json) => ContractorRating(
    id: json['id'] as String,
    contractorId: json['contractor_id'] as String,
    jobId: json['job_id'] as String,
    landlordId: json['landlord_id'] as String,
    stars: json['stars'] as int,
    comment: json['comment'] as String?,
    createdAt: DateTime.tryParse(json['created_at'] as String? ?? '') ?? DateTime.now(),
  );
}

// ─── Providers ────────────────────────────────────────────────────────────────

@riverpod
Future<List<JobReport>> contractorJobReports(Ref ref, String jobId) async {
  final rows = await supabase
      .from('job_reports')
      .select()
      .eq('job_id', jobId)
      .order('submitted_at', ascending: false);
  return (rows as List)
      .map((r) => JobReport.fromJson(Map<String, dynamic>.from(r as Map)))
      .toList();
}

@riverpod
Future<List<ContractorRating>> contractorRatings(Ref ref) async {
  final user = supabase.auth.currentUser;
  if (user == null) return [];
  final rows = await supabase
      .from('contractor_ratings')
      .select()
      .eq('contractor_id', user.id)
      .order('created_at', ascending: false);
  return (rows as List)
      .map((r) => ContractorRating.fromJson(Map<String, dynamic>.from(r as Map)))
      .toList();
}

@riverpod
Future<bool> contractorTermsAccepted(Ref ref) async {
  final user = supabase.auth.currentUser;
  if (user == null) return false;
  final row = await supabase
      .from('profiles')
      .select('contractor_terms_accepted_at')
      .eq('id', user.id)
      .maybeSingle();
  return row?['contractor_terms_accepted_at'] != null;
}

// ─── Submit Job Report notifier ───────────────────────────────────────────────

@riverpod
class SubmitJobReport extends _$SubmitJobReport {
  @override
  AsyncValue<void> build() => const AsyncData(null);

  Future<bool> submit({
    required String jobId,
    required String reportText,
    required List<String> photoUrls,
  }) async {
    state = const AsyncLoading();
    try {
      final user = supabase.auth.currentUser;
      if (user == null) throw Exception('Not authenticated');

      // Insert the report record
      await supabase.from('job_reports').insert({
        'job_id': jobId,
        'contractor_id': user.id,
        'report_text': reportText,
        'photo_urls': photoUrls,
        'payout_status': 'pending',
      });

      // Advance the incident to work_submitted status
      await supabase.from('incidents').update({
        'status': 'work_submitted',
        'contractor_submitted_at': DateTime.now().toIso8601String(),
        'contractor_report_text': reportText,
        'contractor_report_photos': photoUrls,
        'is_contractor_completed': true,
      }).eq('id', jobId);

      // Fetch landlord_id via tenancy to send notification
      final incident = await supabase
          .from('incidents')
          .select('tenancy_id, title')
          .eq('id', jobId)
          .maybeSingle();

      if (incident?['tenancy_id'] != null) {
        final tenancy = await supabase
            .from('tenancies')
            .select('landlord_id')
            .eq('id', incident!['tenancy_id'] as String)
            .maybeSingle();
        final landlordId = tenancy?['landlord_id'] as String?;
        if (landlordId != null) {
          await supabase.from('notifications').insert({
            'user_id': landlordId,
            'type': 'work_submitted',
            'title': 'Work submitted for review',
            'body': 'Your contractor has submitted their work report. Please review and approve.',
            'data': {'incident_id': jobId},
          });
        }
      }

      state = const AsyncData(null);
      return true;
    } catch (e, st) {
      state = AsyncError(e, st);
      return false;
    }
  }
}

// ─── Accept Contractor Terms notifier ────────────────────────────────────────

@riverpod
class AcceptContractorTerms extends _$AcceptContractorTerms {
  @override
  AsyncValue<void> build() => const AsyncData(null);

  Future<void> accept() async {
    state = const AsyncLoading();
    try {
      final user = supabase.auth.currentUser;
      if (user == null) throw Exception('Not authenticated');
      await supabase.from('profiles').update({
        'contractor_terms_accepted_at': DateTime.now().toIso8601String(),
      }).eq('id', user.id);
      state = const AsyncData(null);
      ref.invalidate(contractorTermsAcceptedProvider);
    } catch (e, st) {
      state = AsyncError(e, st);
    }
  }
}

// ─── Landlord: review job report ─────────────────────────────────────────────

@riverpod
class ReviewJobReport extends _$ReviewJobReport {
  @override
  AsyncValue<void> build() => const AsyncData(null);

  /// Approve the work AND the amount. This does not pay anyone — Abode has no
  /// payment rail. The landlord settles with the contractor directly and then
  /// records it via MarkPayoutSettled below.
  Future<void> approve(String jobId, String reportId) async {
    state = const AsyncLoading();
    try {
      // 'released' is the DB's enum value for "approved for payment".
      await supabase.from('job_reports').update({
        'landlord_approved': true,
        'reviewed_at': DateTime.now().toIso8601String(),
        'payout_status': 'released',
      }).eq('id', reportId);

      await supabase.from('incidents').update({
        'landlord_approved': true,
        'landlord_reviewed_at': DateTime.now().toIso8601String(),
        'status': 'completed',
      }).eq('id', jobId);

      // Edge function sets payout_status, writes the payout_releases audit row
      // and sends the "Payment approved" notification. It deliberately does not
      // touch payment_status — no money has moved.
      await supabase.functions.invoke('release-payout', body: {'job_id': jobId});

      ref.invalidate(contractorJobsProvider);
      ref.invalidate(landlordIncidentsProvider);
      ref.invalidate(tenantIncidentsProvider);
      ref.invalidate(jobSettlementsProvider);

      state = const AsyncData(null);
    } catch (e, st) {
      state = AsyncError(e, st);
    }
  }

  Future<void> dispute(String jobId, String reportId, String reason) async {
    state = const AsyncLoading();
    try {
      await supabase.from('job_reports').update({
        'landlord_approved': false,
        'reviewed_at': DateTime.now().toIso8601String(),
        'dispute_reason': reason,
        'payout_status': 'withheld',
      }).eq('id', reportId);

      await supabase.from('incidents').update({
        'landlord_approved': false,
        'landlord_reviewed_at': DateTime.now().toIso8601String(),
        'status': 'disputed',
        'dispute_reason': reason,
        'dispute_raised_at': DateTime.now().toIso8601String(),
        'payout_status': 'withheld',
      }).eq('id', jobId);

      state = const AsyncData(null);
    } catch (e, st) {
      state = AsyncError(e, st);
    }
  }
}

// ─── Payment settlement ───────────────────────────────────────────────────────
//
// Abode moves no money. `release-payout` only records that the landlord
// approved an amount; these providers cover the part where the landlord tells
// us they actually paid, so the contractor sees a method and a date instead of
// a bare "Paid".

/// Settlement records keyed by job id.
///
/// Deliberately takes no arguments. A `List<String>` family parameter would
/// break Riverpod caching — Dart lists compare by identity, so every rebuild
/// would create a fresh provider and refetch in a loop. RLS on payout_releases
/// already limits these rows to jobs the caller is a party to, so fetching
/// "mine" and indexing by job is both cheaper and correct.
@riverpod
Future<Map<String, JobSettlement>> jobSettlements(Ref ref) async {
  final user = supabase.auth.currentUser;
  if (user == null) return {};

  final rows = await supabase
      .from('payout_releases')
      .select('job_id, amount, released_at, settled_at, '
              'settlement_method, settlement_reference')
      .order('released_at', ascending: false);

  final out = <String, JobSettlement>{};
  for (final r in (rows as List)) {
    final map = Map<String, dynamic>.from(r as Map);
    final jobId = map['job_id'] as String;
    // Ordered newest-first, so the first row per job wins.
    out.putIfAbsent(jobId, () => JobSettlement(
      jobId: jobId,
      amount: (map['amount'] as num?)?.toDouble(),
      // .toLocal(): see the comment on Incident.paymentConfirmedAt — every
      // payment date must be converted once, right after parsing, so nothing
      // downstream ever formats a UTC-flagged DateTime as if it were local.
      approvedAt: map['released_at'] == null
          ? null
          : DateTime.tryParse(map['released_at'] as String)?.toLocal(),
      settledAt: map['settled_at'] == null
          ? null
          : DateTime.tryParse(map['settled_at'] as String)?.toLocal(),
      method: map['settlement_method'] as String?,
      reference: map['settlement_reference'] as String?,
    ));
  }
  return out;
}

/// Landlord records that they have genuinely paid the contractor, off-platform.
@riverpod
class MarkPayoutSettled extends _$MarkPayoutSettled {
  @override
  AsyncValue<void> build() => const AsyncData(null);

  Future<bool> mark({
    required String jobId,
    required SettlementMethod method,
    String? reference,
    DateTime? settledAt,
  }) async {
    state = const AsyncLoading();
    try {
      await supabase.rpc('mark_payout_settled', params: {
        'p_job_id': jobId,
        'p_method': method.value,
        'p_reference': (reference?.trim().isEmpty ?? true) ? null : reference!.trim(),
        'p_settled_at': (settledAt ?? DateTime.now()).toUtc().toIso8601String(),
      });
      ref.invalidate(jobSettlementsProvider);
      ref.invalidate(landlordIncidentsProvider);
      ref.invalidate(contractorJobsProvider);
      state = const AsyncData(null);
      return true;
    } catch (e, st) {
      state = AsyncError(e, st);
      return false;
    }
  }
}

// ─── Contractor Certification model ──────────────────────────────────────────

class ContractorCertification {
  final String id;
  final String contractorId;
  final String certType;
  final String certNumber;
  final String? documentUrl;
  final DateTime? expiryDate;
  final String status; // pending | verified | rejected | expired
  final String? adminNotes;
  final DateTime submittedAt;
  final DateTime? verifiedAt;

  const ContractorCertification({
    required this.id,
    required this.contractorId,
    required this.certType,
    required this.certNumber,
    this.documentUrl,
    this.expiryDate,
    required this.status,
    this.adminNotes,
    required this.submittedAt,
    this.verifiedAt,
  });

  factory ContractorCertification.fromJson(Map<String, dynamic> json) =>
      ContractorCertification(
        id: json['id'] as String,
        contractorId: json['contractor_id'] as String,
        certType: json['cert_type'] as String,
        certNumber: json['cert_number'] as String,
        documentUrl: json['document_url'] as String?,
        expiryDate: json['expiry_date'] == null
            ? null
            : DateTime.tryParse(json['expiry_date'] as String),
        status: json['status'] as String? ?? 'pending',
        adminNotes: json['admin_notes'] as String?,
        submittedAt: DateTime.tryParse(json['submitted_at'] as String? ?? '') ?? DateTime.now(),
        verifiedAt: json['verified_at'] == null
            ? null
            : DateTime.tryParse(json['verified_at'] as String),
      );

  bool get isVerified  => status == 'verified';
  bool get isPending   => status == 'pending';
  bool get isRejected  => status == 'rejected';
  bool get isExpired   => status == 'expired';
}

// ─── Certifications provider ──────────────────────────────────────────────────

@riverpod
Future<List<ContractorCertification>> contractorCertifications(Ref ref) async {
  final user = supabase.auth.currentUser;
  if (user == null) return [];
  final rows = await supabase
      .from('contractor_certifications')
      .select()
      .eq('contractor_id', user.id)
      .order('created_at', ascending: false);
  return (rows as List)
      .map((r) => ContractorCertification.fromJson(Map<String, dynamic>.from(r as Map)))
      .toList();
}

// ─── Submit certification notifier ───────────────────────────────────────────

@riverpod
class SubmitCertification extends _$SubmitCertification {
  @override
  AsyncValue<void> build() => const AsyncData(null);

  Future<bool> submit({
    required String certType,
    required String certNumber,
    DateTime? expiryDate,
    String? documentUrl,
  }) async {
    state = const AsyncLoading();
    try {
      final user = supabase.auth.currentUser;
      if (user == null) throw Exception('Not authenticated');

      await supabase.from('contractor_certifications').upsert({
        'contractor_id': user.id,
        'cert_type': certType,
        'cert_number': certNumber,
        'document_url': documentUrl,
        'expiry_date': expiryDate?.toIso8601String().split('T').first,
        'status': 'pending',
        'submitted_at': DateTime.now().toIso8601String(),
        'admin_notes': null,
        'verified_at': null,
      }, onConflict: 'contractor_id,cert_type');

      state = const AsyncData(null);
      ref.invalidate(contractorCertificationsProvider);
      return true;
    } catch (e, st) {
      state = AsyncError(e, st);
      return false;
    }
  }
}

// ─── Submit contractor rating (landlord → contractor) ─────────────────────────

@riverpod
class SubmitContractorRating extends _$SubmitContractorRating {
  @override
  AsyncValue<void> build() => const AsyncData(null);

  Future<void> submit({
    required String contractorId,
    required String jobId,
    required int stars,
    String? comment,
  }) async {
    state = const AsyncLoading();
    try {
      final user = supabase.auth.currentUser;
      if (user == null) throw Exception('Not authenticated');
      await supabase.from('contractor_ratings').upsert({
        'contractor_id': contractorId,
        'job_id': jobId,
        'landlord_id': user.id,
        'stars': stars,
        'comment': comment,
      }, onConflict: 'job_id, landlord_id');
      state = const AsyncData(null);
    } catch (e, st) {
      state = AsyncError(e, st);
    }
  }
}

// ─── Contractor: submit dispute response ──────────────────────────────────────

@riverpod
class SubmitDisputeResponse extends _$SubmitDisputeResponse {
  @override
  AsyncValue<void> build() => const AsyncData(null);

  Future<void> submit(String jobId, String response) async {
    state = const AsyncLoading();
    try {
      final user = supabase.auth.currentUser;
      if (user == null) throw Exception('Not authenticated');

      await supabase.from('incidents').update({
        'contractor_dispute_response':    response,
        'contractor_dispute_response_at': DateTime.now().toIso8601String(),
      }).eq('id', jobId).eq('contractor_id', user.id);

      state = const AsyncData(null);
    } catch (e, st) {
      state = AsyncError(e, st);
    }
  }
}
