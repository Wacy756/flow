import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:flow_app/core/supabase/supabase_client.dart';
import '../models/compliance_certificate.dart';
import '../models/incident.dart';
import '../models/message.dart';
import '../models/pet_request.dart';
import '../models/rent_review.dart';
import '../models/section8_ground.dart';
import '../models/tenancy.dart';
import '../../../core/theme/app_colors.dart';

// ── Helpers — scope all queries to this agent's managed portfolio ─────────────

/// Returns the property IDs this agent manages (properties.agent_id = me).
Future<List<String>> _agentPropertyIds() async {
  final userId = supabase.auth.currentUser?.id;
  if (userId == null) return [];
  final rows = await supabase.from('properties').select('id').eq('agent_id', userId);
  return (rows as List).map((r) => r['id'] as String).toList();
}

/// Returns tenancy IDs within this agent's managed properties.
Future<List<String>> _agentTenancyIds(List<String> propertyIds) async {
  if (propertyIds.isEmpty) return [];
  final rows = await supabase
      .from('tenancies')
      .select('id')
      .inFilter('property_id', propertyIds);
  return (rows as List).map((r) => r['id'] as String).toList();
}

// ── Agent stats ───────────────────────────────────────────────────────────────

final agentStatsProvider = FutureProvider<Map<String, int>>((ref) async {
  const empty = {
    'tenancies': 0, 'open_incidents': 0, 'tenants': 0,
    'landlords': 0, 'awaabs_open': 0, 'pet_pending': 0, 'cert_issues': 0,
  };
  try {
    final propIds = await _agentPropertyIds();
    if (propIds.isEmpty) return empty;

    final tenancyIds = await _agentTenancyIds(propIds);

    final tenanciesCount = tenancyIds.length;

    int openIncidents = 0, awaabsOpen = 0, petPending = 0, certIssues = 0;
    if (tenancyIds.isNotEmpty) {
      final inc = await supabase
          .from('incidents').select('id').inFilter('tenancy_id', tenancyIds)
          .neq('status', 'completed').count();
      openIncidents = inc.count;

      final aw = await supabase
          .from('incidents').select('id').inFilter('tenancy_id', tenancyIds)
          .eq('is_awaabs_law', true).neq('status', 'completed').count();
      awaabsOpen = aw.count;

      final pet = await supabase
          .from('pet_requests').select('id').inFilter('tenancy_id', tenancyIds)
          .eq('status', 'pending').count();
      petPending = pet.count;

      final cert = await supabase
          .from('compliance_certificates').select('id')
          .inFilter('tenancy_id', tenancyIds)
          .inFilter('status', ['expired', 'expiring_soon', 'missing']).count();
      certIssues = cert.count;
    }

    // Count distinct landlords and tenants in this portfolio
    final landlordRows = await supabase
        .from('properties').select('landlord_id').inFilter('id', propIds);
    final landlordIds = (landlordRows as List)
        .map((r) => r['landlord_id'])
        .where((id) => id != null)
        .toSet()
        .length;

    final tenantRows = tenancyIds.isNotEmpty
        ? await supabase.from('tenancies')
            .select('tenant_id').inFilter('id', tenancyIds)
        : [];
    final tenantCount = (tenantRows as List)
        .where((r) => r['tenant_id'] != null)
        .map((r) => r['tenant_id'])
        .toSet()
        .length;

    return {
      'tenancies':      tenanciesCount,
      'open_incidents': openIncidents,
      'tenants':        tenantCount,
      'landlords':      landlordIds,
      'awaabs_open':    awaabsOpen,
      'pet_pending':    petPending,
      'cert_issues':    certIssues,
    };
  } catch (_) {
    return empty;
  }
});

// ── Agent tenancies ───────────────────────────────────────────────────────────

