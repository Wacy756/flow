// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'contractor_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

String _$contractorJobReportsHash() =>
    r'82c4d78d07283e4e5c4728cc69eb46f157c6674c';

/// Copied from Dart SDK
class _SystemHash {
  _SystemHash._();

  static int combine(int hash, int value) {
    // ignore: parameter_assignments
    hash = 0x1fffffff & (hash + value);
    // ignore: parameter_assignments
    hash = 0x1fffffff & (hash + ((0x0007ffff & hash) << 10));
    return hash ^ (hash >> 6);
  }

  static int finish(int hash) {
    // ignore: parameter_assignments
    hash = 0x1fffffff & (hash + ((0x03ffffff & hash) << 3));
    // ignore: parameter_assignments
    hash = hash ^ (hash >> 11);
    return 0x1fffffff & (hash + ((0x00003fff & hash) << 15));
  }
}

/// See also [contractorJobReports].
@ProviderFor(contractorJobReports)
const contractorJobReportsProvider = ContractorJobReportsFamily();

/// See also [contractorJobReports].
class ContractorJobReportsFamily extends Family<AsyncValue<List<JobReport>>> {
  /// See also [contractorJobReports].
  const ContractorJobReportsFamily();

  /// See also [contractorJobReports].
  ContractorJobReportsProvider call(String jobId) {
    return ContractorJobReportsProvider(jobId);
  }

  @override
  ContractorJobReportsProvider getProviderOverride(
    covariant ContractorJobReportsProvider provider,
  ) {
    return call(provider.jobId);
  }

  static const Iterable<ProviderOrFamily>? _dependencies = null;

  @override
  Iterable<ProviderOrFamily>? get dependencies => _dependencies;

  static const Iterable<ProviderOrFamily>? _allTransitiveDependencies = null;

  @override
  Iterable<ProviderOrFamily>? get allTransitiveDependencies =>
      _allTransitiveDependencies;

  @override
  String? get name => r'contractorJobReportsProvider';
}

/// See also [contractorJobReports].
class ContractorJobReportsProvider
    extends AutoDisposeFutureProvider<List<JobReport>> {
  /// See also [contractorJobReports].
  ContractorJobReportsProvider(String jobId)
    : this._internal(
        (ref) => contractorJobReports(ref as ContractorJobReportsRef, jobId),
        from: contractorJobReportsProvider,
        name: r'contractorJobReportsProvider',
        debugGetCreateSourceHash:
            const bool.fromEnvironment('dart.vm.product')
                ? null
                : _$contractorJobReportsHash,
        dependencies: ContractorJobReportsFamily._dependencies,
        allTransitiveDependencies:
            ContractorJobReportsFamily._allTransitiveDependencies,
        jobId: jobId,
      );

  ContractorJobReportsProvider._internal(
    super._createNotifier, {
    required super.name,
    required super.dependencies,
    required super.allTransitiveDependencies,
    required super.debugGetCreateSourceHash,
    required super.from,
    required this.jobId,
  }) : super.internal();

  final String jobId;

  @override
  Override overrideWith(
    FutureOr<List<JobReport>> Function(ContractorJobReportsRef provider) create,
  ) {
    return ProviderOverride(
      origin: this,
      override: ContractorJobReportsProvider._internal(
        (ref) => create(ref as ContractorJobReportsRef),
        from: from,
        name: null,
        dependencies: null,
        allTransitiveDependencies: null,
        debugGetCreateSourceHash: null,
        jobId: jobId,
      ),
    );
  }

  @override
  AutoDisposeFutureProviderElement<List<JobReport>> createElement() {
    return _ContractorJobReportsProviderElement(this);
  }

  @override
  bool operator ==(Object other) {
    return other is ContractorJobReportsProvider && other.jobId == jobId;
  }

  @override
  int get hashCode {
    var hash = _SystemHash.combine(0, runtimeType.hashCode);
    hash = _SystemHash.combine(hash, jobId.hashCode);

    return _SystemHash.finish(hash);
  }
}

@Deprecated('Will be removed in 3.0. Use Ref instead')
// ignore: unused_element
mixin ContractorJobReportsRef on AutoDisposeFutureProviderRef<List<JobReport>> {
  /// The parameter `jobId` of this provider.
  String get jobId;
}

class _ContractorJobReportsProviderElement
    extends AutoDisposeFutureProviderElement<List<JobReport>>
    with ContractorJobReportsRef {
  _ContractorJobReportsProviderElement(super.provider);

  @override
  String get jobId => (origin as ContractorJobReportsProvider).jobId;
}

