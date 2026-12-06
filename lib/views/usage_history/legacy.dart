import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/database/usage.dart';
import 'package:fl_clash/database/usage_exchange.dart';
import 'package:fl_clash/providers/usage_history.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter/widgets.dart';

import 'detail.dart';
import 'rows.dart';

class SliverLegacyUsage extends StatelessWidget {
  const SliverLegacyUsage({
    super.key,
    required this.source,
    required this.apps,
    required this.query,
    required this.onApp,
  });
  final String source;
  final List<UsageLine> apps;
  final UsagePageQuery Function(int) query;
  final ValueChanged<String> onApp;

  @override
  Widget build(BuildContext context) {
    final l = context.appLocalizations;
    final first = query(0);
    return SliverUsageRows<UsageLine>(
      firstPage: first == initialUsagePage ? apps : null,
      pageProvider: (page) => legacyUsagePageProvider(source, query(page)),
      remote: true,
      rowBuilder: (context, row) => UsageRow(
        name: first.byApp ? row.app : row.host,
        subtitle: first.byApp
            ? '${l.connections}: ${row.count}'
            : [
                DateTime.fromMillisecondsSinceEpoch(row.start).showFull,
                row.app.isEmpty ? l.unknown : row.app,
                if (row.profile.isNotEmpty) row.profile,
                if (row.outbound.isNotEmpty) row.outbound,
              ].join(' · '),
        up: row.up,
        down: row.down,
        onTap: first.byApp
            ? () => onApp(row.app)
            : () => showNestedSheet<void>(
                context,
                builder: (_) => UsageConnectionDetail(row: row),
              ),
      ),
    );
  }
}
