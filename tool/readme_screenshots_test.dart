// Generates the still screenshots referenced by the README into
// doc/screenshots/.
//
// Not part of the test suite (lives in tool/, so `flutter test` ignores
// it). Run explicitly after visual changes:
//
//   flutter test tool/readme_screenshots_test.dart
//
// Every chart is captured from the real widget pipeline at 2× device
// pixel ratio, so the images show exactly what the package renders. The
// cards, titles and numbers around the charts are plain Material widgets
// — the kind of chrome an app would put around a chart.

import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nichart/nichart.dart';

import 'readme_support.dart';

const Key _boundaryKey = Key('shot-boundary');

// Page and card surfaces for the two modes.
const _darkPage = Color(0xFF0B0D14);
const _darkCard = Color(0xFF141824);
const _lightPage = Color(0xFFF3F5FB);
const _lightCard = Color(0xFFFFFFFF);

bool _isDark(BuildContext context) =>
    Theme.of(context).brightness == Brightness.dark;

// ---------------------------------------------------------------------
// Data.
// ---------------------------------------------------------------------

final DateTime _start = DateTime(2026, 3, 1);

/// A smooth, slightly noisy upward series — deterministic.
List<TimePoint> _revenue({double lift = 0, int seed = 7}) {
  final random = math.Random(seed);
  return [
    for (var i = 0; i < 30; i++)
      TimePoint(
        _start.add(Duration(days: i)),
        22 +
            lift +
            i * 0.95 +
            math.sin(i / 3.1) * 6 +
            math.sin(i / 1.3) * 2.5 +
            random.nextDouble() * 3,
      ),
  ];
}

final List<TimePoint> _thisMonth = _revenue();
final List<TimePoint> _lastMonth = [
  for (final (i, p) in _revenue(lift: -6, seed: 21).indexed)
    TimePoint(p.time, p.value * 0.78 + math.cos(i / 4) * 3),
];

const _months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug'];

List<CategoryPoint> _monthly(List<double> values) => [
  for (final (i, v) in values.indexed) CategoryPoint(_months[i], v),
];

final _desktop = _monthly([42, 55, 48, 71, 64, 88, 79, 96]);
final _mobile = _monthly([28, 34, 41, 39, 52, 58, 67, 74]);
final _tablet = _monthly([12, 15, 14, 19, 17, 24, 21, 27]);

const _channels = [
  CategoryPoint('Direct', 42),
  CategoryPoint('Search', 27),
  CategoryPoint('Social', 18),
  CategoryPoint('Referral', 13),
];

List<DataPoint> _wave(double phase, double amplitude, double base) => [
  for (var i = 0; i <= 12; i++)
    DataPoint(
      i.toDouble(),
      base + math.sin(i / 1.9 + phase) * amplitude + i * 1.4,
    ),
];

List<DataPoint> _cloud(int seed, double cx, double cy, double spread) {
  final random = math.Random(seed);
  double gauss() =>
      (random.nextDouble() + random.nextDouble() + random.nextDouble()) / 1.5 -
      1;
  return [
    for (var i = 0; i < 46; i++)
      () {
        final dx = gauss() * spread;
        return DataPoint(cx + dx, cy + dx * 0.55 + gauss() * spread * 0.6);
      }(),
  ];
}

const _spark1 = <double>[4, 6, 5, 8, 7, 9, 8, 11, 10, 13, 12, 15, 14, 18];
const _spark2 = <double>[12, 11, 13, 10, 11, 9, 10, 8, 9, 7, 8, 7, 6, 6.5];
const _spark3 = <double>[3, 5, 4, 7, 6, 9, 5, 8, 11, 9, 13, 10, 14, 16];
const _sparkBars = <double>[5, 8, 6, 9, 12, 7, 10, 14, 11, 16];

// ---------------------------------------------------------------------
// Chrome: the cards an app would put around its charts.
// ---------------------------------------------------------------------

class _Card extends StatelessWidget {
  const _Card({
    required this.title,
    required this.child,
    this.subtitle,
    this.trailing,
    this.legend,
  });