final agentTenanciesProvider = FutureProvider<List<Tenancy>>((ref) async {
  try {
    final propIds = await _agentPropertyIds();
    if (propIds.isEmpty) return [];
    final data = await supabase
        .from('tenancies')
        .select('*, tenant:tenant_id(id, full_name, email), landlord:landlord_id(id, full_name, email)')
        .inFilter('property_id', propIds)
        .order('created_at', ascending: false);
    return (data as List)
        .map((e) => Tenancy.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
  } catch (_) {
    return [];
  }
});

// ── Agent recent incidents ────────────────────────────────────────────────────

final agentRecentIncidentsProvider = FutureProvider<List<Incident>>((ref) async {
  try {
    final propIds = await _agentPropertyIds();
    if (propIds.isEmpty) return [];
    final tenancyIds = await _agentTenancyIds(propIds);
    if (tenancyIds.isEmpty) return [];
    final data = await supabase
        .from('incidents')
        .select('*')
        .inFilter('tenancy_id', tenancyIds)
        .order('created_at', ascending: false)
        .limit(50);
    return (data as List)
        .map((e) => Incident.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
  } catch (_) {
    return [];
  }
});

// ── Awaab's Law — open / escalated incidents ──────────────────────────────────

final agentAwaabsIncidentsProvider = FutureProvider<List<Incident>>((ref) async {
  try {
    final propIds = await _agentPropertyIds();
    if (propIds.isEmpty) return [];
    final tenancyIds = await _agentTenancyIds(propIds);
    if (tenancyIds.isEmpty) return [];
    final data = await supabase
        .from('incidents')
        .select('*')
        .inFilter('tenancy_id', tenancyIds)
        .eq('is_awaabs_law', true)
        .neq('status', 'completed')
        .order('hazard_identified_at', ascending: true);
    return (data as List)
        .map((e) => Incident.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
  } catch (_) {
    return [];
  }
});

// ── Section 8 Grounds ─────────────────────────────────────────────────────────

final agentSection8GroundsProvider =
    FutureProvider<List<Section8Ground>>((ref) async {
  try {
    final propIds = await _agentPropertyIds();
    if (propIds.isEmpty) return [];
    final tenancyIds = await _agentTenancyIds(propIds);
    if (tenancyIds.isEmpty) return [];
    final data = await supabase
        .from('section8_grounds')
        .select('*')
        .inFilter('tenancy_id', tenancyIds)
        .order('notice_served_date', ascending: false);
    return (data as List)
        .map((e) => Section8Ground.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
  } catch (_) {
    return [];
  }
});

// ── Rent Reviews ──────────────────────────────────────────────────────────────

final agentRentReviewsProvider =
    FutureProvider<List<RentReview>>((ref) async {
  try {
    final propIds = await _agentPropertyIds();
    if (propIds.isEmpty) return [];
    final tenancyIds = await _agentTenancyIds(propIds);
    if (tenancyIds.isEmpty) return [];
    final data = await supabase
        .from('rent_reviews')
        .select('*')
        .inFilter('tenancy_id', tenancyIds)
        .order('effective_date', ascending: true);
    return (data as List)
        .map((e) => RentReview.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
  } catch (_) {
    return [];
  }
});

// ── Pet Requests ──────────────────────────────────────────────────────────────

final agentPetRequestsProvider =
    FutureProvider<List<PetRequest>>((ref) async {
  try {
    final propIds = await _agentPropertyIds();
    if (propIds.isEmpty) return [];
    final tenancyIds = await _agentTenancyIds(propIds);
    if (tenancyIds.isEmpty) return [];
    final data = await supabase
        .from('pet_requests')
        .select('*')
        .inFilter('tenancy_id', tenancyIds)
        .order('requested_at', ascending: false);
    return (data as List)
        .map((e) => PetRequest.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
  } catch (_) {
    return [];
  }
});

// ── Compliance Certificates ───────────────────────────────────────────────────

final agentComplianceCertsProvider =
    FutureProvider<List<ComplianceCertificate>>((ref) async {
  try {
    final propIds = await _agentPropertyIds();
    if (propIds.isEmpty) return [];
    final tenancyIds = await _agentTenancyIds(propIds);
    if (tenancyIds.isEmpty) return [];
    final data = await supabase
        .from('compliance_certificates')
        .select('*')
        .inFilter('tenancy_id', tenancyIds)
        .order('expiry_date', ascending: true);
    return (data as List)
        .map((e) =>
            ComplianceCertificate.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
  } catch (_) {
    return [];
  }
});

// ── People directory (scoped to this agency's portfolio) ──────────────────────

class PersonProfile {
  final String id;
  final String fullName;
  final String? email;
  final String role; // landlord | tenant | contractor | agent
  final String? phone;
  const PersonProfile({
    required this.id,
    required this.fullName,
    this.email,
    required this.role,
    this.phone,
  });
  factory PersonProfile.fromJson(Map<String, dynamic> j) => PersonProfile(
        id: j['id'] as String,
        fullName: j['full_name'] as String? ?? '',
        email: j['email'] as String?,
        role: j['role'] as String? ?? 'tenant',
        phone: j['phone'] as String?,
      );
}

final agentPeopleProvider = FutureProvider<List<PersonProfile>>((ref) async {
  try {
    final propIds = await _agentPropertyIds();
    final tenancyIds = propIds.isNotEmpty ? await _agentTenancyIds(propIds) : <String>[];

    final people = <String, PersonProfile>{};

    // Landlords of managed properties
    if (propIds.isNotEmpty) {
      final landlords = await supabase
          .from('properties')
          .select('landlord:landlord_id(id, full_name, email, role, phone)')
          .inFilter('id', propIds);
      for (final row in landlords as List) {
        final l = row['landlord'];
        if (l is Map<String, dynamic>) {
          final p = PersonProfile.fromJson(l);
          people[p.id] = p;
        }
      }
    }

    // Tenants in managed tenancies
    if (tenancyIds.isNotEmpty) {
      final tenants = await supabase
          .from('tenancies')
          .select('tenant:tenant_id(id, full_name, email, role, phone)')
          .inFilter('id', tenancyIds);
      for (final row in tenants as List) {
        final t = row['tenant'];
        if (t is Map<String, dynamic>) {
          final p = PersonProfile.fromJson(t);
          people[p.id] = p;
        }
      }
    }

    // All contractors (area-based — not tied to a specific agency)
    final contractors = await supabase
        .from('profiles')
        .select('id, full_name, email, role, phone')
        .eq('role', 'contractor')
        .order('full_name', ascending: true);
    for (final row in contractors as List) {
      final p = PersonProfile.fromJson(Map<String, dynamic>.from(row as Map));
      people[p.id] = p;
    }

    final list = people.values.toList()
      ..sort((a, b) => a.fullName.compareTo(b.fullName));
    return list;
  } catch (_) {
    return [];
  }
});

// ── Mutations ─────────────────────────────────────────────────────────────────

/// Serve notice on a tenancy (set notice_served_date, notice_given_by,
/// expected_vacate_date).
class ServeNoticeResult {
  final bool success;
  final String? error;
  const ServeNoticeResult({required this.success, this.error});
}

final serveNoticeProvider =
    StateNotifierProvider<_ServeNoticeNotifier, AsyncValue<void>>(
        (_) => _ServeNoticeNotifier());

class _ServeNoticeNotifier extends StateNotifier<AsyncValue<void>> {
  _ServeNoticeNotifier() : super(const AsyncData(null));

  Future<bool> serve({
    required String tenancyId,
    required DateTime noticeServedDate,
    required String noticeGivenBy, // 'tenant' | 'landlord'
    required DateTime expectedVacateDate,
  }) async {
    state = const AsyncLoading();
    try {
      await supabase.from('tenancies').update({
        'notice_served_date':
            noticeServedDate.toIso8601String().split('T')[0],
        'notice_given_by': noticeGivenBy,
        'expected_vacate_date':
            expectedVacateDate.toIso8601String().split('T')[0],
      }).eq('id', tenancyId);
      state = const AsyncData(null);
      return true;
    } catch (e, st) {
      state = AsyncError(e, st);
      return false;
    }
  }
}

/// Log an Awaab's Law incident with auto-calculated deadlines.
final logAwaabsIncidentProvider =
    StateNotifierProvider<_LogAwaabsNotifier, AsyncValue<void>>(
        (_) => _LogAwaabsNotifier());

class _LogAwaabsNotifier extends StateNotifier<AsyncValue<void>> {
  _LogAwaabsNotifier() : super(const AsyncData(null));

  Future<bool> log({
    required String tenancyId,
    required String title,
    required String description,
    required String awaabsCategory,
    required bool isEmergency,
    required DateTime hazardIdentifiedAt,
  }) async {
    state = const AsyncLoading();
    try {
      final identified = hazardIdentifiedAt;
      final emergencyDeadline =
          identified.add(const Duration(hours: 24));
      final investigationDeadline =
          identified.add(const Duration(days: 14));
      final repairStartDeadline =
          investigationDeadline.add(const Duration(days: 7));

      await supabase.from('incidents').insert({
        'tenancy_id': tenancyId,
        'title': title,
        'description': description,
        'status': 'reported',
        'is_awaabs_law': true,
        'awaabs_category': awaabsCategory,
        'is_emergency': isEmergency,
        'hazard_identified_at': identified.toUtc().toIso8601String(),
        if (isEmergency)
          'emergency_deadline':
              emergencyDeadline.toUtc().toIso8601String(),
        'investigation_deadline':
            investigationDeadline.toUtc().toIso8601String(),
        'repair_start_deadline':
            repairStartDeadline.toUtc().toIso8601String(),
      });
      state = const AsyncData(null);
      return true;
    } catch (e, st) {
      state = AsyncError(e, st);
      return false;
    }
  }
}

/// Respond to a pet request (approve / conditionally_approve / refuse).
final petResponseProvider =
    StateNotifierProvider<_PetResponseNotifier, AsyncValue<void>>(
        (_) => _PetResponseNotifier());

class _PetResponseNotifier extends StateNotifier<AsyncValue<void>> {
  _PetResponseNotifier() : super(const AsyncData(null));

  Future<bool> respond({
    required String petRequestId,
    required String status, // approved | conditionally_approved | refused
    String? refusalReason,
    String? conditions,
  }) async {
    state = const AsyncLoading();
    try {
      await supabase.from('pet_requests').update({
        'status': status,
        'responded_at': DateTime.now().toUtc().toIso8601String(),
        if (refusalReason != null) 'refusal_reason': refusalReason,
        if (conditions != null) 'conditions': conditions,
      }).eq('id', petRequestId);
      state = const AsyncData(null);
      return true;
    } catch (e, st) {
      state = AsyncError(e, st);
      return false;
    }
  }
}

/// Add a compliance certificate.
final addCertProvider =
    StateNotifierProvider<_AddCertNotifier, AsyncValue<void>>(
        (_) => _AddCertNotifier());

class _AddCertNotifier extends StateNotifier<AsyncValue<void>> {
  _AddCertNotifier() : super(const AsyncData(null));

  Future<bool> add({
    String? tenancyId,
    String? propertyId,
    required String certType,
    required DateTime issuedDate,
    required DateTime expiryDate,
    String? issuedBy,
    String? certRef,
    String? documentUrl,
  }) async {
    assert(tenancyId != null || propertyId != null,
        'Must supply at least one of tenancyId or propertyId');
    state = const AsyncLoading();
    try {
      final now = DateTime.now();
      final daysLeft = expiryDate.difference(now).inDays;
      final status = daysLeft < 0
          ? 'expired'
          : daysLeft <= 90
              ? 'expiring_soon'
              : 'valid';

      await supabase.from('compliance_certificates').insert({
        if (tenancyId != null) 'tenancy_id': tenancyId,
        if (propertyId != null) 'property_id': propertyId,
        'cert_type': certType,
        'issued_date': issuedDate.toIso8601String().split('T')[0],
        'expiry_date': expiryDate.toIso8601String().split('T')[0],
        'status': status,
        if (issuedBy != null) 'issued_by': issuedBy,
        if (certRef != null) 'cert_ref': certRef,
        if (documentUrl != null) 'document_url': documentUrl,
      });
      state = const AsyncData(null);
      return true;
    } catch (e, st) {
      state = AsyncError(e, st);
      return false;
    }
  }
}

// ── Alerts ────────────────────────────────────────────────────────────────────

class AgentAlert {
  final String type;     // 'awaabs' | 'pet' | 'cert' | 'rent_review'
  final String title;
  final String subtitle;
  final String urgency;  // 'critical' | 'high' | 'medium'
  final Color color;
  final IconData icon;
  const AgentAlert({
    required this.type,
    required this.title,
    required this.subtitle,
    required this.urgency,
    required this.color,
    required this.icon,
  });
}

final agentAlertsProvider = FutureProvider<List<AgentAlert>>((ref) async {
  const _red   = Color(0xFFEF4444);
  const _amber = Color(0xFFFBBF24);
  final alerts = <AgentAlert>[];
  final now    = DateTime.now();

  try {
    final propIds = await _agentPropertyIds();
    if (propIds.isEmpty) return [];
    final tenancyIds = await _agentTenancyIds(propIds);
    if (tenancyIds.isEmpty) return [];

    // Awaab's Law — overdue deadlines (portfolio only)
    final incidents = await supabase
        .from('incidents')
        .select('id, title, investigation_deadline, emergency_deadline, is_emergency')
        .inFilter('tenancy_id', tenancyIds)
        .eq('is_awaabs_law', true)
        .neq('status', 'completed');

    for (final i in incidents as List) {
      final emD = i['emergency_deadline'] == null
          ? null
          : DateTime.tryParse(i['emergency_deadline'] as String);
      if (emD != null && now.isAfter(emD)) {
        alerts.add(AgentAlert(
          type: 'awaabs',
          title: 'Emergency Deadline Passed',
          subtitle: i['title'] as String? ?? 'Immediate response required',
          urgency: 'critical',
          color: _red,
          icon: Icons.warning_amber_rounded,
        ));
        continue;
      }
      final invD = i['investigation_deadline'] == null
          ? null
          : DateTime.tryParse(i['investigation_deadline'] as String);
      if (invD != null && now.isAfter(invD)) {
        alerts.add(AgentAlert(
          type: 'awaabs',
          title: 'Investigation Overdue',
          subtitle: i['title'] as String? ?? 'Awaab\'s Law deadline passed',
          urgency: 'high',
          color: _red,
          icon: Icons.build_circle_outlined,
        ));
      }
    }

    // Pet requests pending > 14 days (portfolio only)
    final pets = await supabase
        .from('pet_requests')
        .select('id, pet_type, pet_name, requested_at')
        .inFilter('tenancy_id', tenancyIds)
        .eq('status', 'pending');

    for (final p in pets as List) {
      final reqAt = DateTime.tryParse(p['requested_at'] as String? ?? '');
      if (reqAt == null) continue;
      final daysSince = now.difference(reqAt).inDays;
      if (daysSince >= 14) {
        alerts.add(AgentAlert(
          type: 'pet',
          title: 'Pet Request ${daysSince}d Pending',
          subtitle: '${_cap(p['pet_type'] as String? ?? 'pet')} request needs response',
          urgency: daysSince >= 35 ? 'high' : 'medium',
          color: _amber,
          icon: Icons.pets_outlined,
        ));
      }
    }

    // Certs expired or expiring soon (portfolio only)
    final certs = await supabase
        .from('compliance_certificates')
        .select('id, cert_type, expiry_date, status')
        .inFilter('tenancy_id', tenancyIds)
        .inFilter('status', ['expired', 'expiring_soon']);

    for (final c in certs as List) {
      final expired = c['status'] == 'expired';
      final expDate = DateTime.tryParse(c['expiry_date'] as String? ?? '');
      final label   = _certLabel(c['cert_type'] as String? ?? 'cert');
      alerts.add(AgentAlert(
        type: 'cert',
        title: expired ? '$label Expired' : '$label Expiring Soon',
        subtitle: expDate == null
            ? 'Check certificate status'
            : expired
                ? 'Expired — renew immediately'
                : 'Expires in ${expDate.difference(now).inDays} days',
        urgency: expired ? 'high' : 'medium',
        color: expired ? _red : _amber,
        icon: Icons.verified_outlined,
      ));
    }

    // Rent reviews due in <14 days (portfolio only)
    final reviews = await supabase
        .from('rent_reviews')
        .select('id, effective_date, status')
        .inFilter('tenancy_id', tenancyIds)
        .eq('status', 'notice_served');

    for (final r in reviews as List) {
      final effDate = DateTime.tryParse(r['effective_date'] as String? ?? '');
      if (effDate == null) continue;
      final daysUntil = effDate.difference(now).inDays;
      if (daysUntil <= 14 && daysUntil >= 0) {
        alerts.add(AgentAlert(
          type: 'rent_review',
          title: 'Rent Review Due in ${daysUntil}d',
          subtitle: 'Section 13 review takes effect soon',
          urgency: 'medium',
          color: _amber,
          icon: Icons.trending_up_rounded,
        ));
      }
    }
  } catch (_) {}

  const order = {'critical': 0, 'high': 1, 'medium': 2};
  alerts.sort((a, b) =>
      (order[a.urgency] ?? 3).compareTo(order[b.urgency] ?? 3));
  return alerts;
});

String _cap(String s) =>
    s.isEmpty ? s : '${s[0].toUpperCase()}${s.substring(1)}';

String _certLabel(String type) => switch (type) {
  'gas_safety'  => 'Gas Safety',
  'eicr'        => 'EICR',
  'epc'         => 'EPC',
  'pat_test'    => 'PAT Test',
  'fire_risk'   => 'Fire Risk',
  'legionella'  => 'Legionella',
  _             => 'Certificate',
};

// ── Create Tenancy ────────────────────────────────────────────────────────────

final createTenancyProvider =
    StateNotifierProvider<_CreateTenancyNotifier, AsyncValue<void>>(
        (ref) => _CreateTenancyNotifier(ref));

class _CreateTenancyNotifier extends StateNotifier<AsyncValue<void>> {
  final Ref _ref;
  _CreateTenancyNotifier(this._ref) : super(const AsyncData(null));

  Future<bool> create({
    required String addressLine1,
    String? town,
    required String postcode,
    required double monthlyRent,
    required DateTime startDate,
    int? numBedrooms,
    double? depositAmount,
    String? invitedEmail,
  }) async {
    state = const AsyncLoading();
    try {
      final userId = supabase.auth.currentUser!.id;

      // Step 1: Create a property record so agentTenanciesProvider (which
      // filters by properties.agent_id) can find this tenancy.
      final propResult = await supabase.from('properties').insert({
        'landlord_id': userId,
        'agent_id': userId,
        'address_line_1': addressLine1,
        if (town != null) 'town': town,
        'postcode': postcode,
        if (numBedrooms != null) 'num_bedrooms': numBedrooms,
      }).select('id').single();
      final propertyId = propResult['id'] as String;

      // Step 2: Create tenancy referencing that property.
      // Two-step insert so we can set tenancy_id = id (no DB default).
      final result = await supabase.from('tenancies').insert({
        'landlord_id': userId,
        'property_id': propertyId,
        'address_line_1': addressLine1,
        if (town != null) 'town': town,
        'postcode': postcode,
        'monthly_rent': monthlyRent,
        if (depositAmount != null) 'deposit_amount': depositAmount,
        'start_date': startDate.toIso8601String().split('T')[0],
        'status': 'active',
        'referencing_status': 'not_started',
        if (numBedrooms != null) 'num_bedrooms': numBedrooms,
        if (invitedEmail != null) 'invited_email': invitedEmail,
      }).select('id').single();

      final newId = result['id'] as String;
      await supabase.from('tenancies').update({'tenancy_id': newId}).eq('id', newId);

      state = const AsyncData(null);
      _ref.invalidate(agentTenanciesProvider);
      _ref.invalidate(agentStatsProvider);
      _ref.invalidate(agentPeopleProvider);
      return true;
    } catch (e, st) {
      state = AsyncError(e, st);
      return false;
    }
  }
}

// ── Create Section 8 Ground ───────────────────────────────────────────────────

final createSection8GroundProvider =
    StateNotifierProvider<_CreateSection8GroundNotifier, AsyncValue<void>>(
        (ref) => _CreateSection8GroundNotifier(ref));

class _CreateSection8GroundNotifier extends StateNotifier<AsyncValue<void>> {
  final Ref _ref;
  _CreateSection8GroundNotifier(this._ref) : super(const AsyncData(null));

  Future<bool> create({
    required String tenancyId,
    required String groundNumber,
    required DateTime noticeServedDate,
    required DateTime earliestCourtDate,
    double? arrearsAmount,
    String? notes,
  }) async {
    state = const AsyncLoading();
    try {
      final ground = kSection8Grounds[groundNumber];
      await supabase.from('section8_grounds').insert({
        'tenancy_id':          tenancyId,
        'ground_number':       groundNumber,
        'ground_type':         ground?['type'] ?? 'discretionary',
        'description':         ground?['label'] ?? '',
        'notice_served_date':
            noticeServedDate.toIso8601String().split('T')[0],
        'earliest_court_date':
            earliestCourtDate.toIso8601String().split('T')[0],
        if (arrearsAmount != null) 'arrears_amount': arrearsAmount,
        if (notes != null && notes.isNotEmpty) 'notes': notes,
        'status': 'notice_served',
      });
      state = const AsyncData(null);
      _ref.invalidate(agentSection8GroundsProvider);
      return true;
    } catch (e, st) {
      state = AsyncError(e, st);
      return false;
    }
  }
}

// ── Contractor detail (work types + service areas) ────────────────────────────

class ContractorDetail {
  final List<String> workTypes;
  final List<String> serviceAreaPrefixes;
  final bool isSetupCompleted;
  const ContractorDetail({
    required this.workTypes,
    required this.serviceAreaPrefixes,
    required this.isSetupCompleted,
  });
}

final contractorDetailProvider =
    FutureProvider.family<ContractorDetail?, String>((ref, contractorId) async {
  if (contractorId.isEmpty) return null;
  try {
    final data = await supabase
        .from('contractor_details')
        .select('work_types, service_areas, is_setup_completed')
        .eq('contractor_id', contractorId)
        .maybeSingle();
    if (data == null) return null;
    final workTypes = ((data['work_types'] as List?) ?? [])
        .map((e) => e.toString())
        .toList();
    final areas = ((data['service_areas'] as List?) ?? [])
        .map((e) => (e as Map)['postcode_prefix']?.toString() ?? '')
        .where((s) => s.isNotEmpty)
        .toList();
    return ContractorDetail(
      workTypes: workTypes,
      serviceAreaPrefixes: areas,
      isSetupCompleted: data['is_setup_completed'] as bool? ?? false,
    );
  } catch (_) {
    return null;
  }
});

final contractorJobsProvider =
    FutureProvider.family<List<Incident>, String>((ref, contractorId) async {
  if (contractorId.isEmpty) return [];
  try {
    final data = await supabase
        .from('incidents')
        .select('*')
        .eq('contractor_id', contractorId)
        .order('created_at', ascending: false)
        .limit(10);
    return (data as List)
        .map((e) => Incident.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
  } catch (_) {
    return [];
  }
});

/// Load a single profile by ID (landlord/tenant contact in detail sheet).
final agentProfileProvider =
    FutureProvider.family<PersonProfile?, String>((ref, id) async {
  if (id.isEmpty) return null;
  try {
    final data = await supabase
        .from('profiles')
        .select('id, full_name, email, role, phone')
        .eq('id', id)
        .maybeSingle();
    if (data == null) return null;
    return PersonProfile.fromJson(Map<String, dynamic>.from(data as Map));
  } catch (_) {
    return null;
  }
});

/// Log a general or Awaab's Law incident (pre-filled tenancy).
final logIncidentProvider =
    StateNotifierProvider<_LogIncidentNotifier, AsyncValue<void>>(
        (ref) => _LogIncidentNotifier(ref));

class _LogIncidentNotifier extends StateNotifier<AsyncValue<void>> {
  final Ref _ref;
  _LogIncidentNotifier(this._ref) : super(const AsyncData(null));

  Future<bool> log({
    required String tenancyId,
    required String title,
    String description = '',
    required String category,
    bool isAwaabsLaw = false,
    bool isEmergency = false,
  }) async {
    state = const AsyncLoading();
    try {
      final now = DateTime.now().toUtc();
      await supabase.from('incidents').insert({
        'tenancy_id': tenancyId,
        'title': title,
        'description': description,
        'status': 'reported',
        'category': category,
        'is_awaabs_law': isAwaabsLaw,
        if (isAwaabsLaw) 'awaabs_category': category,
        if (isAwaabsLaw) 'is_emergency': isEmergency,
        if (isAwaabsLaw) 'hazard_identified_at': now.toIso8601String(),
        if (isAwaabsLaw)
          'investigation_deadline':
              now.add(const Duration(days: 14)).toIso8601String(),
        if (isAwaabsLaw)
          'repair_start_deadline':
              now.add(const Duration(days: 21)).toIso8601String(),
        if (isAwaabsLaw && isEmergency)
          'emergency_deadline':
              now.add(const Duration(hours: 24)).toIso8601String(),
      });
      state = const AsyncData(null);
      _ref.invalidate(agentRecentIncidentsProvider);
      _ref.invalidate(agentAwaabsIncidentsProvider);
      _ref.invalidate(agentStatsProvider);
      _ref.invalidate(agentAlertsProvider);
      return true;
    } catch (e, st) {
      state = AsyncError(e, st);
      return false;
    }
  }
}

/// Create a pet request (agent logging on behalf of tenant).
final createPetRequestProvider =
    StateNotifierProvider<_CreatePetRequestNotifier, AsyncValue<void>>(
        (ref) => _CreatePetRequestNotifier(ref));

class _CreatePetRequestNotifier extends StateNotifier<AsyncValue<void>> {
  final Ref _ref;
  _CreatePetRequestNotifier(this._ref) : super(const AsyncData(null));

  Future<bool> create({
    required String tenancyId,
    required String petType,
    required String petBreed,
    String? petName,
    String? petDescription,
  }) async {
    state = const AsyncLoading();
    try {
      final now = DateTime.now().toUtc();
      final deadline = now.add(const Duration(days: 42));
      final userId = supabase.auth.currentUser?.id ?? '';
      await supabase.from('pet_requests').insert({
        'tenancy_id': tenancyId,
        'tenant_id': userId,
        'pet_type': petType,
        'pet_breed': petBreed,
        if (petName != null && petName.isNotEmpty) 'pet_name': petName,
        if (petDescription != null && petDescription.isNotEmpty)
          'pet_description': petDescription,
        'requested_at': now.toIso8601String(),
        'response_deadline': deadline.toIso8601String(),
        'status': 'pending',
      });
      state = const AsyncData(null);
      _ref.invalidate(agentPetRequestsProvider);
      _ref.invalidate(agentStatsProvider);
      _ref.invalidate(agentAlertsProvider);
      return true;
    } catch (e, st) {
      state = AsyncError(e, st);
      return false;
    }
  }
}

/// Update incident status (reported → in_progress → completed).
final updateIncidentStatusProvider =
    StateNotifierProvider<_UpdateIncidentStatusNotifier, AsyncValue<void>>(
        (ref) => _UpdateIncidentStatusNotifier(ref));

class _UpdateIncidentStatusNotifier extends StateNotifier<AsyncValue<void>> {
  final Ref _ref;
  _UpdateIncidentStatusNotifier(this._ref) : super(const AsyncData(null));

  Future<bool> update({
    required String incidentId,
    required String newStatus,
    String? notes,
  }) async {
    state = const AsyncLoading();
    try {
      await supabase.from('incidents').update({
        'status': newStatus,
        if (notes != null && notes.isNotEmpty) 'notes': notes,
      }).eq('id', incidentId);
      state = const AsyncData(null);
      _ref.invalidate(agentRecentIncidentsProvider);
      _ref.invalidate(agentAwaabsIncidentsProvider);
      _ref.invalidate(agentStatsProvider);
      _ref.invalidate(agentAlertsProvider);
      return true;
    } catch (e, st) {
      state = AsyncError(e, st);
      return false;
    }
  }
}

/// Add a new person (landlord / tenant / contractor) to the directory.
final addPersonProvider =
    StateNotifierProvider<_AddPersonNotifier, AsyncValue<void>>(
        (ref) => _AddPersonNotifier(ref));

class _AddPersonNotifier extends StateNotifier<AsyncValue<void>> {
  final Ref _ref;
  _AddPersonNotifier(this._ref) : super(const AsyncData(null));

  Future<bool> add({
    required String fullName,
    String? email,
    String? phone,
    required String role,
  }) async {
    state = const AsyncLoading();
    try {
      await supabase.from('profiles').insert({
        'full_name': fullName,
        if (email != null && email.isNotEmpty) 'email': email,
        if (phone != null && phone.isNotEmpty) 'phone': phone,
        'role': role,
      });
      state = const AsyncData(null);
      _ref.invalidate(agentPeopleProvider);
      _ref.invalidate(agentStatsProvider);
      return true;
    } catch (e, st) {
      state = AsyncError(e, st);
      return false;
    }
  }
}

/// Create a Section 13 rent review.
final createRentReviewProvider =
    StateNotifierProvider<_CreateRentReviewNotifier, AsyncValue<void>>(
        (_) => _CreateRentReviewNotifier());

class _CreateRentReviewNotifier extends StateNotifier<AsyncValue<void>> {
  _CreateRentReviewNotifier() : super(const AsyncData(null));

  Future<bool> create({
    required String tenancyId,
    required double currentRent,
    required double proposedRent,
    required DateTime noticeServedDate,
    required DateTime effectiveDate,
    String? notes,
  }) async {
    state = const AsyncLoading();
    try {
      await supabase.from('rent_reviews').insert({
        'tenancy_id': tenancyId,
        'current_rent': currentRent,
        'proposed_rent': proposedRent,
        'notice_served_date':
            noticeServedDate.toIso8601String().split('T')[0],
        'effective_date': effectiveDate.toIso8601String().split('T')[0],
        'status': 'notice_served',
        if (notes != null && notes.isNotEmpty) 'notes': notes,
      });
      // Also update the tenancy's next_rent_review_date
      await supabase.from('tenancies').update({
        'next_rent_review_date':
            effectiveDate.toIso8601String().split('T')[0],
      }).eq('id', tenancyId);
      state = const AsyncData(null);
      return true;
    } catch (e, st) {
      state = AsyncError(e, st);
      return false;
    }
  }
}
// ── Landlord: all Section 8 grounds ──────────────────────────────────────────

final landlordAllSection8GroundsProvider =
    FutureProvider<List<Section8Ground>>((ref) async {
  try {
    final userId = supabase.auth.currentUser?.id;
    if (userId == null) return [];
    final tenancyRows = await supabase
        .from('tenancies')
        .select('id')
        .eq('landlord_id', userId);
    final tenancyIds = (tenancyRows as List).map((r) => r['id'] as String).toList();
    if (tenancyIds.isEmpty) return [];
    final data = await supabase
        .from('section8_grounds')
        .select()
        .inFilter('tenancy_id', tenancyIds)
        .order('created_at', ascending: false);
    return (data as List)
        .map((e) => Section8Ground.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  } catch (_) {
    return [];
  }
});

// ── Landlord: all rent reviews ────────────────────────────────────────────────

final landlordAllRentReviewsProvider =
    FutureProvider<List<RentReview>>((ref) async {
  try {
    final userId = supabase.auth.currentUser?.id;
    if (userId == null) return [];
    final tenancyRows = await supabase
        .from('tenancies')
        .select('id')
        .eq('landlord_id', userId);
    final tenancyIds = (tenancyRows as List).map((r) => r['id'] as String).toList();
    if (tenancyIds.isEmpty) return [];
    final data = await supabase
        .from('rent_reviews')
        .select('*')
        .inFilter('tenancy_id', tenancyIds)
        .order('effective_date', ascending: false);
    return (data as List)
        .map((e) => RentReview.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  } catch (_) {
    return [];
  }
});

// ── Messaging: send message ───────────────────────────────────────────────────

class SendMessageNotifier extends AutoDisposeAsyncNotifier<void> {
  @override
  FutureOr<void> build() {}

  Future<void> send({
    required String tenancyId,
    required String content,
    String? senderName,
  }) async {
    // Note: this is a fire-and-forget action provider. We deliberately do NOT
    // mutate `state` here — it's auto-dispose and nothing watches it, so it can
    // be disposed during the await; writing state afterwards would throw *after*
    // the insert already succeeded and leave the caller's UI stuck. The caller
    // (message_thread) tracks its own sending state and handles errors.
    final userId = supabase.auth.currentUser?.id;
    await supabase.from('messages').insert({
      'tenancy_id': tenancyId,
      'sender_id': userId,
      'content': content,
      if (senderName != null) 'sender_name': senderName,
    });
  }
}

final sendMessageProvider =
    AutoDisposeAsyncNotifierProvider<SendMessageNotifier, void>(
  SendMessageNotifier.new,
);

// ── Messages stream ───────────────────────────────────────────────────────────

final messagesStreamProvider =
    StreamProvider.autoDispose.family<List<Message>, String>((ref, tenancyId) {
  return supabase
      .from('messages')
      .stream(primaryKey: ['id'])
      .eq('tenancy_id', tenancyId)
      .order('created_at')
      .map((data) => data
          .map((e) => Message.fromJson(Map<String, dynamic>.from(e)))
          .toList());
});

// ── Managed landlords ─────────────────────────────────────────────────────────

class ManagedLandlord {
  final String id;
  final String status;
  final String? landlordName;
  final String? landlordEmail;
  final String? invitedEmail;
  final DateTime? invitedAt;
  final DateTime? acceptedAt;
  final int? propertyCount;
  final int? tenancyCount;

  const ManagedLandlord({
    required this.id,
    required this.status,
    this.landlordName,
    this.landlordEmail,
    this.invitedEmail,
    this.invitedAt,
    this.acceptedAt,
    this.propertyCount,
    this.tenancyCount,
  });

  factory ManagedLandlord.fromJson(Map<String, dynamic> json) {
    final profile = json['landlord_profile'] as Map<String, dynamic>?;
    return ManagedLandlord(
      id:            json['id'] as String,
      status:        json['status'] as String? ?? 'pending',
      landlordName:  profile?['full_name'] as String?,
      landlordEmail: profile?['email'] as String?,
      invitedEmail:  json['invited_email'] as String?,
      invitedAt:     json['invited_at'] == null
          ? null : DateTime.tryParse(json['invited_at'] as String),
      acceptedAt:    json['accepted_at'] == null
          ? null : DateTime.tryParse(json['accepted_at'] as String),
      propertyCount: json['property_count'] as int?,
      tenancyCount:  json['tenancy_count'] as int?,
    );
  }
}

final agentManagedLandlordsProvider =
    FutureProvider.autoDispose<List<ManagedLandlord>>((ref) async {
  final user = supabase.auth.currentUser;
  if (user == null) return [];

  final data = await supabase
      .from('agency_landlords')
      .select('''
        id, status, invited_email, invited_at, accepted_at,
        landlord_profile:profiles!agency_landlords_landlord_id_fkey(full_name, email)
      ''')
      .eq('agency_id', user.id)
      .neq('status', 'revoked')
      .order('created_at', ascending: false);

  return (data as List)
      .map((e) => ManagedLandlord.fromJson(Map<String, dynamic>.from(e)))
      .toList();
});

// ── Arrears ───────────────────────────────────────────────────────────────────

final agentArrearsProvider =
    FutureProvider.autoDispose<List<Map<String, dynamic>>>((ref) async {
  final user = supabase.auth.currentUser;
  if (user == null) return [];

  final rows = await supabase
      .from('rent_payments')
      .select('''
        id, amount_due, amount_paid, due_date, status, notes,
        tenancy:tenancies!tenancy_id(
          id, address_line_1, postcode,
          tenant:profiles!tenant_id(full_name, email)
        )
      ''')
      .inFilter('status', ['missed', 'late', 'partial'])
      .order('due_date', ascending: true);

  return (rows as List)
      .map((r) => Map<String, dynamic>.from(r as Map))
      .toList();
});

// ── Inspections ───────────────────────────────────────────────────────────────

final agentInspectionsProvider =
    FutureProvider.autoDispose<List<Map<String, dynamic>>>((ref) async {
  final user = supabase.auth.currentUser;
  if (user == null) return [];

  final rows = await supabase
      .from('inspections')
      .select('''
        id, inspection_date, inspection_type, overall_condition,
        deposit_recommendation, notes, items,
        tenancy:tenancies!tenancy_id(
          id, address_line_1, postcode,
          landlord:profiles!landlord_id(full_name)
        )
      ''')
      .order('inspection_date', ascending: false);

  return (rows as List)
      .map((r) => Map<String, dynamic>.from(r as Map))
      .toList();
});

// ── Management agreements ─────────────────────────────────────────────────────

final agentAgreementsProvider =
    FutureProvider.autoDispose<List<Map<String, dynamic>>>((ref) async {
  final user = supabase.auth.currentUser;
  if (user == null) return [];

  final rows = await supabase
      .from('management_agreements')
      .select('''
        id, status, management_fee_pct, terms_text, signed_at, created_at,
        tenancy:tenancies!tenancy_id(
          id, address_line_1, postcode
        )
      ''')
      .eq('agent_profile_id', user.id)
      .order('created_at', ascending: false);

  return (rows as List)
      .map((r) => Map<String, dynamic>.from(r as Map))
      .toList();
});
