// GENERATED CODE - DO NOT MODIFY BY HAND

part of '../usage_history.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(usageReadPool)
final usageReadPoolProvider = UsageReadPoolFamily._();

final class UsageReadPoolProvider
    extends $FunctionalProvider<TaskPool, TaskPool, TaskPool>
    with $Provider<TaskPool> {
  UsageReadPoolProvider._({
    required UsageReadPoolFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'usageReadPoolProvider',
         isAutoDispose: false,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$usageReadPoolHash();

  @override
  String toString() {
    return r'usageReadPoolProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $ProviderElement<TaskPool> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  TaskPool create(Ref ref) {
    final argument = this.argument as String;
    return usageReadPool(ref, argument);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(TaskPool value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<TaskPool>(value),
    );
  }

  @override
  bool operator ==(Object other) {
    return other is UsageReadPoolProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$usageReadPoolHash() => r'0d0745056f2afb865e635eda9b4121d52d3c5c1c';

final class UsageReadPoolFamily extends $Family
    with $FunctionalFamilyOverride<TaskPool, String> {
  UsageReadPoolFamily._()
    : super(
        retry: null,
        name: r'usageReadPoolProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: false,
      );

  UsageReadPoolProvider call(String source) =>
      UsageReadPoolProvider._(argument: source, from: this);

  @override
  String toString() => r'usageReadPoolProvider';
}

@ProviderFor(usageHistoryPeer)
final usageHistoryPeerProvider = UsageHistoryPeerFamily._();

final class UsageHistoryPeerProvider
    extends
        $FunctionalProvider<AsyncValue<SyncPeer>, SyncPeer, FutureOr<SyncPeer>>
    with $FutureModifier<SyncPeer>, $FutureProvider<SyncPeer> {
  UsageHistoryPeerProvider._({
    required UsageHistoryPeerFamily super.from,
    required String super.argument,
  }) : super(
         retry: _noRetry,
         name: r'usageHistoryPeerProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$usageHistoryPeerHash();

  @override
  String toString() {
    return r'usageHistoryPeerProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<SyncPeer> $createElement($ProviderPointer pointer) =>
      $FutureProviderElement(pointer);

  @override
  FutureOr<SyncPeer> create(Ref ref) {
    final argument = this.argument as String;
    return usageHistoryPeer(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is UsageHistoryPeerProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$usageHistoryPeerHash() => r'd4f5e17988fd3d220a5d85792f348d9a59b62347';

final class UsageHistoryPeerFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<SyncPeer>, String> {
  UsageHistoryPeerFamily._()
    : super(
        retry: _noRetry,
        name: r'usageHistoryPeerProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  UsageHistoryPeerProvider call(String source) =>
      UsageHistoryPeerProvider._(argument: source, from: this);

  @override
  String toString() => r'usageHistoryPeerProvider';
}

@ProviderFor(usageOverview)
final usageOverviewProvider = UsageOverviewFamily._();

final class UsageOverviewProvider
    extends
        $FunctionalProvider<
          AsyncValue<UsageOverview>,
          UsageOverview,
          Stream<UsageOverview>
        >
    with $FutureModifier<UsageOverview>, $StreamProvider<UsageOverview> {
  UsageOverviewProvider._({
    required UsageOverviewFamily super.from,
    required String? super.argument,
  }) : super(
         retry: _noRetry,
         name: r'usageOverviewProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$usageOverviewHash();

  @override
  String toString() {
    return r'usageOverviewProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $StreamProviderElement<UsageOverview> $createElement(
    $ProviderPointer pointer,
  ) => $StreamProviderElement(pointer);

  @override
  Stream<UsageOverview> create(Ref ref) {
    final argument = this.argument as String?;
    return usageOverview(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is UsageOverviewProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$usageOverviewHash() => r'a1f953334304853b398e3ffaa6d3b84c6f1136d2';

final class UsageOverviewFamily extends $Family
    with $FunctionalFamilyOverride<Stream<UsageOverview>, String?> {
  UsageOverviewFamily._()
    : super(
        retry: _noRetry,
        name: r'usageOverviewProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  UsageOverviewProvider call(String? source) =>
      UsageOverviewProvider._(argument: source, from: this);

  @override
  String toString() => r'usageOverviewProvider';
}

@ProviderFor(legacyUsagePage)
final legacyUsagePageProvider = LegacyUsagePageFamily._();

final class LegacyUsagePageProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<UsageLine>>,
          List<UsageLine>,
          Stream<List<UsageLine>>
        >
    with $FutureModifier<List<UsageLine>>, $StreamProvider<List<UsageLine>> {
  LegacyUsagePageProvider._({
    required LegacyUsagePageFamily super.from,
    required (String, UsagePageQuery) super.argument,
  }) : super(
         retry: _noRetry,
         name: r'legacyUsagePageProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$legacyUsagePageHash();

  @override
  String toString() {
    return r'legacyUsagePageProvider'
        ''
        '$argument';
  }

  @$internal
  @override
  $StreamProviderElement<List<UsageLine>> $createElement(
    $ProviderPointer pointer,
  ) => $StreamProviderElement(pointer);

  @override
  Stream<List<UsageLine>> create(Ref ref) {
    final argument = this.argument as (String, UsagePageQuery);
    return legacyUsagePage(ref, argument.$1, argument.$2);
  }

  @override
  bool operator ==(Object other) {
    return other is LegacyUsagePageProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$legacyUsagePageHash() => r'ba83ce378eb1ee83ef460dced65797e9ba954377';

final class LegacyUsagePageFamily extends $Family
    with
        $FunctionalFamilyOverride<
          Stream<List<UsageLine>>,
          (String, UsagePageQuery)
        > {
  LegacyUsagePageFamily._()
    : super(
        retry: _noRetry,
        name: r'legacyUsagePageProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  LegacyUsagePageProvider call(String source, UsagePageQuery query) =>
      LegacyUsagePageProvider._(argument: (source, query), from: this);

  @override
  String toString() => r'legacyUsagePageProvider';
}

@ProviderFor(usageChart)
final usageChartProvider = UsageChartFamily._();

final class UsageChartProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<UsageBin>>,
          List<UsageBin>,
          Stream<List<UsageBin>>
        >
    with $FutureModifier<List<UsageBin>>, $StreamProvider<List<UsageBin>> {
  UsageChartProvider._({
    required UsageChartFamily super.from,
    required (String?, UsageTile, String?, String, {String? domain, int count})
    super.argument,
  }) : super(
         retry: _noRetry,
         name: r'usageChartProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$usageChartHash();

  @override
  String toString() {
    return r'usageChartProvider'
        ''
        '$argument';
  }

  @$internal
  @override
  $StreamProviderElement<List<UsageBin>> $createElement(
    $ProviderPointer pointer,
  ) => $StreamProviderElement(pointer);

  @override
  Stream<List<UsageBin>> create(Ref ref) {
    final argument =
        this.argument
            as (
              String?,
              UsageTile,
              String?,
              String, {
              String? domain,
              int count,
            });
    return usageChart(
      ref,
      argument.$1,
      argument.$2,
      argument.$3,
      argument.$4,
      domain: argument.domain,
      count: argument.count,
    );
  }

  @override
  bool operator ==(Object other) {
    return other is UsageChartProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$usageChartHash() => r'7bf62955c68c6f6ecffaf3995ad4294c5aedbd12';

final class UsageChartFamily extends $Family
    with
        $FunctionalFamilyOverride<
          Stream<List<UsageBin>>,
          (String?, UsageTile, String?, String, {String? domain, int count})
        > {
  UsageChartFamily._()
    : super(
        retry: _noRetry,
        name: r'usageChartProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  UsageChartProvider call(
    String? source,
    UsageTile tile,
    String? app,
    String search, {
    String? domain,
    int count = usageTileBinCount,
  }) => UsageChartProvider._(
    argument: (source, tile, app, search, domain: domain, count: count),
    from: this,
  );

  @override
  String toString() => r'usageChartProvider';
}

@ProviderFor(usageGroups)
final usageGroupsProvider = UsageGroupsFamily._();

final class UsageGroupsProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<UsageGroup>>,
          List<UsageGroup>,
          Stream<List<UsageGroup>>
        >
    with $FutureModifier<List<UsageGroup>>, $StreamProvider<List<UsageGroup>> {
  UsageGroupsProvider._({
    required UsageGroupsFamily super.from,
    required (String?, UsageScope, bool, UsageSort, int) super.argument,
  }) : super(
         retry: _noRetry,
         name: r'usageGroupsProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$usageGroupsHash();

  @override
  String toString() {
    return r'usageGroupsProvider'
        ''
        '$argument';
  }

  @$internal
  @override
  $StreamProviderElement<List<UsageGroup>> $createElement(
    $ProviderPointer pointer,
  ) => $StreamProviderElement(pointer);

  @override
  Stream<List<UsageGroup>> create(Ref ref) {
    final argument =
        this.argument as (String?, UsageScope, bool, UsageSort, int);
    return usageGroups(
      ref,
      argument.$1,
      argument.$2,
      argument.$3,
      argument.$4,
      argument.$5,
    );
  }

  @override
  bool operator ==(Object other) {
    return other is UsageGroupsProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$usageGroupsHash() => r'3e73373c92a3c029d4bab2d2aaacf8f03a117151';

final class UsageGroupsFamily extends $Family
    with
        $FunctionalFamilyOverride<
          Stream<List<UsageGroup>>,
          (String?, UsageScope, bool, UsageSort, int)
        > {
  UsageGroupsFamily._()
    : super(
        retry: _noRetry,
        name: r'usageGroupsProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  UsageGroupsProvider call(
    String? source,
    UsageScope scope,
    bool byApp,
    UsageSort sort,
    int page,
  ) => UsageGroupsProvider._(
    argument: (source, scope, byApp, sort, page),
    from: this,
  );

  @override
  String toString() => r'usageGroupsProvider';
}

@ProviderFor(usageDomainConnections)
final usageDomainConnectionsProvider = UsageDomainConnectionsFamily._();

final class UsageDomainConnectionsProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<UsageLine>>,
          List<UsageLine>,
          Stream<List<UsageLine>>
        >
    with $FutureModifier<List<UsageLine>>, $StreamProvider<List<UsageLine>> {
  UsageDomainConnectionsProvider._({
    required UsageDomainConnectionsFamily super.from,
    required (String?, UsageScope, String, int) super.argument,
  }) : super(
         retry: _noRetry,
         name: r'usageDomainConnectionsProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$usageDomainConnectionsHash();

  @override
  String toString() {
    return r'usageDomainConnectionsProvider'
        ''
        '$argument';
  }

  @$internal
  @override
  $StreamProviderElement<List<UsageLine>> $createElement(
    $ProviderPointer pointer,
  ) => $StreamProviderElement(pointer);

  @override
  Stream<List<UsageLine>> create(Ref ref) {
    final argument = this.argument as (String?, UsageScope, String, int);
    return usageDomainConnections(
      ref,
      argument.$1,
      argument.$2,
      argument.$3,
      argument.$4,
    );
  }

  @override
  bool operator ==(Object other) {
    return other is UsageDomainConnectionsProvider &&
        other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$usageDomainConnectionsHash() =>
    r'4f79ac93b252d143a08fe6c41386b262ec29e289';

final class UsageDomainConnectionsFamily extends $Family
    with
        $FunctionalFamilyOverride<
          Stream<List<UsageLine>>,
          (String?, UsageScope, String, int)
        > {
  UsageDomainConnectionsFamily._()
    : super(
        retry: _noRetry,
        name: r'usageDomainConnectionsProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  UsageDomainConnectionsProvider call(
    String? source,
    UsageScope scope,
    String domain,
    int page,
  ) => UsageDomainConnectionsProvider._(
    argument: (source, scope, domain, page),
    from: this,
  );

  @override
  String toString() => r'usageDomainConnectionsProvider';
}
