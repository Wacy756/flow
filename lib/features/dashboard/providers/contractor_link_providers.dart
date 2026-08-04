import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/supabase/supabase_client.dart';
import 'dashboard_providers.dart';

part 'contractor_link_providers.g.dart';

// ─── Models ───────────────────────────────────────────────────────────────────

/// A contractor on a landlord's own list. Distinct from central vetting:
/// a linked contractor works for that landlord whether or not Abode has
/// verified them for the open job pool.
class LinkedContractor {
  final String linkId;
  final String? contractorId;
  final String? fullName;
  final String? email;
  final String? phone;
  /// 'pending' | 'active' | 'revoked'
  final String status;
  final DateTime invitedAt;
  final DateTime? acceptedAt;
  final List<String> workTypes;
  /// Central vetting state — null if they never applied to the open pool.
  final String? verificationStatus;
  final double averageRating;
  final int totalRatings;

  const LinkedContractor({
    required this.linkId,
    this.contractorId,
    this.fullName,
    this.email,
    this.phone,
    required this.status,
    required this.invitedAt,
    this.acceptedAt,
    this.workTypes = const [],
    this.verificationStatus,
    this.averageRating = 0,
    this.totalRatings = 0,
  });

  bool get isActive  => status == 'active';
  bool get isPending => status == 'pending';
  /// True once they have an account — a pending invite to a brand-new email
  /// has no contractor_id until they sign up.
  bool get hasSignedUp => contractorId != null;
  bool get isCentrallyVetted => verificationStatus == 'approved';

  /// Best available name for display.
  String get displayName =>
      (fullName != null && fullName!.trim().isNotEmpty)
          ? fullName!
          : (email ?? 'Invited contractor');

  factory LinkedContractor.fromJson(Map<String, dynamic> json) => LinkedContractor(
    linkId: json['link_id'] as String,
    contractorId: json['contractor_id'] as String?,
    fullName: json['full_name'] as String?,
    email: json['email'] as String?,
    phone: json['phone'] as String?,
    status: json['status'] as String? ?? 'pending',
    invitedAt: DateTime.tryParse(json['invited_at'] as String? ?? '') ?? DateTime.now(),
    acceptedAt: json['accepted_at'] == null
        ? null
        : DateTime.tryParse(json['accepted_at'] as String),
    workTypes: (json['work_types'] as List?)?.map((e) => e.toString()).toList() ?? const [],
    verificationStatus: json['verification_status'] as String?,
    averageRating: (json['average_rating'] as num?)?.toDouble() ?? 0,
    totalRatings: (json['total_ratings'] as int?) ?? 0,
  );
}

/// The contractor's view of the same link.
class LandlordLink {
  final String linkId;
  final String landlordId;
  final String? fullName;
  final String status;
  final DateTime invitedAt;
  final DateTime? acceptedAt;

  const LandlordLink({
    required this.linkId,
    required this.landlordId,
    this.fullName,
    required this.status,
    required this.invitedAt,
    this.acceptedAt,
  });

  bool get isPending => status == 'pending';
  bool get isActive  => status == 'active';
  String get displayName =>
      (fullName != null && fullName!.trim().isNotEmpty) ? fullName! : 'A landlord';

  factory LandlordLink.fromJson(Map<String, dynamic> json) => LandlordLink(
    linkId: json['link_id'] as String,
    landlordId: json['landlord_id'] as String,
    fullName: json['full_name'] as String?,
    status: json['status'] as String? ?? 'pending',
    invitedAt: DateTime.tryParse(json['invited_at'] as String? ?? '') ?? DateTime.now(),
    acceptedAt: json['accepted_at'] == null
        ? null
        : DateTime.tryParse(json['accepted_at'] as String),
  );
}

// ─── Landlord side ────────────────────────────────────────────────────────────

@riverpod
Future<List<LinkedContractor>> myContractors(Ref ref) async {
  final user = supabase.auth.currentUser;
  if (user == null) return [];
  final rows = await supabase.rpc('list_my_contractors');
  return (rows as List)
      .map((r) => LinkedContractor.fromJson(Map<String, dynamic>.from(r as Map)))
      .toList();
}

@riverpod
class InviteContractor extends _$InviteContractor {
  @override
  AsyncValue<void> build() => const AsyncData(null);

