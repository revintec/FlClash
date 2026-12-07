import 'dart:math' as math;

import 'package:fl_clash/database/usage_report.dart';
import 'package:intl/intl.dart';

const _targetBarWidth = 8.0;
const usageBarGap = 2.0;

final _percentFormats = <String, NumberFormat>{};

String usageShare(int bytes, int total, String locale) {
  final format = _percentFormats[locale] ??= NumberFormat.percentPattern(locale)
    ..maximumFractionDigits = 1;
  return format.format(total == 0 ? 0 : (bytes / total).clamp(0, 1));
}

class UsageChartScale {
  const UsageChartScale._(this.sampleStep, this.barStep);

  factory UsageChartScale(
    UsageRange view,
    double width, {
    bool settled = true,
    UsageRange? selection,
  }) {
    final ideal =
        view.length * (_targetBarWidth + usageBarGap) / math.max(1, width);
    final quantum = 1 << math.max(0, (ideal ~/ 2).bitLength - 1);
    final bar = math.max(1, (ideal / quantum).round()) * quantum;
    var sample = quantum;
    if (settled) {
      // Keep partial bars and an existing selection exact after a resize.
      sample = sample.gcd(view.start).gcd(view.end);
      if (selection != null) {
        sample = sample.gcd(selection.start).gcd(selection.end);
      }
    }
    return UsageChartScale._(sample, bar);
  }

  final int sampleStep, barStep;

  Iterable<UsageTile> tiles(UsageRange view) sync* {
    final span = sampleStep * usageTileBinCount;
    for (
      var start = view.start ~/ span * span;
      start < view.end;
      start += span
    ) {
      yield (start: start, step: sampleStep);
    }
  }
}

class UsageChartSamples {
  const UsageChartSamples(this.step, this.pages);

  final int step;
  final Map<int, List<UsageBin>> pages;

  ({Map<int, UsageBin> bars, int peak, int up, int down}) summarize(
    UsageRange view,
    UsageRange range,
    int barStep,
  ) {
    final bars = <int, UsageBin>{};
    int peak = 0, up = 0, down = 0;
    for (final page in pages.entries) {
      final first = ((view.start - page.key) ~/ step).clamp(
        0,
        page.value.length,
      );
      for (var i = first; i < page.value.length; i++) {
        final tick = page.key + i * step;
        if (tick >= view.end) break;
        final bin = page.value[i];
        if (bin.up == 0 && bin.down == 0) continue;
        final start = tick ~/ barStep * barStep;
        final previous = bars[start];
        final sum = (
          up: bin.up + (previous?.up ?? 0),
          down: bin.down + (previous?.down ?? 0),
        );
        bars[start] = sum;
        peak = math.max(peak, sum.up + sum.down);
        if (tick >= range.start && tick < range.end) {
          up += bin.up;
          down += bin.down;
        }
      }
    }
    return (bars: bars, peak: peak, up: up, down: down);
  }
}
