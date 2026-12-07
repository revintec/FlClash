import 'dart:async';
import 'dart:math' as math;

import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/database/usage_report.dart';
import 'package:fl_clash/models/common.dart';
import 'package:fl_clash/providers/usage_history.dart';
import 'package:fl_clash/ui/icons/icons.dart';
import 'package:fl_clash/views/dashboard/style.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter/foundation.dart' show mapEquals;
import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'series.dart';

String _stamp(int tick) =>
    DateTime.fromMillisecondsSinceEpoch(tick * usageSliceMs).showFull;

String usageRangeLabel(BuildContext context, UsageRange range) {
  final l = context.appLocalizations;
  final duration = Duration(milliseconds: range.length * usageSliceMs);
  final days = duration.inDays;
  final hours = duration.inHours.remainder(24);
  final minutes = duration.inMinutes.remainder(60);
  final elapsed = [
    if (days > 0) l.usageDurationDays(days),
    if (hours > 0) l.usageDurationHours(hours),
    if (minutes > 0) l.usageDurationMinutes(minutes),
  ].join(' ');
  return '${_stamp(range.start)} – ${_stamp(range.end)} · ${l.duration}: $elapsed';
}

class UsageHistoryChart extends StatelessWidget {
  const UsageHistoryChart({
    super.key,
    required this.source,
    required this.app,
    this.domain,
    required this.search,
    required this.bounds,
    required this.window,
    required this.selection,
    required this.onWindow,
    required this.onSelect,
  });

  final String? source;
  final String? app;
  final String? domain;
  final String search;
  final UsageRange bounds;
  final UsageRange window;
  final UsageRange? selection;
  final ValueChanged<UsageRange> onWindow;
  final ValueChanged<UsageRange?> onSelect;

  @override
  Widget build(BuildContext context) => Card(
    inert: true,
    shape: AppShape.xl,
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: WidthBuilder(
        builder: (context, width) => _Plot(chart: this, width: width),
      ),
    ),
  );
}

class _Plot extends ConsumerStatefulWidget {
  const _Plot({required this.chart, required this.width});
  final UsageHistoryChart chart;
  final double width;

  @override
  ConsumerState<_Plot> createState() => _PlotState();
}

class _PlotState extends ConsumerState<_Plot> {
  UsageHistoryChart get chart => widget.chart;
  UsageRange? _preview;
  UsageRange? _brush;
  bool _directDrag = false;
  double? _wheelLeft;
  late UsageRange _origin;
  late double _anchor;
  double? _downX;
  Timer? _wheelEnd;
  ({UsageChartSamples all, UsageChartSamples? focus})? _loaded;
  int _barStep = 1;

  UsageRange get _visible => _preview ?? chart.window;

  @override
  void didUpdateWidget(_Plot oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (chart.window != oldWidget.chart.window || chart.window == _preview) {
      _preview = null;
    }
  }

  @override
  void dispose() {
    _wheelEnd?.cancel();
    super.dispose();
  }

  void _commitWindow() {
    final next = _preview;
    if (next != null) {
      final fitted = _fit(next);
      setState(() => _preview = fitted);
      chart.onWindow(fitted);
    }
  }

  UsageRange _fit(UsageRange next) => chart.bounds.fitBars(
    next,
    UsageChartScale(next, widget.width, settled: false).sampleStep,
  );

  UsageRange _transform(
    UsageRange origin,
    double scale,
    double from,
    double to,
  ) {
    final length = (origin.length / scale).clamp(1, chart.bounds.length);
    return chart.bounds.window(
      origin.start + origin.length * from - length * to,
      length,
    );
  }

  void _zoom(double factor) {
    final base = _visible;
    final next = _transform(base, factor, 0.5, 0.5);
    _wheelEnd?.cancel();
    _wheelEnd = null;
    _wheelLeft = null;
    setState(() => _preview = null);
    chart.onWindow(_fit(next));
  }

