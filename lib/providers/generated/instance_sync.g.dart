// GENERATED CODE - DO NOT MODIFY BY HAND

part of '../instance_sync.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(syncAppVersion)
final syncAppVersionProvider = SyncAppVersionProvider._();

final class SyncAppVersionProvider
    extends $FunctionalProvider<String, String, String>
    with $Provider<String> {
  SyncAppVersionProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'syncAppVersionProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$syncAppVersionHash();

  @$internal
  @override
  $ProviderElement<String> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  String create(Ref ref) {
    return syncAppVersion(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(String value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<String>(value),
    );
  }
}

String _$syncAppVersionHash() => r'cfa698f199adc6af01d90d31236209a7b5d0d0c9';

@ProviderFor(SyncStatus)
final syncStatusProvider = SyncStatusProvider._();

final class SyncStatusProvider extends $NotifierProvider<SyncStatus, String> {
  SyncStatusProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'syncStatusProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$syncStatusHash();

  @$internal
  @override
  SyncStatus create() => SyncStatus();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(String value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<String>(value),
    );
  }
}

String _$syncStatusHash() => r'be0aed8a1bb82a8cd58c59c3acc0420637508af4';

abstract class _$SyncStatus extends $Notifier<String> {
  String build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<String, String>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<String, String>,
              String,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

@ProviderFor(usageDestinations)
final usageDestinationsProvider = UsageDestinationsProvider._();

final class UsageDestinationsProvider
    extends $FunctionalProvider<List<String>, List<String>, List<String>>
    with $Provider<List<String>> {
  UsageDestinationsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'usageDestinationsProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$usageDestinationsHash();

  @$internal
  @override
  $ProviderElement<List<String>> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  List<String> create(Ref ref) {
    return usageDestinations(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(List<String> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<List<String>>(value),
    );
  }
}

String _$usageDestinationsHash() => r'2e7185c5a8b8ec0a7a617dfcfed4d4e8c300f896';

@ProviderFor(remoteUsageHistory)
final remoteUsageHistoryProvider = RemoteUsageHistoryFamily._();

final class RemoteUsageHistoryProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<UsageLine>>,
          List<UsageLine>,
          FutureOr<List<UsageLine>>
        >
    with $FutureModifier<List<UsageLine>>, $FutureProvider<List<UsageLine>> {
  RemoteUsageHistoryProvider._({
    required RemoteUsageHistoryFamily super.from,
    required (String, UsagePageQuery) super.argument,
  }) : super(
         retry: _noRetry,
         name: r'remoteUsageHistoryProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$remoteUsageHistoryHash();

  @override
  String toString() {
    return r'remoteUsageHistoryProvider'
        ''
        '$argument';
  }

  @$internal
  @override
  $FutureProviderElement<List<UsageLine>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<List<UsageLine>> create(Ref ref) {
    final argument = this.argument as (String, UsagePageQuery);
    return remoteUsageHistory(ref, argument.$1, argument.$2);
  }

  @override
  bool operator ==(Object other) {
    return other is RemoteUsageHistoryProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$remoteUsageHistoryHash() =>
    r'58ea9a795d365f8c9dad7e894001d432c1f71906';

final class RemoteUsageHistoryFamily extends $Family
    with
        $FunctionalFamilyOverride<
          FutureOr<List<UsageLine>>,
          (String, UsagePageQuery)
        > {
  RemoteUsageHistoryFamily._()
    : super(
        retry: _noRetry,
        name: r'remoteUsageHistoryProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  RemoteUsageHistoryProvider call(String address, UsagePageQuery query) =>
      RemoteUsageHistoryProvider._(argument: (address, query), from: this);

  @override
  String toString() => r'remoteUsageHistoryProvider';
}

@ProviderFor(InstanceSync)
final instanceSyncProvider = InstanceSyncProvider._();

final class InstanceSyncProvider
    extends $AsyncNotifierProvider<InstanceSync, SyncSettings> {
  InstanceSyncProvider._()
    : super(
        from: null,
        argument: null,
        retry: _noRetry,
        name: r'instanceSyncProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$instanceSyncHash();

  @$internal
  @override
  InstanceSync create() => InstanceSync();
}

String _$instanceSyncHash() => r'd5098eefa197897ef4a146164655aa14f3a7b7d7';

abstract class _$InstanceSync extends $AsyncNotifier<SyncSettings> {
  FutureOr<SyncSettings> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<AsyncValue<SyncSettings>, SyncSettings>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<SyncSettings>, SyncSettings>,
              AsyncValue<SyncSettings>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

@ProviderFor(syncReadPool)
final syncReadPoolProvider = SyncReadPoolProvider._();

final class SyncReadPoolProvider
    extends $FunctionalProvider<TaskPool, TaskPool, TaskPool>
    with $Provider<TaskPool> {
  SyncReadPoolProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'syncReadPoolProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$syncReadPoolHash();

  @$internal
  @override
  $ProviderElement<TaskPool> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  TaskPool create(Ref ref) {
    return syncReadPool(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(TaskPool value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<TaskPool>(value),
    );
  }
}

String _$syncReadPoolHash() => r'0c835eca2fbaf0367e19ca01b82dec85edeb1594';

@ProviderFor(syncReading)
final syncReadingProvider = SyncReadingFamily._();

final class SyncReadingProvider
    extends
        $FunctionalProvider<
          AsyncValue<SyncPreview>,
          SyncPreview,
          FutureOr<SyncPreview>
        >
    with $FutureModifier<SyncPreview>, $FutureProvider<SyncPreview> {
  SyncReadingProvider._({
    required SyncReadingFamily super.from,
    required SyncPeer super.argument,
  }) : super(
         retry: _noRetry,
         name: r'syncReadingProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$syncReadingHash();

  @override
  String toString() {
    return r'syncReadingProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<SyncPreview> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<SyncPreview> create(Ref ref) {
    final argument = this.argument as SyncPeer;
    return syncReading(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is SyncReadingProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$syncReadingHash() => r'b16ebe6d23d1ce77615d909a6954b78168ffbb8e';

final class SyncReadingFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<SyncPreview>, SyncPeer> {
  SyncReadingFamily._()
    : super(
        retry: _noRetry,
        name: r'syncReadingProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  SyncReadingProvider call(SyncPeer peer) =>
      SyncReadingProvider._(argument: peer, from: this);

  @override
  String toString() => r'syncReadingProvider';
}

@ProviderFor(syncWarningCount)
final syncWarningCountProvider = SyncWarningCountProvider._();

final class SyncWarningCountProvider extends $FunctionalProvider<int, int, int>
    with $Provider<int> {
  SyncWarningCountProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'syncWarningCountProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$syncWarningCountHash();

  @$internal
  @override
  $ProviderElement<int> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  int create(Ref ref) {
    return syncWarningCount(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(int value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<int>(value),
    );
  }
}

String _$syncWarningCountHash() => r'348e73373f9603abe3ed626bf66c830d807ee947';
