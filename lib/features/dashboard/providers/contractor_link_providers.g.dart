// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'contractor_link_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

String _$myContractorsHash() => r'7b108560fcda3864fffe7f3fa2d751c83f21bfc8';

/// See also [myContractors].
@ProviderFor(myContractors)
final myContractorsProvider =
    AutoDisposeFutureProvider<List<LinkedContractor>>.internal(
      myContractors,
      name: r'myContractorsProvider',
      debugGetCreateSourceHash:
          const bool.fromEnvironment('dart.vm.product')
              ? null
              : _$myContractorsHash,
      dependencies: null,
      allTransitiveDependencies: null,
    );

@Deprecated('Will be removed in 3.0. Use Ref instead')
// ignore: unused_element
typedef MyContractorsRef = AutoDisposeFutureProviderRef<List<LinkedContractor>>;
String _$myLandlordLinksHash() => r'd820bd3129140319b10ed3196acf9958da48a42e';

/// See also [myLandlordLinks].
@ProviderFor(myLandlordLinks)
final myLandlordLinksProvider =
    AutoDisposeFutureProvider<List<LandlordLink>>.internal(
      myLandlordLinks,
      name: r'myLandlordLinksProvider',
      debugGetCreateSourceHash:
          const bool.fromEnvironment('dart.vm.product')
              ? null
              : _$myLandlordLinksHash,
      dependencies: null,
      allTransitiveDependencies: null,
    );

@Deprecated('Will be removed in 3.0. Use Ref instead')
// ignore: unused_element
typedef MyLandlordLinksRef = AutoDisposeFutureProviderRef<List<LandlordLink>>;
String _$pendingLandlordInvitesHash() =>
    r'818a58a3c9c2cbfa34206714390dc03297869999';

/// See also [pendingLandlordInvites].
@ProviderFor(pendingLandlordInvites)
final pendingLandlordInvitesProvider =
    AutoDisposeProvider<List<LandlordLink>>.internal(
      pendingLandlordInvites,
      name: r'pendingLandlordInvitesProvider',
      debugGetCreateSourceHash:
          const bool.fromEnvironment('dart.vm.product')
              ? null
              : _$pendingLandlordInvitesHash,
      dependencies: null,
      allTransitiveDependencies: null,
    );

@Deprecated('Will be removed in 3.0. Use Ref instead')
// ignore: unused_element
typedef PendingLandlordInvitesRef = AutoDisposeProviderRef<List<LandlordLink>>;
String _$inviteContractorHash() => r'4e3ec2af44ff04735628b6714ae8128d6eddfde3';

/// See also [InviteContractor].
@ProviderFor(InviteContractor)
final inviteContractorProvider =
    AutoDisposeNotifierProvider<InviteContractor, AsyncValue<void>>.internal(
      InviteContractor.new,
      name: r'inviteContractorProvider',
      debugGetCreateSourceHash:
          const bool.fromEnvironment('dart.vm.product')
              ? null
              : _$inviteContractorHash,
      dependencies: null,
      allTransitiveDependencies: null,
    );

typedef _$InviteContractor = AutoDisposeNotifier<AsyncValue<void>>;
String _$removeContractorLinkHash() =>
    r'4802d9df86b139ffb1da239cc810250761f1091f';

/// See also [RemoveContractorLink].
@ProviderFor(RemoveContractorLink)
final removeContractorLinkProvider = AutoDisposeNotifierProvider<
  RemoveContractorLink,
  AsyncValue<void>
>.internal(
  RemoveContractorLink.new,
  name: r'removeContractorLinkProvider',
  debugGetCreateSourceHash:
      const bool.fromEnvironment('dart.vm.product')
          ? null
          : _$removeContractorLinkHash,
  dependencies: null,
  allTransitiveDependencies: null,
);

typedef _$RemoveContractorLink = AutoDisposeNotifier<AsyncValue<void>>;
String _$assignContractorHash() => r'af04c4f7f1cd9953ff1f47abe8cedeb1dad47675';

/// Hand a job straight to one of my own contractors instead of waiting for
/// someone to pick it up from the open pool.
///
/// Copied from [AssignContractor].
@ProviderFor(AssignContractor)
final assignContractorProvider =
    AutoDisposeNotifierProvider<AssignContractor, AsyncValue<void>>.internal(
      AssignContractor.new,
      name: r'assignContractorProvider',
      debugGetCreateSourceHash:
          const bool.fromEnvironment('dart.vm.product')
              ? null
              : _$assignContractorHash,
      dependencies: null,
      allTransitiveDependencies: null,
    );

typedef _$AssignContractor = AutoDisposeNotifier<AsyncValue<void>>;
String _$respondToLandlordInviteHash() =>
    r'f6c0fb496d7a8e4e312a45772621fe91c215f789';

/// See also [RespondToLandlordInvite].
@ProviderFor(RespondToLandlordInvite)
final respondToLandlordInviteProvider = AutoDisposeNotifierProvider<
  RespondToLandlordInvite,
  AsyncValue<void>
>.internal(
  RespondToLandlordInvite.new,
  name: r'respondToLandlordInviteProvider',
  debugGetCreateSourceHash:
      const bool.fromEnvironment('dart.vm.product')
          ? null
          : _$respondToLandlordInviteHash,
  dependencies: null,
  allTransitiveDependencies: null,
);

typedef _$RespondToLandlordInvite = AutoDisposeNotifier<AsyncValue<void>>;
// ignore_for_file: type=lint
// ignore_for_file: subtype_of_sealed_class, invalid_use_of_internal_member, invalid_use_of_visible_for_testing_member, deprecated_member_use_from_same_package