  final String title;
  final String? subtitle;
  final Widget? trailing;
  final Widget? legend;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final dark = _isDark(context);
    final onSurface = Theme.of(context).colorScheme.onSurface;
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 16),
      decoration: BoxDecoration(
        color: dark ? _darkCard : _lightCard,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: onSurface.withValues(alpha: dark ? 0.07 : 0.05),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: dark ? 0.35 : 0.06),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: onSurface.withValues(alpha: 0.6),
                      ),
                    ),
                    if (subtitle != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        subtitle!,
                        style: TextStyle(
                          fontSize: 24,
                          height: 1.1,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.4,
                          color: onSurface,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              ?trailing,
            ],
          ),
          if (legend != null) ...[const SizedBox(height: 10), legend!],
          const SizedBox(height: 12),
          Expanded(child: child),
        ],
      ),
    );
  }
}

class _Delta extends StatelessWidget {
  const _Delta(this.text, {this.up = true});

  final String text;
  final bool up;

  @override
  Widget build(BuildContext context) {
    final color = up ? const Color(0xFF22C55E) : const Color(0xFFF43F5E);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(99),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: color,
        ),
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({
    required this.title,
    required this.value,
    required this.delta,
    required this.spark,
    this.up = true,
  });

  final String title;
  final String value;
  final String delta;
  final bool up;
  final Widget spark;

  @override
  Widget build(BuildContext context) {
    return _Card(
      title: title,
      subtitle: value,
      trailing: _Delta(delta, up: up),
      child: spark,
    );
  }
}

// ---------------------------------------------------------------------
// Scenes.
// ---------------------------------------------------------------------

Widget _areaScene() => _Card(
  title: 'Revenue',
  subtitle: r'$48.2k',
  trailing: const _Delta('+12.4%'),
  child: Chart(
    axes: ChartAxes.cartesian(
      x: const TimeAxis(),
      y: NumericAxis(min: 0, tickFormatter: (v) => '\$${v.round()}k'),
    ),
    interactions: [
      const Crosshair(),
      ChartTooltip(valueFormatter: (v) => '\$${v.toStringAsFixed(1)}k'),
    ],
    series: [
      AreaSeries<TimePoint>(data: _thisMonth, label: 'This month'),
      LineSeries<TimePoint>(
        data: _lastMonth,
        label: 'Last month',
        style: const LineStyle.context(),
      ),
    ],
  ),
);

List<Series<Object?>> get _lineSeries => [
  LineSeries<DataPoint>(data: _wave(0.2, 7, 30), label: 'North'),
  LineSeries<DataPoint>(data: _wave(2.1, 6, 22), label: 'South'),
  LineSeries<DataPoint>(data: _wave(4.0, 5, 12), label: 'West'),
];

Widget _lineScene() => _Card(
  title: 'Active users by region',
  legend: ChartLegend(series: _lineSeries),
  child: Chart(series: _lineSeries),
);

List<Series<Object?>> get _groupedSeries => [
  BarSeries<CategoryPoint>(data: _desktop, label: 'Desktop'),
  BarSeries<CategoryPoint>(data: _mobile, label: 'Mobile'),
];

Widget _barsScene() => _Card(
  title: 'Sessions by device',
  legend: ChartLegend(series: _groupedSeries),
  child: Chart(series: _groupedSeries),
);

List<Series<Object?>> get _stackedSeries => [
  BarSeries<CategoryPoint>(
    data: _desktop,
    label: 'Desktop',
    arrangement: BarArrangement.stacked,
  ),
  BarSeries<CategoryPoint>(
    data: _mobile,
    label: 'Mobile',
    arrangement: BarArrangement.stacked,
  ),
  BarSeries<CategoryPoint>(
    data: _tablet,
    label: 'Tablet',
    arrangement: BarArrangement.stacked,
  ),
];

Widget _stackedScene() => _Card(
  title: 'Orders by platform',
  legend: ChartLegend(series: _stackedSeries),
  child: Chart(series: _stackedSeries),
);