String _$contractorRatingsHash() => r'010db4b6e014a2cb88ec9caeb265ad16e483ee47';

/// See also [contractorRatings].
@ProviderFor(contractorRatings)
final contractorRatingsProvider =
    AutoDisposeFutureProvider<List<ContractorRating>>.internal(
      contractorRatings,
      name: r'contractorRatingsProvider',
      debugGetCreateSourceHash:
          const bool.fromEnvironment('dart.vm.product')
              ? null
              : _$contractorRatingsHash,
      dependencies: null,
      allTransitiveDependencies: null,
    );

@Deprecated('Will be removed in 3.0. Use Ref instead')
// ignore: unused_element
typedef ContractorRatingsRef =
    AutoDisposeFutureProviderRef<List<ContractorRating>>;
String _$contractorTermsAcceptedHash() =>
    r'fb33799ac738290a408336909595ca596170fee7';

/// See also [contractorTermsAccepted].
@ProviderFor(contractorTermsAccepted)
final contractorTermsAcceptedProvider =
    AutoDisposeFutureProvider<bool>.internal(
      contractorTermsAccepted,
      name: r'contractorTermsAcceptedProvider',
      debugGetCreateSourceHash:
          const bool.fromEnvironment('dart.vm.product')
              ? null
              : _$contractorTermsAcceptedHash,
      dependencies: null,
      allTransitiveDependencies: null,
    );

@Deprecated('Will be removed in 3.0. Use Ref instead')
// ignore: unused_element
typedef ContractorTermsAcceptedRef = AutoDisposeFutureProviderRef<bool>;
String _$jobSettlementsHash() => r'868d51eb2610946d5a0e4e79de61eb04515f095d';

/// Settlement records keyed by job id.
///
/// Deliberately takes no arguments. A `List<String>` family parameter would
/// break Riverpod caching — Dart lists compare by identity, so every rebuild
/// would create a fresh provider and refetch in a loop. RLS on payout_releases
/// already limits these rows to jobs the caller is a party to, so fetching
/// "mine" and indexing by job is both cheaper and correct.
///
/// Copied from [jobSettlements].
@ProviderFor(jobSettlements)
final jobSettlementsProvider =
    AutoDisposeFutureProvider<Map<String, JobSettlement>>.internal(
      jobSettlements,
      name: r'jobSettlementsProvider',
      debugGetCreateSourceHash:
          const bool.fromEnvironment('dart.vm.product')
              ? null
              : _$jobSettlementsHash,
      dependencies: null,
      allTransitiveDependencies: null,
    );

@Deprecated('Will be removed in 3.0. Use Ref instead')
// ignore: unused_element
typedef JobSettlementsRef =
    AutoDisposeFutureProviderRef<Map<String, JobSettlement>>;
String _$contractorCertificationsHash() =>
    r'f1c8fd4249fb19dc5748a0cf530ca63e208b5bb4';

/// See also [contractorCertifications].
@ProviderFor(contractorCertifications)
final contractorCertificationsProvider =
    AutoDisposeFutureProvider<List<ContractorCertification>>.internal(
      contractorCertifications,
      name: r'contractorCertificationsProvider',
      debugGetCreateSourceHash:
          const bool.fromEnvironment('dart.vm.product')
              ? null
              : _$contractorCertificationsHash,
      dependencies: null,
      allTransitiveDependencies: null,
    );

@Deprecated('Will be removed in 3.0. Use Ref instead')
// ignore: unused_element
typedef ContractorCertificationsRef =
    AutoDisposeFutureProviderRef<List<ContractorCertification>>;
String _$submitJobReportHash() => r'09b3eae2aff93a7fa65028f11100a15f468017b6';

/// See also [SubmitJobReport].
@ProviderFor(SubmitJobReport)
final submitJobReportProvider =
    AutoDisposeNotifierProvider<SubmitJobReport, AsyncValue<void>>.internal(
      SubmitJobReport.new,
      name: r'submitJobReportProvider',
      debugGetCreateSourceHash:
          const bool.fromEnvironment('dart.vm.product')
              ? null
              : _$submitJobReportHash,
      dependencies: null,
      allTransitiveDependencies: null,
    );

typedef _$SubmitJobReport = AutoDisposeNotifier<AsyncValue<void>>;
String _$acceptContractorTermsHash() =>
    r'632f0d932d8c9439dbc4ddd96dcbe1cb91b3b0e3';

