// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'settings_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

String _$signOutHash() => r'c96d13402ffee5f94f97b9c9662d96349772f37f';

/// See also [signOut].
@ProviderFor(signOut)
final signOutProvider = AutoDisposeFutureProvider<void>.internal(
  signOut,
  name: r'signOutProvider',
  debugGetCreateSourceHash:
      const bool.fromEnvironment('dart.vm.product') ? null : _$signOutHash,
  dependencies: null,
  allTransitiveDependencies: null,
);

@Deprecated('Will be removed in 3.0. Use Ref instead')
// ignore: unused_element
typedef SignOutRef = AutoDisposeFutureProviderRef<void>;
String _$updateDisplayNameHash() => r'1ac04b29eb75aeea269bd1eb3db13b388d512c66';

/// See also [UpdateDisplayName].
@ProviderFor(UpdateDisplayName)
final updateDisplayNameProvider =
    AutoDisposeAsyncNotifierProvider<UpdateDisplayName, void>.internal(
      UpdateDisplayName.new,
      name: r'updateDisplayNameProvider',
      debugGetCreateSourceHash:
          const bool.fromEnvironment('dart.vm.product')
              ? null
              : _$updateDisplayNameHash,
      dependencies: null,
      allTransitiveDependencies: null,
    );

typedef _$UpdateDisplayName = AutoDisposeAsyncNotifier<void>;
String _$notificationPrefsNotifierHash() =>
    r'6ac48b8a2401714b011573dfa9de6302c5fcd18d';

/// See also [NotificationPrefsNotifier].
@ProviderFor(NotificationPrefsNotifier)
final notificationPrefsNotifierProvider = AutoDisposeAsyncNotifierProvider<
  NotificationPrefsNotifier,
  NotificationPrefs
>.internal(
  NotificationPrefsNotifier.new,
  name: r'notificationPrefsNotifierProvider',
  debugGetCreateSourceHash:
      const bool.fromEnvironment('dart.vm.product')
          ? null
          : _$notificationPrefsNotifierHash,
  dependencies: null,
  allTransitiveDependencies: null,
);

typedef _$NotificationPrefsNotifier =
    AutoDisposeAsyncNotifier<NotificationPrefs>;
String _$deleteAccountHash() => r'd674aa9623510a61ea14316c3552b08c87aa171b';

/// See also [DeleteAccount].
@ProviderFor(DeleteAccount)
final deleteAccountProvider =
    AutoDisposeAsyncNotifierProvider<DeleteAccount, void>.internal(
      DeleteAccount.new,
      name: r'deleteAccountProvider',
      debugGetCreateSourceHash:
          const bool.fromEnvironment('dart.vm.product')
              ? null
              : _$deleteAccountHash,
      dependencies: null,
      allTransitiveDependencies: null,
    );

typedef _$DeleteAccount = AutoDisposeAsyncNotifier<void>;
// ignore_for_file: type=lint
// ignore_for_file: subtype_of_sealed_class, invalid_use_of_internal_member, invalid_use_of_visible_for_testing_member, deprecated_member_use_from_same_package
