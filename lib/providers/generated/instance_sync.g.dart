// GENERATED CODE - DO NOT MODIFY BY HAND

part of '../instance_sync.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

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

String _$instanceSyncHash() => r'575c7d9485ce3e96c449d60735250f55b4dea80f';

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
