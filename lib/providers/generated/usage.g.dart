// GENERATED CODE - DO NOT MODIFY BY HAND

part of '../usage.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(usageDatabase)
final usageDatabaseProvider = UsageDatabaseProvider._();

final class UsageDatabaseProvider
    extends $FunctionalProvider<UsageDatabase, UsageDatabase, UsageDatabase>
    with $Provider<UsageDatabase> {
  UsageDatabaseProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'usageDatabaseProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$usageDatabaseHash();

  @$internal
  @override
  $ProviderElement<UsageDatabase> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  UsageDatabase create(Ref ref) {
    return usageDatabase(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(UsageDatabase value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<UsageDatabase>(value),
    );
  }
}

String _$usageDatabaseHash() => r'850a8aeb495f40382ca071393e1df6e1ec884070';

@ProviderFor(usageMeter)
final usageMeterProvider = UsageMeterProvider._();

final class UsageMeterProvider
    extends
        $FunctionalProvider<
          AsyncValue<({int limit, int used})>,
          ({int limit, int used}),
          Stream<({int limit, int used})>
        >
    with
        $FutureModifier<({int limit, int used})>,
        $StreamProvider<({int limit, int used})> {
  UsageMeterProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'usageMeterProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$usageMeterHash();

  @$internal
  @override
  $StreamProviderElement<({int limit, int used})> $createElement(
    $ProviderPointer pointer,
  ) => $StreamProviderElement(pointer);

  @override
  Stream<({int limit, int used})> create(Ref ref) {
    return usageMeter(ref);
  }
}

String _$usageMeterHash() => r'cb07fca5cf1dbdbfad737766269c9c018002a289';

@ProviderFor(usageHistory)
final usageHistoryProvider = UsageHistoryFamily._();

final class UsageHistoryProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<UsageLine>>,
          List<UsageLine>,
          Stream<List<UsageLine>>
        >
    with $FutureModifier<List<UsageLine>>, $StreamProvider<List<UsageLine>> {
  UsageHistoryProvider._({
    required UsageHistoryFamily super.from,
    required ({
      bool byApp,
      DateTime? day,
      String search,
      int page,
      String? process,
    })
    super.argument,
  }) : super(
         retry: null,
         name: r'usageHistoryProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$usageHistoryHash();

  @override
  String toString() {
    return r'usageHistoryProvider'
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
    final argument =
        this.argument
            as ({
              bool byApp,
              DateTime? day,
              String search,
              int page,
              String? process,
            });
    return usageHistory(
      ref,
      byApp: argument.byApp,
      day: argument.day,
      search: argument.search,
      page: argument.page,
      process: argument.process,
    );
  }

  @override
  bool operator ==(Object other) {
    return other is UsageHistoryProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$usageHistoryHash() => r'4ef3a06885b02db3b932dc31a290e8232f9c9ecb';

final class UsageHistoryFamily extends $Family
    with
        $FunctionalFamilyOverride<
          Stream<List<UsageLine>>,
          ({
            bool byApp,
            DateTime? day,
            String search,
            int page,
            String? process,
          })
        > {
  UsageHistoryFamily._()
    : super(
        retry: null,
        name: r'usageHistoryProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  UsageHistoryProvider call({
    required bool byApp,
    required DateTime? day,
    required String search,
    required int page,
    String? process,
  }) => UsageHistoryProvider._(
    argument: (
      byApp: byApp,
      day: day,
      search: search,
      page: page,
      process: process,
    ),
    from: this,
  );

  @override
  String toString() => r'usageHistoryProvider';
}

@ProviderFor(usageImporter)
final usageImporterProvider = UsageImporterProvider._();

final class UsageImporterProvider
    extends $FunctionalProvider<UsageImporter, UsageImporter, UsageImporter>
    with $Provider<UsageImporter> {
  UsageImporterProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'usageImporterProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$usageImporterHash();

  @$internal
  @override
  $ProviderElement<UsageImporter> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  UsageImporter create(Ref ref) {
    return usageImporter(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(UsageImporter value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<UsageImporter>(value),
    );
  }
}

String _$usageImporterHash() => r'42c6f821657ad28891f3e47b3d066a7535096335';