  UsageRange _interval(double a, double b) {
    final view = _visible;
    final step = _barStep;
    int bin(double x) =>
        ((view.start + view.length * x).floor().clamp(
              view.start,
              view.end - 1,
            ) ~/
            step) *
        step;
    return (
      start: math.max(view.start, bin(math.min(a, b))),
      end: math.min(view.end, bin(math.max(a, b)) + step),
    );
  }

  void _pointerSignal(PointerSignalEvent event, double width) {
    if (event is! PointerScrollEvent) return;
    GestureBinding.instance.pointerSignalResolver.register(event, (_) {
      final origin = _visible;
      final fraction = event.localPosition.dx / width;
      final delta = event.scrollDelta;
      final UsageRange next;
      if (delta.dx.abs() > delta.dy.abs()) {
        final left =
            ((_wheelLeft ?? origin.start) + delta.dx / width * origin.length)
                .clamp(chart.bounds.start, chart.bounds.end - origin.length)
                .toDouble();
        _wheelLeft = left;
        next = chart.bounds.window(left, origin.length);
      } else {
        _wheelLeft = null;
        next = _transform(
          origin,
          math.exp(-delta.dy.clamp(-240, 240) / 240),
          fraction,
          fraction,
        );
      }
      if (next != origin) setState(() => _preview = next);
      _wheelEnd?.cancel();
      _wheelEnd = Timer(const Duration(milliseconds: 120), _finishWheel);
    });
  }

  void _finishWheel() {
    _wheelEnd?.cancel();
    _wheelEnd = null;
    _wheelLeft = null;
    _commitWindow();
  }

  void _pointerStart(double x) {
    if (_wheelEnd != null) _finishWheel();
    _downX = x;
  }

  Widget _control(String label, Glyph glyph, VoidCallback? action) =>
      IconButton(
        key: ValueKey((glyph, action != null)),
        tooltip: label,
        onPressed: action,
        icon: GlyphIcon(glyph),
      );

