import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/database/usage.dart';
import 'package:fl_clash/database/usage_report.dart';
import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/models/common.dart';
import 'package:fl_clash/providers/usage_history.dart';
import 'package:fl_clash/ui/icons/icons.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter/widgets.dart';

import 'chart.dart';
import 'rows.dart';

class UsageDomainDetail extends StatelessWidget {
  const UsageDomainDetail({
    super.key,
    required this.group,
    required this.scope,
    required this.source,
    required this.domainChart,
  });
  final UsageGroup group;
  final UsageScope scope;
  final String? source;
  final bool domainChart;

  @override
  Widget build(BuildContext context) {
    final l = context.appLocalizations;
    return _UsageDetails(
      domain: group.name,
      title: l.domain,
      slivers: [
        SliverToBoxAdapter(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                usageRangeLabel(context, scope.range),
                style: AppTextStyle.footnote.of(context),
              ),
              const SizedBox(height: 12),
              Text(
                '${l.download}: ${group.down.traffic.show}   ·   ${l.upload}: ${group.up.traffic.show}',
              ),
              if (!domainChart)
                Text(
                  l.usageDomainChartUpdate,
                  style: AppTextStyle.footnote.of(context),
                ),
              ListHeader(title: '${l.connections}: ${group.count}'),
            ],
          ),
        ),
        SliverUsageRows<UsageLine>(
          pageProvider: (page) =>
              usageDomainConnectionsProvider(source, scope, group.name, page),
          remote: source != null,
          rowBuilder: (context, row) => _Connection(row: row),
        ),
      ],
    );
  }
}

class UsageConnectionDetail extends StatelessWidget {
  const UsageConnectionDetail({super.key, required this.row});
  final UsageLine row;

  @override
  Widget build(BuildContext context) => _UsageDetails(
    title: context.appLocalizations.connection,
    domain: row.host,
    slivers: [SliverToBoxAdapter(child: _Connection(row: row))],
  );
}

class _UsageDetails extends StatelessWidget {
  const _UsageDetails({
    required this.domain,
    required this.title,
    required this.slivers,
  });
  final String domain;
  final String title;
  final List<Widget> slivers;

  @override
  Widget build(BuildContext context) {
    final l = context.appLocalizations;
    return DetailSheet(
      title: title,
      menu: domain.isEmpty
          ? null
          : AppBarActionButton(
              data: IconButtonData(
                glyph: AppGlyphs.copy,
                tooltip: l.copyDomain,
                onPressed: () => dialogs.copy(domain),
              ),
            ),
      child: Builder(
        builder: (context) => SelectionArea(
          child: CustomScrollView(
            slivers: [
              SliverPadding(
                padding: context.listInsets.page().copyWith(
                  top: context.contentTopPadding,
                  bottom: context.bottomInset + 12,
                ),
                sliver: SliverMainAxisGroup(
                  slivers: [
                    SliverToBoxAdapter(
                      child: Text(
                        domain.isEmpty ? l.unknown : domain,
                        style: AppTextStyle.title2.of(
                          context,
                          emphasized: true,
                        ),
                      ),
                    ),
                    ...slivers,
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Connection extends StatelessWidget {
  const _Connection({required this.row});
  final UsageLine row;
  @override
  Widget build(BuildContext context) {
    final l = context.appLocalizations;
    final fields = [
      '${l.start}: ${DateTime.fromMillisecondsSinceEpoch(row.start).showFull}',
      '${l.usageLastSeen}: ${DateTime.fromMillisecondsSinceEpoch(row.seen).showFull}',
      if (row.profile.isNotEmpty) '${l.profile}: ${row.profile}',
      if (row.outbound.isNotEmpty)
        '${l.outboundExit}: ${row.outbound} · ${row.proxied ? l.ipFlagProxy : l.direct}',
      if (row.rule.isNotEmpty) '${l.rule}: ${row.rule}',
      if (row.source.isNotEmpty) '${l.source}: ${row.source}',
      if (row.network.isNotEmpty) '${l.protocol}: ${row.network.toUpperCase()}',
      if (row.auxiliary) l.usageInternalTransport,
      if (row.port != 0) '${l.port}: ${row.port}',
      if (row.closed && row.failure.isEmpty)
        '${l.status}: ${l.connectionClosed}',
      if (ConnectionFailureKind.values.asNameMap()[row.failure]
          case final kind?)
        '${l.status}: ${kind.label}',
      '${l.download}: ${row.down.traffic.show}   ·   ${l.upload}: ${row.up.traffic.show}',
    ];
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Card(
        inert: true,
        shape: AppShape.xl,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                row.app.isEmpty ? l.unknown : row.app,
                style: AppTextStyle.headline.of(context),
              ),
              const SizedBox(height: 4),
              Text(
                fields.join('\n'),
                style: AppTextStyle.subheadline.of(context),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
