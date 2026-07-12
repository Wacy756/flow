import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:flow_app/core/supabase/supabase_client.dart';
import '../models/property_listing.dart';
import '../models/viewing.dart';

// ── ListingWithAddress ────────────────────────────────────────────────────────

class ListingWithAddress {
  final PropertyListing listing;
  final String address;
  final List<Viewing> viewings;

  const ListingWithAddress({
    required this.listing,
    required this.address,
    this.viewings = const [],
  });
}

// ── Landlord listings with address + viewings ────────────────────────────────

final landlordListingsProvider =
    FutureProvider<List<ListingWithAddress>>((ref) async {
  final userId = supabase.auth.currentUser?.id;
  if (userId == null) return [];

  final data = await supabase
      .from('property_listings')
      .select('*, properties(address_line_1, town, postcode), viewings(*)')
      .eq('landlord_id', userId)
      .order('created_at', ascending: false);

  return (data as List).map((row) {
    final map = Map<String, dynamic>.from(row as Map);
    final listing = PropertyListing.fromJson(map);
    final prop = map['properties'] as Map<String, dynamic>?;
    final address = [
      prop?['address_line_1'],
      prop?['town'],
      prop?['postcode'],
    ].whereType<String>().where((s) => s.isNotEmpty).join(', ');
    final viewingList = ((map['viewings'] as List?) ?? [])
        .map((v) => Viewing.fromJson(Map<String, dynamic>.from(v as Map)))
        .toList();
    return ListingWithAddress(
      listing: listing,
      address: address,
      viewings: viewingList,
    );
  }).toList();
});

// ── Update viewing status ─────────────────────────────────────────────────────

class UpdateViewingNotifier extends AutoDisposeAsyncNotifier<void> {
  @override
  FutureOr<void> build() {}

  Future<void> updateViewing(
      String viewingId, String listingId, String status) async {
    state = const AsyncLoading();
    try {
      await supabase
          .from('viewings')
          .update({'status': status})
          .eq('id', viewingId);
      ref.invalidate(landlordListingsProvider);
      state = const AsyncData(null);
    } catch (e, st) {
      state = AsyncError(e, st);
    }
  }
}

final updateViewingProvider =
    AutoDisposeAsyncNotifierProvider<UpdateViewingNotifier, void>(
  UpdateViewingNotifier.new,
);

// ── Listing viewings ──────────────────────────────────────────────────────────

final listingViewingsProvider =
    FutureProvider.family<List<Viewing>, String>((ref, listingId) async {
  final data = await supabase
      .from('viewings')
      .select()
      .eq('listing_id', listingId)
      .order('scheduled_at', ascending: true);
  return (data as List)
      .map((e) => Viewing.fromJson(Map<String, dynamic>.from(e as Map)))
      .toList();
});

// ── Create viewing ────────────────────────────────────────────────────────────

class CreateViewingNotifier extends AutoDisposeAsyncNotifier<void> {
  @override
  FutureOr<void> build() {}

  Future<bool> create({
    required String listingId,
    required String applicantName,
    String? applicantEmail,
    String? applicantPhone,
    required DateTime scheduledAt,
  }) async {
    state = const AsyncLoading();
    try {
      await supabase.from('viewings').insert({
        'listing_id': listingId,
        'applicant_name': applicantName,
        if (applicantEmail != null) 'applicant_email': applicantEmail,
        if (applicantPhone != null) 'applicant_phone': applicantPhone,
        'scheduled_at': scheduledAt.toIso8601String(),
        'status': 'scheduled',
      });
      ref.invalidate(listingViewingsProvider(listingId));
      ref.invalidate(landlordListingsProvider);
      state = const AsyncData(null);
      return true;
    } catch (e, st) {
      state = AsyncError(e, st);
      return false;
    }
  }
}

final createViewingProvider =
    AutoDisposeAsyncNotifierProvider<CreateViewingNotifier, void>(
  CreateViewingNotifier.new,
);