  /// Returns a human-readable outcome, or null if it failed.
  Future<String?> invite(String email) async {
    state = const AsyncLoading();
    try {
      final user = supabase.auth.currentUser;
      if (user == null) throw Exception('Not authenticated');
      final clean = email.trim().toLowerCase();

      final rows = await supabase.rpc(
        'create_landlord_contractor_invite',
        params: {'p_email': clean},
      );
      final row = (rows as List).isEmpty
          ? <String, dynamic>{}
          : Map<String, dynamic>.from(rows.first as Map);

      final alreadyRegistered = row['already_registered'] as bool? ?? false;
      final token = row['token'] as String?;

      // Only a brand-new contractor needs the signup email; someone who
      // already has an account gets an in-app notification from the RPC.
      if (!alreadyRegistered && token != null) {
        // Fire-and-forget — a mail failure must not lose the invite itself.
        supabase.functions.invoke('send-invitation-email', body: {
          'invite_type': 'contractor_invite',
          'contractor_email': clean,
          'landlord_name': user.userMetadata?['full_name'] as String? ?? 'A landlord',
          'token': token,
        }).ignore();
      }

      ref.invalidate(myContractorsProvider);
      state = const AsyncData(null);
      return alreadyRegistered
          ? 'They already have an Abode account — we\'ve asked them to confirm.'
          : 'Invitation sent to $clean';
    } catch (e, st) {
      state = AsyncError(e, st);
      return null;
    }
  }
}

@riverpod
class RemoveContractorLink extends _$RemoveContractorLink {
  @override
  AsyncValue<void> build() => const AsyncData(null);

  Future<bool> remove(String linkId) async {
    state = const AsyncLoading();
    try {
      await supabase.from('landlord_contractors').delete().eq('id', linkId);
      ref.invalidate(myContractorsProvider);
      state = const AsyncData(null);
      return true;
    } catch (e, st) {
      state = AsyncError(e, st);
      return false;
    }
  }
}

/// Hand a job straight to one of my own contractors instead of waiting for
/// someone to pick it up from the open pool.
@riverpod
class AssignContractor extends _$AssignContractor {
  @override
  AsyncValue<void> build() => const AsyncData(null);

  Future<String?> assign({
    required String incidentId,
    required String contractorId,
  }) async {
    state = const AsyncLoading();
    try {
      await supabase.rpc('assign_contractor_to_job', params: {
        'p_incident': incidentId,
        'p_contractor': contractorId,
      });
      ref.invalidate(landlordIncidentsProvider);
      ref.invalidate(contractorJobsProvider);
      ref.invalidate(availableJobsProvider);
      state = const AsyncData(null);
      return null;
    } catch (e, st) {
      state = AsyncError(e, st);
      return _friendly(e);
    }
  }
}

// ─── Contractor side ──────────────────────────────────────────────────────────

@riverpod
Future<List<LandlordLink>> myLandlordLinks(Ref ref) async {
  final user = supabase.auth.currentUser;
  if (user == null) return [];
  final rows = await supabase.rpc('list_my_landlords');
  return (rows as List)
      .map((r) => LandlordLink.fromJson(Map<String, dynamic>.from(r as Map)))
      .toList();
}

@riverpod
List<LandlordLink> pendingLandlordInvites(Ref ref) {
  final all = ref.watch(myLandlordLinksProvider).valueOrNull ?? const <LandlordLink>[];
  return all.where((l) => l.isPending).toList();
}

@riverpod
class RespondToLandlordInvite extends _$RespondToLandlordInvite {
  @override
  AsyncValue<void> build() => const AsyncData(null);

  Future<bool> respond({required String linkId, required bool accept}) async {
    state = const AsyncLoading();
    try {
      await supabase.rpc('respond_to_landlord_link', params: {
        'p_link': linkId,
        'p_accept': accept,
      });
      ref.invalidate(myLandlordLinksProvider);
      // Accepting opens up that landlord's jobs.
      ref.invalidate(availableJobsProvider);
      state = const AsyncData(null);
      return true;
    } catch (e, st) {
      state = AsyncError(e, st);
      return false;
    }
  }
}

// ─── Helpers ──────────────────────────────────────────────────────────────────

/// Surface the RPC's own message — they are written to be read by a user —
/// without leaking Postgres noise.
String _friendly(Object e) {
  final raw = e.toString();
  final match = RegExp(r'message: ([^,}]+)').firstMatch(raw);
  final msg = match?.group(1)?.trim() ?? raw;
  return msg.isEmpty ? 'Something went wrong — try again.' : msg;
}