  @override
  Widget build(BuildContext context) {
    final l = context.appLocalizations;
    final view = _visible;
    final width = widget.width;
    if (width <= 0) return const SizedBox.shrink();
    final selected = _brush ?? (_preview == null ? chart.selection : null);
    final range = selected ?? view;
    final scale = UsageChartScale(
      view,
      width,
      settled: _preview == null,
      selection: selected,
    );
    final failed = <UsageChartProvider>[];
    var loading = false;
    UsageChartSamples readSeries(String? app, String? domain, String search) {
      final pages = <int, List<UsageBin>>{};
      for (final tile in scale.tiles(view)) {
        final provider = usageChartProvider(
          chart.source,
          tile,
          app,
          search,
          domain: domain,
        );
        final result = ref.watch(provider);
        if (result.hasError) failed.add(provider);
        if (result.value case final bins?) {
          pages[tile.start] = bins;
        } else {
          loading = true;
        }
      }
      return UsageChartSamples(scale.sampleStep, pages);
    }

    final focusName =
        chart.domain ??
        chart.app ??
        (chart.search.isEmpty ? null : chart.search);
    final current = (
      all: readSeries(null, null, ''),
      focus: focusName == null
          ? null
          : readSeries(chart.app, chart.domain, chart.search),
    );
    if (!loading && failed.isEmpty) _loaded = current;
    final samples = loading && failed.isEmpty ? _loaded ?? current : current;
    _barStep =
        math.max(1, (scale.barStep / samples.all.step).round()) *
        samples.all.step;
    final totalsKnown =
        !loading &&
        failed.isEmpty &&
        range.start % scale.sampleStep == 0 &&
        range.end % scale.sampleStep == 0;
    final all = samples.all.summarize(view, range, _barStep);
    final focus = samples.focus?.summarize(view, range, _barStep);
    final shown = focus ?? all;
    final up = shown.up;
    final down = shown.down;
    final scheme = context.colorScheme;
    final download = context.colorScheme.primary;
    final upload = DashboardColors.of(context).series2;
    final grayDown = Color.alphaBlend(
      scheme.outline.withValues(alpha: 0.64),
      context.surfaceLevel.colorOf(scheme),
    );
    final grayUp = scheme.outlineVariant;
    final labelStyle = AppTextStyle.footnote.of(context).toTabular;
    Widget legend(String title, Color color, [String? value]) => Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 8,
      children: [
        ColoredBox(color: color, child: const SizedBox.square(dimension: 8)),
        Flexible(
          child: Text.rich(
            TextSpan(
              text: value == null ? title : '$title ',
              style: labelStyle,
              children: [
                if (value != null)
                  TextSpan(text: value, style: AppTextStyle.emphasis),
              ],
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
    final totals = Wrap(
      spacing: 16,
      runSpacing: 8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        legend(l.download, download, totalsKnown ? down.traffic.show : '–'),
        legend(l.upload, upload, totalsKnown ? up.traffic.show : '–'),
      ],
    );
    final controls = TonalButtonGroup(
      size: isDesktopPlatform ? TonalButtonSize.section : TonalButtonSize.bar,
      children: [
        _control(
          l.usageZoomOut,
          AppGlyphs.remove,
          view.length >= chart.bounds.length ? null : () => _zoom(0.5),
        ),
        _control(
          l.usageZoomIn,
          AppGlyphs.add,
          view.length == 1 ? null : () => _zoom(2),
        ),
        _control(
          l.usageClearRange,
          AppGlyphs.close,
          selected == null ? null : () => chart.onSelect(null),
        ),
      ],
    );
    final readout = selected == null
        ? null
        : Text(
            usageRangeLabel(context, selected),
            style: labelStyle.copyWith(color: download),
            textAlign: TextAlign.center,
          );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 8,
      children: [
        if (width >= MediaQuery.textScalerOf(context).scale(680))
          Row(
            spacing: 8,
            children: [
              totals,
              Expanded(child: readout ?? const SizedBox.shrink()),
              controls,
            ],
          )
        else ...[
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            runSpacing: 8,
            children: [totals, controls],
          ),
          ?readout,
        ],
        Listener(
          onPointerSignal: (e) => _pointerSignal(e, width),
          onPointerDown: (e) => _pointerStart(e.localPosition.dx),
          onPointerPanZoomStart: (e) => _pointerStart(e.localPosition.dx),
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            dragStartBehavior: DragStartBehavior.down,
            onTapUp: (d) {
              final x = d.localPosition.dx / width;
              chart.onSelect(_interval(x, x));
            },
            onScaleStart: (d) {
              _directDrag =
                  d.pointerCount == 1 &&
                  _downX != null &&
                  d.kind != PointerDeviceKind.trackpad;
              _origin = _visible;
              _anchor =
                  (d.pointerCount == 1 || d.kind == PointerDeviceKind.trackpad
                      ? _downX ?? d.localFocalPoint.dx
                      : d.localFocalPoint.dx) /
                  width;
              _downX = null;
            },
            onScaleUpdate: (d) {
              final x = d.localFocalPoint.dx / width;
              if (d.pointerCount == 1) {
                if (_directDrag) {
                  final range = _interval(_anchor, x);
                  if (range != _brush) setState(() => _brush = range);
                }
              } else {
                final next = _transform(_origin, d.scale, _anchor, x);
                if (next != _visible) setState(() => _preview = next);
              }
            },
            onScaleEnd: (d) {
              if (_brush case final brush?) {
                if (d.pointerCount == 0) chart.onSelect(brush);
                setState(() => _brush = null);
              } else {
                _commitWindow();
              }
            },
            child: Semantics(
              label: '${l.timeline}: ${usageRangeLabel(context, view)}',
              hint: l.usageRangeHint,
              value: totalsKnown
                  ? '${l.download}: ${down.traffic.show}, ${l.upload}: ${up.traffic.show}'
                  : null,
              container: true,
              child: SizedBox(
                height: 104,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    RepaintBoundary(
                      child: CustomPaint(
                        painter: _Bars(
                          bars: all.bars,
                          focus: focus?.bars,
                          step: _barStep,
                          view: view,
                          selected: selected,
                          peak: all.peak,
                          down: download,
                          up: upload,
                          grayDown: grayDown,
                          grayUp: grayUp,
                          grid: context.colorScheme.outlineVariant,
                        ),
                      ),
                    ),
                    PositionedDirectional(
                      start: 4,
                      top: 4,
                      child: IgnorePointer(
                        child: DecoratedBox(
                          decoration: ShapeDecoration(
                            color: context.surfaceLevel
                                .colorOf(context.colorScheme)
                                .withValues(alpha: 0.92),
                            shape: AppShape.sm,
                          ),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 4),
                            child: Text(
                              all.peak.traffic.show,
                              style: labelStyle,
                            ),
                          ),
                        ),
                      ),
                    ),
                    if (failed.isNotEmpty)
                      Center(
                        child: TextButton(
                          style: ButtonStyle(textStyle: labelStyle),
                          onPressed: () {
                            for (final provider in failed) {
                              ref.invalidate(provider);
                            }
                          },
                          child: Text(l.retry),
                        ),
                      )
                    else if (loading && samples.all.pages.isEmpty)
                      const Center(child: ActivityIndicator()),
                  ],
                ),
              ),
            ),
          ),
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Flexible(child: Text(_stamp(view.start), style: labelStyle)),
            Flexible(
              child: Text(
                _stamp(view.end),
                style: labelStyle,
                textAlign: TextAlign.end,
              ),
            ),
          ],
        ),
        if (focusName != null)
          Wrap(
            spacing: 16,
            runSpacing: 4,
            children: [
              legend(l.usageAllTraffic, grayDown),
              legend(
                focusName.isEmpty ? l.unknown : focusName,
                download,
                totalsKnown
                    ? '· ${usageShare(up + down, all.up + all.down, l.localeName)}'
                    : '· –',
              ),
            ],
          ),
      ],
    );
  }
}

