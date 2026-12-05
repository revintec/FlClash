// GENERATED CODE - DO NOT MODIFY BY HAND

part of '../usage.dart';

// ignore_for_file: type=lint
class UsageConnections extends Table
    with TableInfo<UsageConnections, UsageConnection> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  UsageConnections(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL PRIMARY KEY',
  );
  static const VerificationMeta _startedMeta = const VerificationMeta(
    'started',
  );
  late final GeneratedColumn<int> started = GeneratedColumn<int>(
    'started',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _seenMeta = const VerificationMeta('seen');
  late final GeneratedColumn<int> seen = GeneratedColumn<int>(
    'seen',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _appMeta = const VerificationMeta('app');
  late final GeneratedColumn<String> app = GeneratedColumn<String>(
    'app',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _hostMeta = const VerificationMeta('host');
  late final GeneratedColumn<String> host = GeneratedColumn<String>(
    'host',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _sourceMeta = const VerificationMeta('source');
  late final GeneratedColumn<String> source = GeneratedColumn<String>(
    'source',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _portMeta = const VerificationMeta('port');
  late final GeneratedColumn<int> port = GeneratedColumn<int>(
    'port',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _networkMeta = const VerificationMeta(
    'network',
  );
  late final GeneratedColumn<String> network = GeneratedColumn<String>(
    'network',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _outboundMeta = const VerificationMeta(
    'outbound',
  );
  late final GeneratedColumn<String> outbound = GeneratedColumn<String>(
    'outbound',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _ruleMeta = const VerificationMeta('rule');
  late final GeneratedColumn<String> rule = GeneratedColumn<String>(
    'rule',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _profileMeta = const VerificationMeta(
    'profile',
  );
  late final GeneratedColumn<String> profile = GeneratedColumn<String>(
    'profile',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _proxiedMeta = const VerificationMeta(
    'proxied',
  );
  late final GeneratedColumn<int> proxied = GeneratedColumn<int>(
    'proxied',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _auxiliaryMeta = const VerificationMeta(
    'auxiliary',
  );
  late final GeneratedColumn<int> auxiliary = GeneratedColumn<int>(
    'auxiliary',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _upMeta = const VerificationMeta('up');
  late final GeneratedColumn<int> up = GeneratedColumn<int>(
    'up',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _downMeta = const VerificationMeta('down');
  late final GeneratedColumn<int> down = GeneratedColumn<int>(
    'down',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _closedMeta = const VerificationMeta('closed');
  late final GeneratedColumn<int> closed = GeneratedColumn<int>(
    'closed',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _failureMeta = const VerificationMeta(
    'failure',
  );
  late final GeneratedColumn<String> failure = GeneratedColumn<String>(
    'failure',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    started,
    seen,
    app,
    host,
    source,
    port,
    network,
    outbound,
    rule,
    profile,
    proxied,
    auxiliary,
    up,
    down,
    closed,
    failure,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'usage_connections';
  @override
  VerificationContext validateIntegrity(
    Insertable<UsageConnection> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('started')) {
      context.handle(
        _startedMeta,
        started.isAcceptableOrUnknown(data['started']!, _startedMeta),
      );
    } else if (isInserting) {
      context.missing(_startedMeta);
    }
    if (data.containsKey('seen')) {
      context.handle(
        _seenMeta,
        seen.isAcceptableOrUnknown(data['seen']!, _seenMeta),
      );
    } else if (isInserting) {
      context.missing(_seenMeta);
    }
    if (data.containsKey('app')) {
      context.handle(
        _appMeta,
        app.isAcceptableOrUnknown(data['app']!, _appMeta),
      );
    } else if (isInserting) {
      context.missing(_appMeta);
    }
    if (data.containsKey('host')) {
      context.handle(
        _hostMeta,
        host.isAcceptableOrUnknown(data['host']!, _hostMeta),
      );
    } else if (isInserting) {
      context.missing(_hostMeta);
    }
    if (data.containsKey('source')) {
      context.handle(
        _sourceMeta,
        source.isAcceptableOrUnknown(data['source']!, _sourceMeta),
      );
    } else if (isInserting) {
      context.missing(_sourceMeta);
    }
    if (data.containsKey('port')) {
      context.handle(
        _portMeta,
        port.isAcceptableOrUnknown(data['port']!, _portMeta),
      );
    } else if (isInserting) {
      context.missing(_portMeta);
    }
    if (data.containsKey('network')) {
      context.handle(
        _networkMeta,
        network.isAcceptableOrUnknown(data['network']!, _networkMeta),
      );
    } else if (isInserting) {
      context.missing(_networkMeta);
    }
    if (data.containsKey('outbound')) {
      context.handle(
        _outboundMeta,
        outbound.isAcceptableOrUnknown(data['outbound']!, _outboundMeta),
      );
    } else if (isInserting) {
      context.missing(_outboundMeta);
    }
    if (data.containsKey('rule')) {
      context.handle(
        _ruleMeta,
        rule.isAcceptableOrUnknown(data['rule']!, _ruleMeta),
      );
    } else if (isInserting) {
      context.missing(_ruleMeta);
    }
    if (data.containsKey('profile')) {
      context.handle(
        _profileMeta,
        profile.isAcceptableOrUnknown(data['profile']!, _profileMeta),
      );
    } else if (isInserting) {
      context.missing(_profileMeta);
    }
    if (data.containsKey('proxied')) {
      context.handle(
        _proxiedMeta,
        proxied.isAcceptableOrUnknown(data['proxied']!, _proxiedMeta),
      );
    } else if (isInserting) {
      context.missing(_proxiedMeta);
    }
    if (data.containsKey('auxiliary')) {
      context.handle(
        _auxiliaryMeta,
        auxiliary.isAcceptableOrUnknown(data['auxiliary']!, _auxiliaryMeta),
      );
    } else if (isInserting) {
      context.missing(_auxiliaryMeta);
    }
    if (data.containsKey('up')) {
      context.handle(_upMeta, up.isAcceptableOrUnknown(data['up']!, _upMeta));
    } else if (isInserting) {
      context.missing(_upMeta);
    }
    if (data.containsKey('down')) {
      context.handle(
        _downMeta,
        down.isAcceptableOrUnknown(data['down']!, _downMeta),
      );
    } else if (isInserting) {
      context.missing(_downMeta);
    }
    if (data.containsKey('closed')) {
      context.handle(
        _closedMeta,
        closed.isAcceptableOrUnknown(data['closed']!, _closedMeta),
      );
    } else if (isInserting) {
      context.missing(_closedMeta);
    }
    if (data.containsKey('failure')) {
      context.handle(
        _failureMeta,
        failure.isAcceptableOrUnknown(data['failure']!, _failureMeta),
      );
    } else if (isInserting) {
      context.missing(_failureMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  UsageConnection map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return UsageConnection(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      started: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}started'],
      )!,
      seen: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}seen'],
      )!,
      app: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}app'],
      )!,
      host: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}host'],
      )!,
      source: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}source'],
      )!,
      port: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}port'],
      )!,
      network: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}network'],
      )!,
      outbound: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}outbound'],
      )!,
      rule: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}rule'],
      )!,
      profile: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}profile'],
      )!,
      proxied: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}proxied'],
      )!,
      auxiliary: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}auxiliary'],
      )!,
      up: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}up'],
      )!,
      down: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}down'],
      )!,
      closed: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}closed'],
      )!,
      failure: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}failure'],
      )!,
    );
  }

  @override
  UsageConnections createAlias(String alias) {
    return UsageConnections(attachedDatabase, alias);
  }

  @override
  bool get dontWriteConstraints => true;
}