Widget _donutScene() => _Card(
  title: 'Traffic sources',
  child: Row(
    children: [
      Expanded(
        flex: 5,
        child: Builder(
          builder: (context) {
            final onSurface = Theme.of(context).colorScheme.onSurface;
            return DonutChart(
              data: _channels,
              center: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '84%',
                    style: TextStyle(
                      fontSize: 34,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.8,
                      color: onSurface,
                    ),
                  ),
                  Text(
                    'returning',
                    style: TextStyle(
                      fontSize: 12,
                      color: onSurface.withValues(alpha: 0.6),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
      const SizedBox(width: 20),
      Expanded(
        flex: 4,
        child: Builder(
          builder: (context) {
            final theme = ChartTheme.of(context);
            final onSurface = Theme.of(context).colorScheme.onSurface;
            return Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (final (i, c) in _channels.indexed)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 7),
                    child: Row(
                      children: [
                        Container(
                          width: 10,
                          height: 10,
                          decoration: BoxDecoration(
                            color: theme.palette[i],
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            c.category,
                            style: TextStyle(
                              fontSize: 13,
                              color: onSurface.withValues(alpha: 0.72),
                            ),
                          ),
                        ),
                        Text(
                          '${c.value.round()}%',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: onSurface,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    ],
  ),
);

List<Series<Object?>> get _scatterSeries => [
  ScatterSeries<DataPoint>(data: _cloud(3, 32, 38, 16), label: 'Plan A'),
  ScatterSeries<DataPoint>(data: _cloud(11, 62, 64, 18), label: 'Plan B'),
];

Widget _scatterScene() => _Card(
  title: 'Spend vs. retention',
  legend: ChartLegend(series: _scatterSeries),
  child: Chart(series: _scatterSeries),
);

Widget _statsScene() => Row(
  children: [
    const Expanded(
      child: _Stat(
        title: 'Visitors',
        value: '128.4k',
        delta: '+18.2%',
        spark: Sparkline(data: _spark1),
      ),
    ),
    const SizedBox(width: 16),
    Expanded(
      child: Builder(
        builder: (context) => _Stat(
          title: 'Bounce rate',
          value: '24.1%',
          delta: '-3.1%',
          up: false,
          spark: Sparkline(
            data: _spark2,
            color: ChartTheme.of(context).palette[3],
          ),
        ),
      ),
    ),
    const SizedBox(width: 16),
    Expanded(
      child: Builder(
        builder: (context) => _Stat(
          title: 'Signups',
          value: '3,912',
          delta: '+9.7%',
          spark: Sparkline.bars(
            data: _sparkBars,
            emphasizeLast: true,
            color: ChartTheme.of(context).palette[1],
          ),
        ),
      ),
    ),
  ],
);

Widget _heroScene() => Column(
  children: [
    SizedBox(
      height: 132,
      child: Row(
        children: [
          const Expanded(
            child: _Stat(
              title: 'Visitors',
              value: '128.4k',
              delta: '+18.2%',
              spark: Sparkline(data: _spark1),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Builder(
              builder: (context) => _Stat(
                title: 'Conversion',
                value: '4.86%',
                delta: '+0.9%',
                spark: Sparkline(
                  data: _spark3,
                  color: ChartTheme.of(context).palette[4],
                ),
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Builder(
              builder: (context) => _Stat(
                title: 'Bounce rate',
                value: '24.1%',
                delta: '-3.1%',
                up: false,
                spark: Sparkline(
                  data: _spark2,
                  color: ChartTheme.of(context).palette[3],
                ),
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Builder(
              builder: (context) => _Stat(
                title: 'Signups',
                value: '3,912',
                delta: '+9.7%',
                spark: Sparkline.bars(
                  data: _sparkBars,
                  emphasizeLast: true,
                  color: ChartTheme.of(context).palette[1],
                ),
              ),
            ),
          ),
        ],
      ),
    ),
    const SizedBox(height: 16),
    Expanded(
      child: Row(
        children: [
          Expanded(flex: 13, child: _areaScene()),
          const SizedBox(width: 16),
          Expanded(flex: 8, child: _donutSceneCompact()),
        ],
      ),
    ),
    const SizedBox(height: 16),
    SizedBox(
      height: 250,
      child: Row(
        children: [
          Expanded(child: _barsScene()),
          const SizedBox(width: 16),
          Expanded(child: _lineScene()),
        ],
      ),
    ),
  ],
);

Widget _donutSceneCompact() => _Card(
  title: 'Traffic sources',
  child: Column(
    children: [
      Expanded(
        child: Builder(
          builder: (context) {
            final onSurface = Theme.of(context).colorScheme.onSurface;
            return DonutChart(
              data: _channels,
              center: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '84%',
                    style: TextStyle(
                      fontSize: 30,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.8,
                      color: onSurface,
                    ),
                  ),
                  Text(
                    'returning',
                    style: TextStyle(
                      fontSize: 12,
                      color: onSurface.withValues(alpha: 0.6),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
      const SizedBox(height: 12),
      ChartLegend(
        series: [DonutSeries<CategoryPoint>(data: _channels)],
        alignment: WrapAlignment.center,
      ),
    ],
  ),
);

// ---------------------------------------------------------------------
// Capture.
// ---------------------------------------------------------------------

Widget _host(Widget scene, {required Size size, required bool dark}) {
  final scheme = ColorScheme.fromSeed(
    seedColor: readmeSeed,
    brightness: dark ? Brightness.dark : Brightness.light,
  );
  return MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: ThemeData(colorScheme: scheme, fontFamily: 'Roboto'),
    home: Scaffold(
      backgroundColor: dark ? _darkPage : _lightPage,
      body: Center(
        child: RepaintBoundary(
          key: _boundaryKey,
          child: Container(
            width: size.width,
            height: size.height,
            color: dark ? _darkPage : _lightPage,
            padding: const EdgeInsets.all(20),
            child: ChartThemeScope(
              // The charts sit on cards, not on the scheme's surface:
              // tell them, so marker rings cut out to the right color.
              theme: readmeChartTheme(scheme)
                  .copyWith(surfaceColor: dark ? _darkCard : _lightCard),
              child: scene,
            ),
          ),
        ),
      ),
    ),
  );
}

Future<void> _shot(
  WidgetTester tester,
  String name,
  Widget scene, {
  required Size size,
  required bool dark,
  Offset? hover,
}) async {
  await tester.binding.setSurfaceSize(
    Size(math.max(800, size.width), math.max(600, size.height)),
  );
  await tester.pumpWidget(_host(scene, size: size, dark: dark));
  await tester.pumpAndSettle();
  TestGesture? mouse;
  if (hover != null) {
    // Park a mouse over the chart (as a fraction of the capture) so the
    // crosshair and tooltip are part of the picture.
    final rect = tester.getRect(find.byKey(_boundaryKey));
    mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: Offset.zero);
    await mouse.moveTo(
      rect.topLeft + Offset(rect.width * hover.dx, rect.height * hover.dy),
    );
    await tester.pump();
  }
  final boundary = tester.renderObject<RenderRepaintBoundary>(
    find.byKey(_boundaryKey),
  );
  await tester.runAsync(() async {
    final image = await boundary.toImage(pixelRatio: 2);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    final file = File('doc/screenshots/$name.png')
      ..createSync(recursive: true)
      ..writeAsBytesSync(data!.buffer.asUint8List());
    // Emitted so the runner log shows what was produced.
    // ignore: avoid_print
    print('${file.path} — ${(file.lengthSync() / 1024).round()} KB');
  });
  await mouse?.removePointer();
  // Unmount so the next scene plays its own entrance from scratch.
  await tester.pumpWidget(const SizedBox());
}

void main() {
  testWidgets('generate README screenshots', (tester) async {
    await loadReadmeFonts(tester);
    // Tests flatten BoxShadows by default; the cards want their real ones.
    debugDisableShadows = false;
    addTearDown(() => tester.binding.setSurfaceSize(null));
    try {
      await _generate(tester);
    } finally {
      debugDisableShadows = true;
    }
  }, timeout: const Timeout(Duration(minutes: 10)));
}

Future<void> _generate(WidgetTester tester) async {
  const tile = Size(640, 400);
  const wide = Size(1280, 800);
  await _shot(tester, 'hero', _heroScene(), size: wide, dark: true);
  await _shot(tester, 'hero_light', _heroScene(), size: wide, dark: false);
  await _shot(tester, 'area', _areaScene(), size: tile, dark: false);
  await _shot(tester, 'line', _lineScene(), size: tile, dark: true);
  await _shot(tester, 'bars', _barsScene(), size: tile, dark: true);
  await _shot(tester, 'stacked', _stackedScene(), size: tile, dark: false);
  await _shot(tester, 'donut', _donutScene(), size: tile, dark: false);
  await _shot(tester, 'scatter', _scatterScene(), size: tile, dark: true);
  await _shot(
    tester,
    'tooltip',
    _areaScene(),
    size: tile,
    dark: true,
    hover: const Offset(0.46, 0.40),
  );
  await _shot(
    tester,
    'bar_hover',
    _barsScene(),
    size: tile,
    dark: true,
    hover: const Offset(0.60, 0.5),
  );
  await _shot(
    tester,
    'sparklines',
    _statsScene(),
    size: const Size(960, 172),
    dark: true,
  );
}