/// See also [AcceptContractorTerms].
@ProviderFor(AcceptContractorTerms)
final acceptContractorTermsProvider = AutoDisposeNotifierProvider<
  AcceptContractorTerms,
  AsyncValue<void>
>.internal(
  AcceptContractorTerms.new,
  name: r'acceptContractorTermsProvider',
  debugGetCreateSourceHash:
      const bool.fromEnvironment('dart.vm.product')
          ? null
          : _$acceptContractorTermsHash,
  dependencies: null,
  allTransitiveDependencies: null,
);

typedef _$AcceptContractorTerms = AutoDisposeNotifier<AsyncValue<void>>;
String _$reviewJobReportHash() => r'58db0d40421014b40d72412000932e665f6989d0';

/// See also [ReviewJobReport].
@ProviderFor(ReviewJobReport)
final reviewJobReportProvider =
    AutoDisposeNotifierProvider<ReviewJobReport, AsyncValue<void>>.internal(
      ReviewJobReport.new,
      name: r'reviewJobReportProvider',
      debugGetCreateSourceHash:
          const bool.fromEnvironment('dart.vm.product')
              ? null
              : _$reviewJobReportHash,
      dependencies: null,
      allTransitiveDependencies: null,
    );

typedef _$ReviewJobReport = AutoDisposeNotifier<AsyncValue<void>>;
String _$markPayoutSettledHash() => r'91805b9f305787e65be4e8fe636558fd73f57eba';

/// Landlord records that they have genuinely paid the contractor, off-platform.
///
/// Copied from [MarkPayoutSettled].
@ProviderFor(MarkPayoutSettled)
final markPayoutSettledProvider =
    AutoDisposeNotifierProvider<MarkPayoutSettled, AsyncValue<void>>.internal(
      MarkPayoutSettled.new,
      name: r'markPayoutSettledProvider',
      debugGetCreateSourceHash:
          const bool.fromEnvironment('dart.vm.product')
              ? null
              : _$markPayoutSettledHash,
      dependencies: null,
      allTransitiveDependencies: null,
    );

typedef _$MarkPayoutSettled = AutoDisposeNotifier<AsyncValue<void>>;
String _$submitCertificationHash() =>
    r'8c2a44ba18f07390bf343dd0d52b1f7f087494f8';

/// See also [SubmitCertification].
@ProviderFor(SubmitCertification)
final submitCertificationProvider =
    AutoDisposeNotifierProvider<SubmitCertification, AsyncValue<void>>.internal(
      SubmitCertification.new,
      name: r'submitCertificationProvider',
      debugGetCreateSourceHash:
          const bool.fromEnvironment('dart.vm.product')
              ? null
              : _$submitCertificationHash,
      dependencies: null,
      allTransitiveDependencies: null,
    );

typedef _$SubmitCertification = AutoDisposeNotifier<AsyncValue<void>>;
String _$submitContractorRatingHash() =>
    r'90f27ca02b1d001d2f6ed406eae140e26c134a2d';

/// See also [SubmitContractorRating].
@ProviderFor(SubmitContractorRating)
final submitContractorRatingProvider = AutoDisposeNotifierProvider<
  SubmitContractorRating,
  AsyncValue<void>
>.internal(
  SubmitContractorRating.new,
  name: r'submitContractorRatingProvider',
  debugGetCreateSourceHash:
      const bool.fromEnvironment('dart.vm.product')
          ? null
          : _$submitContractorRatingHash,
  dependencies: null,
  allTransitiveDependencies: null,
);

typedef _$SubmitContractorRating = AutoDisposeNotifier<AsyncValue<void>>;
String _$submitDisputeResponseHash() =>
    r'93591c74abf02df0d2c777482e0c27014297dda3';

/// See also [SubmitDisputeResponse].
@ProviderFor(SubmitDisputeResponse)
final submitDisputeResponseProvider = AutoDisposeNotifierProvider<
  SubmitDisputeResponse,
  AsyncValue<void>
>.internal(
  SubmitDisputeResponse.new,
  name: r'submitDisputeResponseProvider',
  debugGetCreateSourceHash:
      const bool.fromEnvironment('dart.vm.product')
          ? null
          : _$submitDisputeResponseHash,
  dependencies: null,
  allTransitiveDependencies: null,
);

typedef _$SubmitDisputeResponse = AutoDisposeNotifier<AsyncValue<void>>;
// ignore_for_file: type=lint
// ignore_for_file: subtype_of_sealed_class, invalid_use_of_internal_member, invalid_use_of_visible_for_testing_member, deprecated_member_use_from_same_package