class UsageConnection extends DataClass implements Insertable<UsageConnection> {
  final String id;
  final int started;
  final int seen;
  final String app;
  final String host;
  final String source;
  final int port;
  final String network;
  final String outbound;
  final String rule;
  final String profile;
  final int proxied;
  final int auxiliary;
  final int up;
  final int down;
  final int closed;
  final String failure;
  const UsageConnection({
    required this.id,
    required this.started,
    required this.seen,
    required this.app,
    required this.host,
    required this.source,
    required this.port,
    required this.network,
    required this.outbound,
    required this.rule,
    required this.profile,
    required this.proxied,
    required this.auxiliary,
    required this.up,
    required this.down,
    required this.closed,
    required this.failure,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['started'] = Variable<int>(started);
    map['seen'] = Variable<int>(seen);
    map['app'] = Variable<String>(app);
    map['host'] = Variable<String>(host);
    map['source'] = Variable<String>(source);
    map['port'] = Variable<int>(port);
    map['network'] = Variable<String>(network);
    map['outbound'] = Variable<String>(outbound);
    map['rule'] = Variable<String>(rule);
    map['profile'] = Variable<String>(profile);
    map['proxied'] = Variable<int>(proxied);
    map['auxiliary'] = Variable<int>(auxiliary);
    map['up'] = Variable<int>(up);
    map['down'] = Variable<int>(down);
    map['closed'] = Variable<int>(closed);
    map['failure'] = Variable<String>(failure);
    return map;
  }

  UsageConnectionsCompanion toCompanion(bool nullToAbsent) {
    return UsageConnectionsCompanion(
      id: Value(id),
      started: Value(started),
      seen: Value(seen),
      app: Value(app),
      host: Value(host),
      source: Value(source),
      port: Value(port),
      network: Value(network),
      outbound: Value(outbound),
      rule: Value(rule),
      profile: Value(profile),
      proxied: Value(proxied),
      auxiliary: Value(auxiliary),
      up: Value(up),
      down: Value(down),
      closed: Value(closed),
      failure: Value(failure),
    );
  }

  factory UsageConnection.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return UsageConnection(
      id: serializer.fromJson<String>(json['id']),
      started: serializer.fromJson<int>(json['started']),
      seen: serializer.fromJson<int>(json['seen']),
      app: serializer.fromJson<String>(json['app']),
      host: serializer.fromJson<String>(json['host']),
      source: serializer.fromJson<String>(json['source']),
      port: serializer.fromJson<int>(json['port']),
      network: serializer.fromJson<String>(json['network']),
      outbound: serializer.fromJson<String>(json['outbound']),
      rule: serializer.fromJson<String>(json['rule']),
      profile: serializer.fromJson<String>(json['profile']),
      proxied: serializer.fromJson<int>(json['proxied']),
      auxiliary: serializer.fromJson<int>(json['auxiliary']),
      up: serializer.fromJson<int>(json['up']),
      down: serializer.fromJson<int>(json['down']),
      closed: serializer.fromJson<int>(json['closed']),
      failure: serializer.fromJson<String>(json['failure']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'started': serializer.toJson<int>(started),
      'seen': serializer.toJson<int>(seen),
      'app': serializer.toJson<String>(app),
      'host': serializer.toJson<String>(host),
      'source': serializer.toJson<String>(source),
      'port': serializer.toJson<int>(port),
      'network': serializer.toJson<String>(network),
      'outbound': serializer.toJson<String>(outbound),
      'rule': serializer.toJson<String>(rule),
      'profile': serializer.toJson<String>(profile),
      'proxied': serializer.toJson<int>(proxied),
      'auxiliary': serializer.toJson<int>(auxiliary),
      'up': serializer.toJson<int>(up),
      'down': serializer.toJson<int>(down),
      'closed': serializer.toJson<int>(closed),
      'failure': serializer.toJson<String>(failure),
    };
  }

  UsageConnection copyWith({
    String? id,
    int? started,
    int? seen,
    String? app,
    String? host,
    String? source,
    int? port,
    String? network,
    String? outbound,
    String? rule,
    String? profile,
    int? proxied,
    int? auxiliary,
    int? up,
    int? down,
    int? closed,
    String? failure,
  }) => UsageConnection(
    id: id ?? this.id,
    started: started ?? this.started,
    seen: seen ?? this.seen,
    app: app ?? this.app,
    host: host ?? this.host,
    source: source ?? this.source,
    port: port ?? this.port,
    network: network ?? this.network,
    outbound: outbound ?? this.outbound,
    rule: rule ?? this.rule,
    profile: profile ?? this.profile,
    proxied: proxied ?? this.proxied,
    auxiliary: auxiliary ?? this.auxiliary,
    up: up ?? this.up,
    down: down ?? this.down,
    closed: closed ?? this.closed,
    failure: failure ?? this.failure,
  );
  UsageConnection copyWithCompanion(UsageConnectionsCompanion data) {
    return UsageConnection(
      id: data.id.present ? data.id.value : this.id,
      started: data.started.present ? data.started.value : this.started,
      seen: data.seen.present ? data.seen.value : this.seen,
      app: data.app.present ? data.app.value : this.app,
      host: data.host.present ? data.host.value : this.host,
      source: data.source.present ? data.source.value : this.source,
      port: data.port.present ? data.port.value : this.port,
      network: data.network.present ? data.network.value : this.network,
      outbound: data.outbound.present ? data.outbound.value : this.outbound,
      rule: data.rule.present ? data.rule.value : this.rule,
      profile: data.profile.present ? data.profile.value : this.profile,
      proxied: data.proxied.present ? data.proxied.value : this.proxied,
      auxiliary: data.auxiliary.present ? data.auxiliary.value : this.auxiliary,
      up: data.up.present ? data.up.value : this.up,
      down: data.down.present ? data.down.value : this.down,
      closed: data.closed.present ? data.closed.value : this.closed,
      failure: data.failure.present ? data.failure.value : this.failure,
    );
  }

  @override
  String toString() {
    return (StringBuffer('UsageConnection(')
          ..write('id: $id, ')
          ..write('started: $started, ')
          ..write('seen: $seen, ')
          ..write('app: $app, ')
          ..write('host: $host, ')
          ..write('source: $source, ')
          ..write('port: $port, ')
          ..write('network: $network, ')
          ..write('outbound: $outbound, ')
          ..write('rule: $rule, ')
          ..write('profile: $profile, ')
          ..write('proxied: $proxied, ')
          ..write('auxiliary: $auxiliary, ')
          ..write('up: $up, ')
          ..write('down: $down, ')
          ..write('closed: $closed, ')
          ..write('failure: $failure')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    started,
    seen,
    app,
    host,
    source,
    port,
    network,
    outbound,
    rule,
    profile,
    proxied,
    auxiliary,
    up,
    down,
    closed,
    failure,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is UsageConnection &&
          other.id == this.id &&
          other.started == this.started &&
          other.seen == this.seen &&
          other.app == this.app &&
          other.host == this.host &&
          other.source == this.source &&
          other.port == this.port &&
          other.network == this.network &&
          other.outbound == this.outbound &&
          other.rule == this.rule &&
          other.profile == this.profile &&
          other.proxied == this.proxied &&
          other.auxiliary == this.auxiliary &&
          other.up == this.up &&
          other.down == this.down &&
          other.closed == this.closed &&
          other.failure == this.failure);
}

class UsageConnectionsCompanion extends UpdateCompanion<UsageConnection> {
  final Value<String> id;
  final Value<int> started;
  final Value<int> seen;
  final Value<String> app;
  final Value<String> host;
  final Value<String> source;
  final Value<int> port;
  final Value<String> network;
  final Value<String> outbound;
  final Value<String> rule;
  final Value<String> profile;
  final Value<int> proxied;
  final Value<int> auxiliary;
  final Value<int> up;
  final Value<int> down;
  final Value<int> closed;
  final Value<String> failure;
  final Value<int> rowid;
  const UsageConnectionsCompanion({
    this.id = const Value.absent(),
    this.started = const Value.absent(),
    this.seen = const Value.absent(),
    this.app = const Value.absent(),
    this.host = const Value.absent(),
    this.source = const Value.absent(),
    this.port = const Value.absent(),
    this.network = const Value.absent(),
    this.outbound = const Value.absent(),
    this.rule = const Value.absent(),
    this.profile = const Value.absent(),
    this.proxied = const Value.absent(),
    this.auxiliary = const Value.absent(),
    this.up = const Value.absent(),
    this.down = const Value.absent(),
    this.closed = const Value.absent(),
    this.failure = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  UsageConnectionsCompanion.insert({
    required String id,
    required int started,
    required int seen,
    required String app,
    required String host,
    required String source,
    required int port,
    required String network,
    required String outbound,
    required String rule,
    required String profile,
    required int proxied,
    required int auxiliary,
    required int up,
    required int down,
    required int closed,
    required String failure,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       started = Value(started),
       seen = Value(seen),
       app = Value(app),
       host = Value(host),
       source = Value(source),
       port = Value(port),
       network = Value(network),
       outbound = Value(outbound),
       rule = Value(rule),
       profile = Value(profile),
       proxied = Value(proxied),
       auxiliary = Value(auxiliary),
       up = Value(up),
       down = Value(down),
       closed = Value(closed),
       failure = Value(failure);
  static Insertable<UsageConnection> custom({
    Expression<String>? id,
    Expression<int>? started,
    Expression<int>? seen,
    Expression<String>? app,
    Expression<String>? host,
    Expression<String>? source,
    Expression<int>? port,
    Expression<String>? network,
    Expression<String>? outbound,
    Expression<String>? rule,
    Expression<String>? profile,
    Expression<int>? proxied,
    Expression<int>? auxiliary,
    Expression<int>? up,
    Expression<int>? down,
    Expression<int>? closed,
    Expression<String>? failure,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (started != null) 'started': started,
      if (seen != null) 'seen': seen,
      if (app != null) 'app': app,
      if (host != null) 'host': host,
      if (source != null) 'source': source,
      if (port != null) 'port': port,
      if (network != null) 'network': network,
      if (outbound != null) 'outbound': outbound,
      if (rule != null) 'rule': rule,
      if (profile != null) 'profile': profile,
      if (proxied != null) 'proxied': proxied,
      if (auxiliary != null) 'auxiliary': auxiliary,
      if (up != null) 'up': up,
      if (down != null) 'down': down,
      if (closed != null) 'closed': closed,
      if (failure != null) 'failure': failure,
      if (rowid != null) 'rowid': rowid,
    });
  }

  UsageConnectionsCompanion copyWith({
    Value<String>? id,
    Value<int>? started,
    Value<int>? seen,
    Value<String>? app,
    Value<String>? host,
    Value<String>? source,
    Value<int>? port,
    Value<String>? network,
    Value<String>? outbound,
    Value<String>? rule,
    Value<String>? profile,
    Value<int>? proxied,
    Value<int>? auxiliary,
    Value<int>? up,
    Value<int>? down,
    Value<int>? closed,
    Value<String>? failure,
    Value<int>? rowid,
  }) {
    return UsageConnectionsCompanion(
      id: id ?? this.id,
      started: started ?? this.started,
      seen: seen ?? this.seen,
      app: app ?? this.app,
      host: host ?? this.host,
      source: source ?? this.source,
      port: port ?? this.port,
      network: network ?? this.network,
      outbound: outbound ?? this.outbound,
      rule: rule ?? this.rule,
      profile: profile ?? this.profile,
      proxied: proxied ?? this.proxied,
      auxiliary: auxiliary ?? this.auxiliary,
      up: up ?? this.up,
      down: down ?? this.down,
      closed: closed ?? this.closed,
      failure: failure ?? this.failure,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (started.present) {
      map['started'] = Variable<int>(started.value);
    }
    if (seen.present) {
      map['seen'] = Variable<int>(seen.value);
    }
    if (app.present) {
      map['app'] = Variable<String>(app.value);
    }
    if (host.present) {
      map['host'] = Variable<String>(host.value);
    }
    if (source.present) {
      map['source'] = Variable<String>(source.value);
    }
    if (port.present) {
      map['port'] = Variable<int>(port.value);
    }
    if (network.present) {
      map['network'] = Variable<String>(network.value);
    }
    if (outbound.present) {
      map['outbound'] = Variable<String>(outbound.value);
    }
    if (rule.present) {
      map['rule'] = Variable<String>(rule.value);
    }
    if (profile.present) {
      map['profile'] = Variable<String>(profile.value);
    }
    if (proxied.present) {
      map['proxied'] = Variable<int>(proxied.value);
    }
    if (auxiliary.present) {
      map['auxiliary'] = Variable<int>(auxiliary.value);
    }
    if (up.present) {
      map['up'] = Variable<int>(up.value);
    }
    if (down.present) {
      map['down'] = Variable<int>(down.value);
    }
    if (closed.present) {
      map['closed'] = Variable<int>(closed.value);
    }
    if (failure.present) {
      map['failure'] = Variable<String>(failure.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('UsageConnectionsCompanion(')
          ..write('id: $id, ')
          ..write('started: $started, ')
          ..write('seen: $seen, ')
          ..write('app: $app, ')
          ..write('host: $host, ')
          ..write('source: $source, ')
          ..write('port: $port, ')
          ..write('network: $network, ')
          ..write('outbound: $outbound, ')
          ..write('rule: $rule, ')
          ..write('profile: $profile, ')
          ..write('proxied: $proxied, ')
          ..write('auxiliary: $auxiliary, ')
          ..write('up: $up, ')
          ..write('down: $down, ')
          ..write('closed: $closed, ')
          ..write('failure: $failure, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class UsageSlices extends Table with TableInfo<UsageSlices, UsageSlice> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  UsageSlices(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _bucketMeta = const VerificationMeta('bucket');
  late final GeneratedColumn<int> bucket = GeneratedColumn<int>(
    'bucket',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _connectionMeta = const VerificationMeta(
    'connection',
  );
  late final GeneratedColumn<String> connection = GeneratedColumn<String>(
    'connection',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _upMeta = const VerificationMeta('up');
  late final GeneratedColumn<int> up = GeneratedColumn<int>(
    'up',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _downMeta = const VerificationMeta('down');
  late final GeneratedColumn<int> down = GeneratedColumn<int>(
    'down',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  @override
  List<GeneratedColumn> get $columns => [bucket, connection, up, down];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'usage_slices';
  @override
  VerificationContext validateIntegrity(
    Insertable<UsageSlice> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('bucket')) {
      context.handle(
        _bucketMeta,
        bucket.isAcceptableOrUnknown(data['bucket']!, _bucketMeta),
      );
    } else if (isInserting) {
      context.missing(_bucketMeta);
    }
    if (data.containsKey('connection')) {
      context.handle(
        _connectionMeta,
        connection.isAcceptableOrUnknown(data['connection']!, _connectionMeta),
      );
    } else if (isInserting) {
      context.missing(_connectionMeta);
    }
    if (data.containsKey('up')) {
      context.handle(_upMeta, up.isAcceptableOrUnknown(data['up']!, _upMeta));
    } else if (isInserting) {
      context.missing(_upMeta);
    }
    if (data.containsKey('down')) {
      context.handle(
        _downMeta,
        down.isAcceptableOrUnknown(data['down']!, _downMeta),
      );
    } else if (isInserting) {
      context.missing(_downMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {bucket, connection};
  @override
  UsageSlice map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return UsageSlice(
      bucket: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}bucket'],
      )!,
      connection: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}connection'],
      )!,
      up: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}up'],
      )!,
      down: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}down'],
      )!,
    );
  }

  @override
  UsageSlices createAlias(String alias) {
    return UsageSlices(attachedDatabase, alias);
  }

  @override
  List<String> get customConstraints => const [
    'PRIMARY KEY(bucket, connection)',
  ];
  @override
  bool get dontWriteConstraints => true;
}

class UsageSlice extends DataClass implements Insertable<UsageSlice> {
  final int bucket;
  final String connection;
  final int up;
  final int down;
  const UsageSlice({
    required this.bucket,
    required this.connection,
    required this.up,
    required this.down,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['bucket'] = Variable<int>(bucket);
    map['connection'] = Variable<String>(connection);
    map['up'] = Variable<int>(up);
    map['down'] = Variable<int>(down);
    return map;
  }

  UsageSlicesCompanion toCompanion(bool nullToAbsent) {
    return UsageSlicesCompanion(
      bucket: Value(bucket),
      connection: Value(connection),
      up: Value(up),
      down: Value(down),
    );
  }

  factory UsageSlice.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return UsageSlice(
      bucket: serializer.fromJson<int>(json['bucket']),
      connection: serializer.fromJson<String>(json['connection']),
      up: serializer.fromJson<int>(json['up']),
      down: serializer.fromJson<int>(json['down']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'bucket': serializer.toJson<int>(bucket),
      'connection': serializer.toJson<String>(connection),
      'up': serializer.toJson<int>(up),
      'down': serializer.toJson<int>(down),
    };
  }

  UsageSlice copyWith({int? bucket, String? connection, int? up, int? down}) =>
      UsageSlice(
        bucket: bucket ?? this.bucket,
        connection: connection ?? this.connection,
        up: up ?? this.up,
        down: down ?? this.down,
      );
  UsageSlice copyWithCompanion(UsageSlicesCompanion data) {
    return UsageSlice(
      bucket: data.bucket.present ? data.bucket.value : this.bucket,
      connection: data.connection.present
          ? data.connection.value
          : this.connection,
      up: data.up.present ? data.up.value : this.up,
      down: data.down.present ? data.down.value : this.down,
    );
  }

  @override
  String toString() {
    return (StringBuffer('UsageSlice(')
          ..write('bucket: $bucket, ')
          ..write('connection: $connection, ')
          ..write('up: $up, ')
          ..write('down: $down')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(bucket, connection, up, down);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is UsageSlice &&
          other.bucket == this.bucket &&
          other.connection == this.connection &&
          other.up == this.up &&
          other.down == this.down);
}

class UsageSlicesCompanion extends UpdateCompanion<UsageSlice> {
  final Value<int> bucket;
  final Value<String> connection;
  final Value<int> up;
  final Value<int> down;
  final Value<int> rowid;
  const UsageSlicesCompanion({
    this.bucket = const Value.absent(),
    this.connection = const Value.absent(),
    this.up = const Value.absent(),
    this.down = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  UsageSlicesCompanion.insert({
    required int bucket,
    required String connection,
    required int up,
    required int down,
    this.rowid = const Value.absent(),
  }) : bucket = Value(bucket),
       connection = Value(connection),
       up = Value(up),
       down = Value(down);
  static Insertable<UsageSlice> custom({
    Expression<int>? bucket,
    Expression<String>? connection,
    Expression<int>? up,
    Expression<int>? down,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (bucket != null) 'bucket': bucket,
      if (connection != null) 'connection': connection,
      if (up != null) 'up': up,
      if (down != null) 'down': down,
      if (rowid != null) 'rowid': rowid,
    });
  }

  UsageSlicesCompanion copyWith({
    Value<int>? bucket,
    Value<String>? connection,
    Value<int>? up,
    Value<int>? down,
    Value<int>? rowid,
  }) {
    return UsageSlicesCompanion(
      bucket: bucket ?? this.bucket,
      connection: connection ?? this.connection,
      up: up ?? this.up,
      down: down ?? this.down,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (bucket.present) {
      map['bucket'] = Variable<int>(bucket.value);
    }
    if (connection.present) {
      map['connection'] = Variable<String>(connection.value);
    }
    if (up.present) {
      map['up'] = Variable<int>(up.value);
    }
    if (down.present) {
      map['down'] = Variable<int>(down.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('UsageSlicesCompanion(')
          ..write('bucket: $bucket, ')
          ..write('connection: $connection, ')
          ..write('up: $up, ')
          ..write('down: $down, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class UsageApps extends Table with TableInfo<UsageApps, UsageApp> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  UsageApps(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _appMeta = const VerificationMeta('app');
  late final GeneratedColumn<String> app = GeneratedColumn<String>(
    'app',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL PRIMARY KEY',
  );
  static const VerificationMeta _sentMeta = const VerificationMeta('sent');
  late final GeneratedColumn<int> sent = GeneratedColumn<int>(
    'sent',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _receivedMeta = const VerificationMeta(
    'received',
  );
  late final GeneratedColumn<int> received = GeneratedColumn<int>(
    'received',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _connectionsCountMeta = const VerificationMeta(
    'connectionsCount',
  );
  late final GeneratedColumn<int> connectionsCount = GeneratedColumn<int>(
    'connections_count',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  @override
  List<GeneratedColumn> get $columns => [app, sent, received, connectionsCount];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'usage_apps';
  @override
  VerificationContext validateIntegrity(
    Insertable<UsageApp> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('app')) {
      context.handle(
        _appMeta,
        app.isAcceptableOrUnknown(data['app']!, _appMeta),
      );
    } else if (isInserting) {
      context.missing(_appMeta);
    }
    if (data.containsKey('sent')) {
      context.handle(
        _sentMeta,
        sent.isAcceptableOrUnknown(data['sent']!, _sentMeta),
      );
    } else if (isInserting) {
      context.missing(_sentMeta);
    }
    if (data.containsKey('received')) {
      context.handle(
        _receivedMeta,
        received.isAcceptableOrUnknown(data['received']!, _receivedMeta),
      );
    } else if (isInserting) {
      context.missing(_receivedMeta);
    }
    if (data.containsKey('connections_count')) {
      context.handle(
        _connectionsCountMeta,
        connectionsCount.isAcceptableOrUnknown(
          data['connections_count']!,
          _connectionsCountMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_connectionsCountMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {app};
  @override
  UsageApp map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return UsageApp(
      app: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}app'],
      )!,
      sent: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}sent'],
      )!,
      received: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}received'],
      )!,
      connectionsCount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}connections_count'],
      )!,
    );
  }

  @override
  UsageApps createAlias(String alias) {
    return UsageApps(attachedDatabase, alias);
  }

  @override
  bool get dontWriteConstraints => true;
}

class UsageApp extends DataClass implements Insertable<UsageApp> {
  final String app;
  final int sent;
  final int received;
  final int connectionsCount;
  const UsageApp({
    required this.app,
    required this.sent,
    required this.received,
    required this.connectionsCount,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['app'] = Variable<String>(app);
    map['sent'] = Variable<int>(sent);
    map['received'] = Variable<int>(received);
    map['connections_count'] = Variable<int>(connectionsCount);
    return map;
  }

  UsageAppsCompanion toCompanion(bool nullToAbsent) {
    return UsageAppsCompanion(
      app: Value(app),
      sent: Value(sent),
      received: Value(received),
      connectionsCount: Value(connectionsCount),
    );
  }

  factory UsageApp.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return UsageApp(
      app: serializer.fromJson<String>(json['app']),
      sent: serializer.fromJson<int>(json['sent']),
      received: serializer.fromJson<int>(json['received']),
      connectionsCount: serializer.fromJson<int>(json['connections_count']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'app': serializer.toJson<String>(app),
      'sent': serializer.toJson<int>(sent),
      'received': serializer.toJson<int>(received),
      'connections_count': serializer.toJson<int>(connectionsCount),
    };
  }

  UsageApp copyWith({
    String? app,
    int? sent,
    int? received,
    int? connectionsCount,
  }) => UsageApp(
    app: app ?? this.app,
    sent: sent ?? this.sent,
    received: received ?? this.received,
    connectionsCount: connectionsCount ?? this.connectionsCount,
  );
  UsageApp copyWithCompanion(UsageAppsCompanion data) {
    return UsageApp(
      app: data.app.present ? data.app.value : this.app,
      sent: data.sent.present ? data.sent.value : this.sent,
      received: data.received.present ? data.received.value : this.received,
      connectionsCount: data.connectionsCount.present
          ? data.connectionsCount.value
          : this.connectionsCount,
    );
  }

  @override
  String toString() {
    return (StringBuffer('UsageApp(')
          ..write('app: $app, ')
          ..write('sent: $sent, ')
          ..write('received: $received, ')
          ..write('connectionsCount: $connectionsCount')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(app, sent, received, connectionsCount);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is UsageApp &&
          other.app == this.app &&
          other.sent == this.sent &&
          other.received == this.received &&
          other.connectionsCount == this.connectionsCount);
}

class UsageAppsCompanion extends UpdateCompanion<UsageApp> {
  final Value<String> app;
  final Value<int> sent;
  final Value<int> received;
  final Value<int> connectionsCount;
  final Value<int> rowid;
  const UsageAppsCompanion({
    this.app = const Value.absent(),
    this.sent = const Value.absent(),
    this.received = const Value.absent(),
    this.connectionsCount = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  UsageAppsCompanion.insert({
    required String app,
    required int sent,
    required int received,
    required int connectionsCount,
    this.rowid = const Value.absent(),
  }) : app = Value(app),
       sent = Value(sent),
       received = Value(received),
       connectionsCount = Value(connectionsCount);
  static Insertable<UsageApp> custom({
    Expression<String>? app,
    Expression<int>? sent,
    Expression<int>? received,
    Expression<int>? connectionsCount,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (app != null) 'app': app,
      if (sent != null) 'sent': sent,
      if (received != null) 'received': received,
      if (connectionsCount != null) 'connections_count': connectionsCount,
      if (rowid != null) 'rowid': rowid,
    });
  }

  UsageAppsCompanion copyWith({
    Value<String>? app,
    Value<int>? sent,
    Value<int>? received,
    Value<int>? connectionsCount,
    Value<int>? rowid,
  }) {
    return UsageAppsCompanion(
      app: app ?? this.app,
      sent: sent ?? this.sent,
      received: received ?? this.received,
      connectionsCount: connectionsCount ?? this.connectionsCount,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (app.present) {
      map['app'] = Variable<String>(app.value);
    }
    if (sent.present) {
      map['sent'] = Variable<int>(sent.value);
    }
    if (received.present) {
      map['received'] = Variable<int>(received.value);
    }
    if (connectionsCount.present) {
      map['connections_count'] = Variable<int>(connectionsCount.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('UsageAppsCompanion(')
          ..write('app: $app, ')
          ..write('sent: $sent, ')
          ..write('received: $received, ')
          ..write('connectionsCount: $connectionsCount, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class UsageMeter extends Table with TableInfo<UsageMeter, UsageMeterData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  UsageMeter(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL PRIMARY KEY CHECK (id = 1)',
  );
  static const VerificationMeta _totalMeta = const VerificationMeta('total');
  late final GeneratedColumn<int> total = GeneratedColumn<int>(
    'total',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT 0',
    defaultValue: const CustomExpression('0'),
  );
  static const VerificationMeta _baselineMeta = const VerificationMeta(
    'baseline',
  );
  late final GeneratedColumn<int> baseline = GeneratedColumn<int>(
    'baseline',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT 0',
    defaultValue: const CustomExpression('0'),
  );
  static const VerificationMeta _quotaMeta = const VerificationMeta('quota');
  late final GeneratedColumn<int> quota = GeneratedColumn<int>(
    'quota',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT 0',
    defaultValue: const CustomExpression('0'),
  );
  @override
  List<GeneratedColumn> get $columns => [id, total, baseline, quota];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'usage_meter';
  @override
  VerificationContext validateIntegrity(
    Insertable<UsageMeterData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('total')) {
      context.handle(
        _totalMeta,
        total.isAcceptableOrUnknown(data['total']!, _totalMeta),
      );
    }
    if (data.containsKey('baseline')) {
      context.handle(
        _baselineMeta,
        baseline.isAcceptableOrUnknown(data['baseline']!, _baselineMeta),
      );
    }
    if (data.containsKey('quota')) {
      context.handle(
        _quotaMeta,
        quota.isAcceptableOrUnknown(data['quota']!, _quotaMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  UsageMeterData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return UsageMeterData(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      total: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}total'],
      )!,
      baseline: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}baseline'],
      )!,
      quota: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}quota'],
      )!,
    );
  }

  @override
  UsageMeter createAlias(String alias) {
    return UsageMeter(attachedDatabase, alias);
  }

  @override
  bool get dontWriteConstraints => true;
}

class UsageMeterData extends DataClass implements Insertable<UsageMeterData> {
  final int id;
  final int total;
  final int baseline;
  final int quota;
  const UsageMeterData({
    required this.id,
    required this.total,
    required this.baseline,
    required this.quota,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['total'] = Variable<int>(total);
    map['baseline'] = Variable<int>(baseline);
    map['quota'] = Variable<int>(quota);
    return map;
  }

  UsageMeterCompanion toCompanion(bool nullToAbsent) {
    return UsageMeterCompanion(
      id: Value(id),
      total: Value(total),
      baseline: Value(baseline),
      quota: Value(quota),
    );
  }

  factory UsageMeterData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return UsageMeterData(
      id: serializer.fromJson<int>(json['id']),
      total: serializer.fromJson<int>(json['total']),
      baseline: serializer.fromJson<int>(json['baseline']),
      quota: serializer.fromJson<int>(json['quota']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'total': serializer.toJson<int>(total),
      'baseline': serializer.toJson<int>(baseline),
      'quota': serializer.toJson<int>(quota),
    };
  }

  UsageMeterData copyWith({int? id, int? total, int? baseline, int? quota}) =>
      UsageMeterData(
        id: id ?? this.id,
        total: total ?? this.total,
        baseline: baseline ?? this.baseline,
        quota: quota ?? this.quota,
      );
  UsageMeterData copyWithCompanion(UsageMeterCompanion data) {
    return UsageMeterData(
      id: data.id.present ? data.id.value : this.id,
      total: data.total.present ? data.total.value : this.total,
      baseline: data.baseline.present ? data.baseline.value : this.baseline,
      quota: data.quota.present ? data.quota.value : this.quota,
    );
  }

  @override
  String toString() {
    return (StringBuffer('UsageMeterData(')
          ..write('id: $id, ')
          ..write('total: $total, ')
          ..write('baseline: $baseline, ')
          ..write('quota: $quota')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, total, baseline, quota);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is UsageMeterData &&
          other.id == this.id &&
          other.total == this.total &&
          other.baseline == this.baseline &&
          other.quota == this.quota);
}

class UsageMeterCompanion extends UpdateCompanion<UsageMeterData> {
  final Value<int> id;
  final Value<int> total;
  final Value<int> baseline;
  final Value<int> quota;
  const UsageMeterCompanion({
    this.id = const Value.absent(),
    this.total = const Value.absent(),
    this.baseline = const Value.absent(),
    this.quota = const Value.absent(),
  });
  UsageMeterCompanion.insert({
    this.id = const Value.absent(),
    this.total = const Value.absent(),
    this.baseline = const Value.absent(),
    this.quota = const Value.absent(),
  });
  static Insertable<UsageMeterData> custom({
    Expression<int>? id,
    Expression<int>? total,
    Expression<int>? baseline,
    Expression<int>? quota,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (total != null) 'total': total,
      if (baseline != null) 'baseline': baseline,
      if (quota != null) 'quota': quota,
    });
  }

  UsageMeterCompanion copyWith({
    Value<int>? id,
    Value<int>? total,
    Value<int>? baseline,
    Value<int>? quota,
  }) {
    return UsageMeterCompanion(
      id: id ?? this.id,
      total: total ?? this.total,
      baseline: baseline ?? this.baseline,
      quota: quota ?? this.quota,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (total.present) {
      map['total'] = Variable<int>(total.value);
    }
    if (baseline.present) {
      map['baseline'] = Variable<int>(baseline.value);
    }
    if (quota.present) {
      map['quota'] = Variable<int>(quota.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('UsageMeterCompanion(')
          ..write('id: $id, ')
          ..write('total: $total, ')
          ..write('baseline: $baseline, ')
          ..write('quota: $quota')
          ..write(')'))
        .toString();
  }
}

abstract class _$UsageDatabase extends GeneratedDatabase {
  _$UsageDatabase(QueryExecutor e) : super(e);
  $UsageDatabaseManager get managers => $UsageDatabaseManager(this);
  late final UsageConnections usageConnections = UsageConnections(this);
  late final Index usageStarted = Index(
    'usage_started',
    'CREATE INDEX usage_started ON usage_connections (started DESC, id)',
  );
  late final Index usageAppStarted = Index(
    'usage_app_started',
    'CREATE INDEX usage_app_started ON usage_connections (app, started DESC, id)',
  );
  late final UsageSlices usageSlices = UsageSlices(this);
  late final UsageApps usageApps = UsageApps(this);
  late final UsageMeter usageMeter = UsageMeter(this);
  late final Trigger usageOpen = Trigger(
    'CREATE TRIGGER usage_open AFTER INSERT ON usage_connections BEGIN INSERT INTO usage_apps SELECT NEW.app, NEW.up, NEW.down, 1 WHERE NEW.auxiliary = 0 ON CONFLICT (app) DO UPDATE SET sent = sent + excluded.sent, received = received + excluded.received, connections_count = connections_count + 1;INSERT INTO usage_slices VALUES (NEW.seen / 300000 * 300000, NEW.id, NEW.up, NEW.down);UPDATE usage_meter SET total = total + NEW.up + NEW.down WHERE id = 1 AND NEW.proxied = 1 AND NEW.auxiliary = 0;END',
    'usage_open',
  );
  late final Trigger usageGrow = Trigger(
    'CREATE TRIGGER usage_grow AFTER UPDATE ON usage_connections WHEN NEW.up > OLD.up OR NEW.down > OLD.down BEGIN UPDATE usage_apps SET sent = sent + NEW.up - OLD.up, received = received + NEW.down - OLD.down WHERE app = NEW.app AND NEW.auxiliary = 0;INSERT INTO usage_slices VALUES (NEW.seen / 300000 * 300000, NEW.id, NEW.up - OLD.up, NEW.down - OLD.down) ON CONFLICT (bucket, connection) DO UPDATE SET up = up + excluded.up, down = down + excluded.down;UPDATE usage_meter SET total = total + NEW.up - OLD.up + NEW.down - OLD.down WHERE id = 1 AND NEW.proxied = 1 AND NEW.auxiliary = 0;END',
    'usage_grow',
  );
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    usageConnections,
    usageStarted,
    usageAppStarted,
    usageSlices,
    usageApps,
    usageMeter,
    usageOpen,
    usageGrow,
  ];
  @override
  StreamQueryUpdateRules get streamUpdateRules => const StreamQueryUpdateRules([
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'usage_connections',
        limitUpdateKind: UpdateKind.insert,
      ),
      result: [
        TableUpdate('usage_apps', kind: UpdateKind.insert),
        TableUpdate('usage_slices', kind: UpdateKind.insert),
        TableUpdate('usage_meter', kind: UpdateKind.update),
      ],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'usage_connections',
        limitUpdateKind: UpdateKind.update,
      ),
      result: [
        TableUpdate('usage_apps', kind: UpdateKind.update),
        TableUpdate('usage_slices', kind: UpdateKind.insert),
        TableUpdate('usage_meter', kind: UpdateKind.update),
      ],
    ),
  ]);
}

typedef $UsageConnectionsCreateCompanionBuilder =
    UsageConnectionsCompanion Function({
      required String id,
      required int started,
      required int seen,
      required String app,
      required String host,
      required String source,
      required int port,
      required String network,
      required String outbound,
      required String rule,
      required String profile,
      required int proxied,
      required int auxiliary,
      required int up,
      required int down,
      required int closed,
      required String failure,
      Value<int> rowid,
    });
typedef $UsageConnectionsUpdateCompanionBuilder =
    UsageConnectionsCompanion Function({
      Value<String> id,
      Value<int> started,
      Value<int> seen,
      Value<String> app,
      Value<String> host,
      Value<String> source,
      Value<int> port,
      Value<String> network,
      Value<String> outbound,
      Value<String> rule,
      Value<String> profile,
      Value<int> proxied,
      Value<int> auxiliary,
      Value<int> up,
      Value<int> down,
      Value<int> closed,
      Value<String> failure,
      Value<int> rowid,
    });

class $UsageConnectionsFilterComposer
    extends Composer<_$UsageDatabase, UsageConnections> {
  $UsageConnectionsFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get started => $composableBuilder(
    column: $table.started,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get seen => $composableBuilder(
    column: $table.seen,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get app => $composableBuilder(
    column: $table.app,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get host => $composableBuilder(
    column: $table.host,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get source => $composableBuilder(
    column: $table.source,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get port => $composableBuilder(
    column: $table.port,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get network => $composableBuilder(
    column: $table.network,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get outbound => $composableBuilder(
    column: $table.outbound,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get rule => $composableBuilder(
    column: $table.rule,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get profile => $composableBuilder(
    column: $table.profile,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get proxied => $composableBuilder(
    column: $table.proxied,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get auxiliary => $composableBuilder(
    column: $table.auxiliary,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get up => $composableBuilder(
    column: $table.up,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get down => $composableBuilder(
    column: $table.down,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get closed => $composableBuilder(
    column: $table.closed,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get failure => $composableBuilder(
    column: $table.failure,
    builder: (column) => ColumnFilters(column),
  );
}

class $UsageConnectionsOrderingComposer
    extends Composer<_$UsageDatabase, UsageConnections> {
  $UsageConnectionsOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get started => $composableBuilder(
    column: $table.started,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get seen => $composableBuilder(
    column: $table.seen,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get app => $composableBuilder(
    column: $table.app,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get host => $composableBuilder(
    column: $table.host,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get source => $composableBuilder(
    column: $table.source,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get port => $composableBuilder(
    column: $table.port,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get network => $composableBuilder(
    column: $table.network,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get outbound => $composableBuilder(
    column: $table.outbound,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get rule => $composableBuilder(
    column: $table.rule,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get profile => $composableBuilder(
    column: $table.profile,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get proxied => $composableBuilder(
    column: $table.proxied,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get auxiliary => $composableBuilder(
    column: $table.auxiliary,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get up => $composableBuilder(
    column: $table.up,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get down => $composableBuilder(
    column: $table.down,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get closed => $composableBuilder(
    column: $table.closed,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get failure => $composableBuilder(
    column: $table.failure,
    builder: (column) => ColumnOrderings(column),
  );
}

class $UsageConnectionsAnnotationComposer
    extends Composer<_$UsageDatabase, UsageConnections> {
  $UsageConnectionsAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get started =>
      $composableBuilder(column: $table.started, builder: (column) => column);

  GeneratedColumn<int> get seen =>
      $composableBuilder(column: $table.seen, builder: (column) => column);

  GeneratedColumn<String> get app =>
      $composableBuilder(column: $table.app, builder: (column) => column);

  GeneratedColumn<String> get host =>
      $composableBuilder(column: $table.host, builder: (column) => column);

  GeneratedColumn<String> get source =>
      $composableBuilder(column: $table.source, builder: (column) => column);

  GeneratedColumn<int> get port =>
      $composableBuilder(column: $table.port, builder: (column) => column);

  GeneratedColumn<String> get network =>
      $composableBuilder(column: $table.network, builder: (column) => column);

  GeneratedColumn<String> get outbound =>
      $composableBuilder(column: $table.outbound, builder: (column) => column);

  GeneratedColumn<String> get rule =>
      $composableBuilder(column: $table.rule, builder: (column) => column);

  GeneratedColumn<String> get profile =>
      $composableBuilder(column: $table.profile, builder: (column) => column);

  GeneratedColumn<int> get proxied =>
      $composableBuilder(column: $table.proxied, builder: (column) => column);

  GeneratedColumn<int> get auxiliary =>
      $composableBuilder(column: $table.auxiliary, builder: (column) => column);

  GeneratedColumn<int> get up =>
      $composableBuilder(column: $table.up, builder: (column) => column);

  GeneratedColumn<int> get down =>
      $composableBuilder(column: $table.down, builder: (column) => column);

  GeneratedColumn<int> get closed =>
      $composableBuilder(column: $table.closed, builder: (column) => column);

  GeneratedColumn<String> get failure =>
      $composableBuilder(column: $table.failure, builder: (column) => column);
}

class $UsageConnectionsTableManager
    extends
        RootTableManager<
          _$UsageDatabase,
          UsageConnections,
          UsageConnection,
          $UsageConnectionsFilterComposer,
          $UsageConnectionsOrderingComposer,
          $UsageConnectionsAnnotationComposer,
          $UsageConnectionsCreateCompanionBuilder,
          $UsageConnectionsUpdateCompanionBuilder,
          (
            UsageConnection,
            BaseReferences<_$UsageDatabase, UsageConnections, UsageConnection>,
          ),
          UsageConnection,
          PrefetchHooks Function()
        > {
  $UsageConnectionsTableManager(_$UsageDatabase db, UsageConnections table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $UsageConnectionsFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $UsageConnectionsOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $UsageConnectionsAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<int> started = const Value.absent(),
                Value<int> seen = const Value.absent(),
                Value<String> app = const Value.absent(),
                Value<String> host = const Value.absent(),
                Value<String> source = const Value.absent(),
                Value<int> port = const Value.absent(),
                Value<String> network = const Value.absent(),
                Value<String> outbound = const Value.absent(),
                Value<String> rule = const Value.absent(),
                Value<String> profile = const Value.absent(),
                Value<int> proxied = const Value.absent(),
                Value<int> auxiliary = const Value.absent(),
                Value<int> up = const Value.absent(),
                Value<int> down = const Value.absent(),
                Value<int> closed = const Value.absent(),
                Value<String> failure = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => UsageConnectionsCompanion(
                id: id,
                started: started,
                seen: seen,
                app: app,
                host: host,
                source: source,
                port: port,
                network: network,
                outbound: outbound,
                rule: rule,
                profile: profile,
                proxied: proxied,
                auxiliary: auxiliary,
                up: up,
                down: down,
                closed: closed,
                failure: failure,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required int started,
                required int seen,
                required String app,
                required String host,
                required String source,
                required int port,
                required String network,
                required String outbound,
                required String rule,
                required String profile,
                required int proxied,
                required int auxiliary,
                required int up,
                required int down,
                required int closed,
                required String failure,
                Value<int> rowid = const Value.absent(),
              }) => UsageConnectionsCompanion.insert(
                id: id,
                started: started,
                seen: seen,
                app: app,
                host: host,
                source: source,
                port: port,
                network: network,
                outbound: outbound,
                rule: rule,
                profile: profile,
                proxied: proxied,
                auxiliary: auxiliary,
                up: up,
                down: down,
                closed: closed,
                failure: failure,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<UsageConnections, UsageConnection>(table),
                  BaseReferences<
                    _$UsageDatabase,
                    UsageConnections,
                    UsageConnection
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $UsageConnectionsProcessedTableManager =
    ProcessedTableManager<
      _$UsageDatabase,
      UsageConnections,
      UsageConnection,
      $UsageConnectionsFilterComposer,
      $UsageConnectionsOrderingComposer,
      $UsageConnectionsAnnotationComposer,
      $UsageConnectionsCreateCompanionBuilder,
      $UsageConnectionsUpdateCompanionBuilder,
      (
        UsageConnection,
        BaseReferences<_$UsageDatabase, UsageConnections, UsageConnection>,
      ),
      UsageConnection,
      PrefetchHooks Function()
    >;
typedef $UsageSlicesCreateCompanionBuilder =
    UsageSlicesCompanion Function({
      required int bucket,
      required String connection,
      required int up,
      required int down,
      Value<int> rowid,
    });
typedef $UsageSlicesUpdateCompanionBuilder =
    UsageSlicesCompanion Function({
      Value<int> bucket,
      Value<String> connection,
      Value<int> up,
      Value<int> down,
      Value<int> rowid,
    });

class $UsageSlicesFilterComposer
    extends Composer<_$UsageDatabase, UsageSlices> {
  $UsageSlicesFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get bucket => $composableBuilder(
    column: $table.bucket,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get connection => $composableBuilder(
    column: $table.connection,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get up => $composableBuilder(
    column: $table.up,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get down => $composableBuilder(
    column: $table.down,
    builder: (column) => ColumnFilters(column),
  );
}

class $UsageSlicesOrderingComposer
    extends Composer<_$UsageDatabase, UsageSlices> {
  $UsageSlicesOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get bucket => $composableBuilder(
    column: $table.bucket,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get connection => $composableBuilder(
    column: $table.connection,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get up => $composableBuilder(
    column: $table.up,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get down => $composableBuilder(
    column: $table.down,
    builder: (column) => ColumnOrderings(column),
  );
}

class $UsageSlicesAnnotationComposer
    extends Composer<_$UsageDatabase, UsageSlices> {
  $UsageSlicesAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get bucket =>
      $composableBuilder(column: $table.bucket, builder: (column) => column);

  GeneratedColumn<String> get connection => $composableBuilder(
    column: $table.connection,
    builder: (column) => column,
  );

  GeneratedColumn<int> get up =>
      $composableBuilder(column: $table.up, builder: (column) => column);

  GeneratedColumn<int> get down =>
      $composableBuilder(column: $table.down, builder: (column) => column);
}

class $UsageSlicesTableManager
    extends
        RootTableManager<
          _$UsageDatabase,
          UsageSlices,
          UsageSlice,
          $UsageSlicesFilterComposer,
          $UsageSlicesOrderingComposer,
          $UsageSlicesAnnotationComposer,
          $UsageSlicesCreateCompanionBuilder,
          $UsageSlicesUpdateCompanionBuilder,
          (
            UsageSlice,
            BaseReferences<_$UsageDatabase, UsageSlices, UsageSlice>,
          ),
          UsageSlice,
          PrefetchHooks Function()
        > {
  $UsageSlicesTableManager(_$UsageDatabase db, UsageSlices table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $UsageSlicesFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $UsageSlicesOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $UsageSlicesAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> bucket = const Value.absent(),
                Value<String> connection = const Value.absent(),
                Value<int> up = const Value.absent(),
                Value<int> down = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => UsageSlicesCompanion(
                bucket: bucket,
                connection: connection,
                up: up,
                down: down,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required int bucket,
                required String connection,
                required int up,
                required int down,
                Value<int> rowid = const Value.absent(),
              }) => UsageSlicesCompanion.insert(
                bucket: bucket,
                connection: connection,
                up: up,
                down: down,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<UsageSlices, UsageSlice>(table),
                  BaseReferences<_$UsageDatabase, UsageSlices, UsageSlice>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $UsageSlicesProcessedTableManager =
    ProcessedTableManager<
      _$UsageDatabase,
      UsageSlices,
      UsageSlice,
      $UsageSlicesFilterComposer,
      $UsageSlicesOrderingComposer,
      $UsageSlicesAnnotationComposer,
      $UsageSlicesCreateCompanionBuilder,
      $UsageSlicesUpdateCompanionBuilder,
      (UsageSlice, BaseReferences<_$UsageDatabase, UsageSlices, UsageSlice>),
      UsageSlice,
      PrefetchHooks Function()
    >;
typedef $UsageAppsCreateCompanionBuilder =
    UsageAppsCompanion Function({
      required String app,
      required int sent,
      required int received,
      required int connectionsCount,
      Value<int> rowid,
    });
typedef $UsageAppsUpdateCompanionBuilder =
    UsageAppsCompanion Function({
      Value<String> app,
      Value<int> sent,
      Value<int> received,
      Value<int> connectionsCount,
      Value<int> rowid,
    });

class $UsageAppsFilterComposer extends Composer<_$UsageDatabase, UsageApps> {
  $UsageAppsFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get app => $composableBuilder(
    column: $table.app,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get sent => $composableBuilder(
    column: $table.sent,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get received => $composableBuilder(
    column: $table.received,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get connectionsCount => $composableBuilder(
    column: $table.connectionsCount,
    builder: (column) => ColumnFilters(column),
  );
}

class $UsageAppsOrderingComposer extends Composer<_$UsageDatabase, UsageApps> {
  $UsageAppsOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get app => $composableBuilder(
    column: $table.app,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get sent => $composableBuilder(
    column: $table.sent,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get received => $composableBuilder(
    column: $table.received,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get connectionsCount => $composableBuilder(
    column: $table.connectionsCount,
    builder: (column) => ColumnOrderings(column),
  );
}

class $UsageAppsAnnotationComposer
    extends Composer<_$UsageDatabase, UsageApps> {
  $UsageAppsAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get app =>
      $composableBuilder(column: $table.app, builder: (column) => column);

  GeneratedColumn<int> get sent =>
      $composableBuilder(column: $table.sent, builder: (column) => column);

  GeneratedColumn<int> get received =>
      $composableBuilder(column: $table.received, builder: (column) => column);

  GeneratedColumn<int> get connectionsCount => $composableBuilder(
    column: $table.connectionsCount,
    builder: (column) => column,
  );
}

class $UsageAppsTableManager
    extends
        RootTableManager<
          _$UsageDatabase,
          UsageApps,
          UsageApp,
          $UsageAppsFilterComposer,
          $UsageAppsOrderingComposer,
          $UsageAppsAnnotationComposer,
          $UsageAppsCreateCompanionBuilder,
          $UsageAppsUpdateCompanionBuilder,
          (UsageApp, BaseReferences<_$UsageDatabase, UsageApps, UsageApp>),
          UsageApp,
          PrefetchHooks Function()
        > {
  $UsageAppsTableManager(_$UsageDatabase db, UsageApps table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $UsageAppsFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $UsageAppsOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $UsageAppsAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> app = const Value.absent(),
                Value<int> sent = const Value.absent(),
                Value<int> received = const Value.absent(),
                Value<int> connectionsCount = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => UsageAppsCompanion(
                app: app,
                sent: sent,
                received: received,
                connectionsCount: connectionsCount,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String app,
                required int sent,
                required int received,
                required int connectionsCount,
                Value<int> rowid = const Value.absent(),
              }) => UsageAppsCompanion.insert(
                app: app,
                sent: sent,
                received: received,
                connectionsCount: connectionsCount,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<UsageApps, UsageApp>(table),
                  BaseReferences<_$UsageDatabase, UsageApps, UsageApp>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $UsageAppsProcessedTableManager =
    ProcessedTableManager<
      _$UsageDatabase,
      UsageApps,
      UsageApp,
      $UsageAppsFilterComposer,
      $UsageAppsOrderingComposer,
      $UsageAppsAnnotationComposer,
      $UsageAppsCreateCompanionBuilder,
      $UsageAppsUpdateCompanionBuilder,
      (UsageApp, BaseReferences<_$UsageDatabase, UsageApps, UsageApp>),
      UsageApp,
      PrefetchHooks Function()
    >;
typedef $UsageMeterCreateCompanionBuilder =
    UsageMeterCompanion Function({
      Value<int> id,
      Value<int> total,
      Value<int> baseline,
      Value<int> quota,
    });
typedef $UsageMeterUpdateCompanionBuilder =
    UsageMeterCompanion Function({
      Value<int> id,
      Value<int> total,
      Value<int> baseline,
      Value<int> quota,
    });

class $UsageMeterFilterComposer extends Composer<_$UsageDatabase, UsageMeter> {
  $UsageMeterFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get total => $composableBuilder(
    column: $table.total,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get baseline => $composableBuilder(
    column: $table.baseline,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get quota => $composableBuilder(
    column: $table.quota,
    builder: (column) => ColumnFilters(column),
  );
}

class $UsageMeterOrderingComposer
    extends Composer<_$UsageDatabase, UsageMeter> {
  $UsageMeterOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get total => $composableBuilder(
    column: $table.total,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get baseline => $composableBuilder(
    column: $table.baseline,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get quota => $composableBuilder(
    column: $table.quota,
    builder: (column) => ColumnOrderings(column),
  );
}

class $UsageMeterAnnotationComposer
    extends Composer<_$UsageDatabase, UsageMeter> {
  $UsageMeterAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get total =>
      $composableBuilder(column: $table.total, builder: (column) => column);

  GeneratedColumn<int> get baseline =>
      $composableBuilder(column: $table.baseline, builder: (column) => column);

  GeneratedColumn<int> get quota =>
      $composableBuilder(column: $table.quota, builder: (column) => column);
}

class $UsageMeterTableManager
    extends
        RootTableManager<
          _$UsageDatabase,
          UsageMeter,
          UsageMeterData,
          $UsageMeterFilterComposer,
          $UsageMeterOrderingComposer,
          $UsageMeterAnnotationComposer,
          $UsageMeterCreateCompanionBuilder,
          $UsageMeterUpdateCompanionBuilder,
          (
            UsageMeterData,
            BaseReferences<_$UsageDatabase, UsageMeter, UsageMeterData>,
          ),
          UsageMeterData,
          PrefetchHooks Function()
        > {
  $UsageMeterTableManager(_$UsageDatabase db, UsageMeter table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $UsageMeterFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $UsageMeterOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $UsageMeterAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> total = const Value.absent(),
                Value<int> baseline = const Value.absent(),
                Value<int> quota = const Value.absent(),
              }) => UsageMeterCompanion(
                id: id,
                total: total,
                baseline: baseline,
                quota: quota,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> total = const Value.absent(),
                Value<int> baseline = const Value.absent(),
                Value<int> quota = const Value.absent(),
              }) => UsageMeterCompanion.insert(
                id: id,
                total: total,
                baseline: baseline,
                quota: quota,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<UsageMeter, UsageMeterData>(table),
                  BaseReferences<_$UsageDatabase, UsageMeter, UsageMeterData>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $UsageMeterProcessedTableManager =
    ProcessedTableManager<
      _$UsageDatabase,
      UsageMeter,
      UsageMeterData,
      $UsageMeterFilterComposer,
      $UsageMeterOrderingComposer,
      $UsageMeterAnnotationComposer,
      $UsageMeterCreateCompanionBuilder,
      $UsageMeterUpdateCompanionBuilder,
      (
        UsageMeterData,
        BaseReferences<_$UsageDatabase, UsageMeter, UsageMeterData>,
      ),
      UsageMeterData,
      PrefetchHooks Function()
    >;

class $UsageDatabaseManager {
  final _$UsageDatabase _db;
  $UsageDatabaseManager(this._db);
  $UsageConnectionsTableManager get usageConnections =>
      $UsageConnectionsTableManager(_db, _db.usageConnections);
  $UsageSlicesTableManager get usageSlices =>
      $UsageSlicesTableManager(_db, _db.usageSlices);
  $UsageAppsTableManager get usageApps =>
      $UsageAppsTableManager(_db, _db.usageApps);
  $UsageMeterTableManager get usageMeter =>
      $UsageMeterTableManager(_db, _db.usageMeter);
}