class _Bars extends CustomPainter {
  const _Bars({
    required this.bars,
    required this.focus,
    required this.step,
    required this.view,
    required this.selected,
    required this.peak,
    required this.down,
    required this.up,
    required this.grayDown,
    required this.grayUp,
    required this.grid,
  });

  final Map<int, UsageBin> bars;
  final Map<int, UsageBin>? focus;
  final int step;
  final UsageRange view;
  final UsageRange? selected;
  final int peak;
  final Color down, up, grid, grayDown, grayUp;

  @override
  void paint(Canvas canvas, Size size) {
    double x(int tick) => (tick - view.start) * size.width / view.length;
    final paint = Paint()..color = grid;
    for (final y in [0.5, size.height / 2, size.height - 0.5]) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
    if (selected case final range?) {
      paint.color = down.withValues(alpha: 0.14);
      canvas.drawRect(
        Rect.fromLTRB(x(range.start), 0, x(range.end), size.height),
        paint,
      );
    }
    if (peak == 0) return;
    final unit = size.height / peak;
    void stack(
      double left,
      double right,
      UsageBin bin,
      Color download,
      Color upload,
    ) {
      final middle = size.height - bin.down * unit;
      paint.color = download;
      canvas.drawRect(Rect.fromLTRB(left, middle, right, size.height), paint);
      paint.color = upload;
      canvas.drawRect(
        Rect.fromLTRB(left, middle - bin.up * unit, right, middle),
        paint,
      );
    }

    for (final entry in bars.entries) {
      final left = math.max(0.0, x(entry.key) + usageBarGap / 2);
      final right = math.min(size.width, x(entry.key + step) - usageBarGap / 2);
      if (left >= right) continue;
      final b = entry.value;
      stack(
        left,
        right,
        b,
        focus == null ? down : grayDown,
        focus == null ? up : grayUp,
      );
      if (focus?[entry.key] case final selectedBin?) {
        stack(
          left,
          right,
          (
            up: math.min(selectedBin.up, b.up),
            down: math.min(selectedBin.down, b.down),
          ),
          down,
          up,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_Bars old) =>
      old.step != step ||
      old.view != view ||
      old.selected != selected ||
      old.up != up ||
      old.down != down ||
      old.grid != grid ||
      old.grayDown != grayDown ||
      old.grayUp != grayUp ||
      !mapEquals(old.focus, focus) ||
      !mapEquals(old.bars, bars);
}
