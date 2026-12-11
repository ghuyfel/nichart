import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/gestures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nichart/nichart.dart';
// Painters and color helpers are internal plumbing, not public API.
import 'package:nichart/src/core/coordinate_space.dart';
import 'package:nichart/src/series/bar_painter.dart';
import 'package:nichart/src/series/line_painter.dart';
import 'package:nichart/src/style/color_effects.dart';

const Size _size = Size(200, 100);

/// A 200×100 plot over x ∈ [0, 10], y ∈ [0, 10].
CoordinateSpace get _space => CoordinateSpace(
  plotArea: Offset.zero & _size,
  xScale: const NumericScale(min: 0, max: 10),
  yScale: const NumericScale(min: 0, max: 10),
);

/// Rasterizes [paint] onto a transparent 200×100 canvas and returns a
/// pixel reader.
Future<Color Function(int x, int y)> _raster(
  WidgetTester tester,
  void Function(Canvas canvas) paint,
) async {
  final recorder = ui.PictureRecorder();
  paint(Canvas(recorder));
  final picture = recorder.endRecording();
  late ByteData bytes;
  await tester.runAsync(() async {
    final image = await picture.toImage(
      _size.width.toInt(),
      _size.height.toInt(),
    );
    bytes = (await image.toByteData(format: ui.ImageByteFormat.rawRgba))!;
    image.dispose();
  });
  picture.dispose();
  return (int x, int y) {
    final i = (y * _size.width.toInt() + x) * 4;
    return Color.fromARGB(
      bytes.getUint8(i + 3),
      bytes.getUint8(i),
      bytes.getUint8(i + 1),
      bytes.getUint8(i + 2),
    );
  };
}

/// A flat horizontal line at y = 5 (pixel row 50).
const _flatLine = <Offset>[Offset(0, 5), Offset(10, 5)];

void main() {
  group('ChartEffects', () {
    test('defaults are on; flat() turns everything off', () {
      const effects = ChartEffects();
      expect(effects.gradients, isTrue);
      expect(effects.glow, 1);
      const flat = ChartEffects.flat();
      expect(flat.gradients, isFalse);
      expect(flat.glow, 0);
    });

    test('value semantics', () {
      expect(const ChartEffects(), const ChartEffects());
      expect(const ChartEffects().hashCode, const ChartEffects().hashCode);
      expect(const ChartEffects(glow: 0.5), isNot(const ChartEffects()));
      expect(
        const ChartEffects(gradients: false, glow: 0),
        const ChartEffects.flat(),
      );
    });

    test('themes carry effects, a dashed grid and a crosshair color', () {
      final theme = ChartTheme.light();
      expect(theme.effects, const ChartEffects());
      expect(theme.gridDashPattern, isNotEmpty);
      expect(theme.crosshairColor, isNotNull);

      final flat = theme.copyWith(
        effects: const ChartEffects.flat(),
        gridDashPattern: const <double>[],
      );
      expect(flat.effects, const ChartEffects.flat());
      expect(flat.gridDashPattern, isEmpty);
      expect(flat, isNot(theme));
      expect(flat.palette, theme.palette);
    });
  });

  group('accentOf', () {
    test('rotates the hue of saturated colors and keeps alpha', () {
      const indigo = Color(0xFF5B7CFA);
      final accent = accentOf(indigo);
      expect(accent, isNot(indigo));
      expect(accent.a, indigo.a);
      final from = HSLColor.fromColor(indigo);
      final to = HSLColor.fromColor(accent);
      expect((from.hue - to.hue).abs(), closeTo(24, 0.5));
      expect(to.lightness, greaterThanOrEqualTo(from.lightness));

      final translucent = accentOf(indigo.withValues(alpha: 0.5));
      expect(translucent.a, closeTo(0.5, 0.01));
    });

    test('never lifts colors that are already light', () {
      const light = Color(0xFF7C97FF); // Dark-mode indigo, lightness ~0.74.
      expect(
        HSLColor.fromColor(accentOf(light)).lightness,
        closeTo(HSLColor.fromColor(light).lightness, 0.005),
      );
    });

    test('leaves neutral colors neutral', () {
      final accent = HSLColor.fromColor(accentOf(const Color(0xFF808080)));
      expect(accent.saturation, lessThan(0.01));
    });

    test('strength scales the effect down to nothing', () {
      const teal = Color(0xFF14B8A6);
      expect(accentOf(teal, strength: 0), teal);
      final half = HSLColor.fromColor(accentOf(teal, strength: 0.5));
      final full = HSLColor.fromColor(accentOf(teal));
      final base = HSLColor.fromColor(teal);
      expect(
        (base.hue - half.hue).abs(),
        lessThan((base.hue - full.hue).abs()),
      );
    });
  });

  group('seriesGradient', () {
    const base = Color(0xFF14B8A6);

    test('is two-tone by default and flat without gradients', () {
      final theme = ChartTheme.light();
      expect(seriesGradient(base, theme), [base, accentOf(base)]);
      expect(
        seriesGradient(
          base,
          theme.copyWith(effects: const ChartEffects.flat()),
        ),
        [base],
      );
    });

    test('an explicit override always wins', () {
      const override = [Color(0xFFFF0000), Color(0xFF0000FF)];
      final flat = ChartTheme.light().copyWith(
        effects: const ChartEffects.flat(),
      );
      expect(seriesGradient(base, flat, override: override), override);
    });
  });

  group('style value semantics', () {
    test('LineStyle compares gradient, glow and endMarker', () {
      expect(const LineStyle(), const LineStyle());
      expect(const LineStyle().hashCode, const LineStyle().hashCode);
      expect(const LineStyle(glow: false), isNot(const LineStyle()));
      expect(const LineStyle(endMarker: true), isNot(const LineStyle()));
      expect(
        const LineStyle(gradient: [Color(0xFF000000), Color(0xFFFFFFFF)]),
        const LineStyle(gradient: [Color(0xFF000000), Color(0xFFFFFFFF)]),
      );
      expect(
        const LineStyle(gradient: [Color(0xFF000000)]),
        isNot(const LineStyle()),
      );
    });

    test('context lines never glow or carry a gradient', () {
      const style = LineStyle.context();
      expect(style.glow, isFalse);
      expect(style.gradient, isNull);
      expect(style.endMarker, isFalse);
    });

    test('BarStyle and ScatterStyle compare their new fields', () {
      expect(const BarStyle(), const BarStyle());
      expect(
        const BarStyle(gradient: [Color(0xFF000000)]),
        isNot(const BarStyle()),
      );
      expect(const ScatterStyle(), const ScatterStyle());
      expect(const ScatterStyle(strokeWidth: 0), isNot(const ScatterStyle()));
    });
  });

  group('line painting', () {
    const color = Color(0xFF14B8A6);

    testWidgets('the stroke runs through a left-to-right gradient', (
      tester,
    ) async {
      final pixel = await _raster(
        tester,
        (canvas) => const LineSeriesPainter(
          points: _flatLine,
          style: LineStyle(glow: false),
          seriesColor: color,
        ).paint(canvas, _space, ChartTheme.light()),
      );
      expect(pixel(10, 50).a, 1);
      expect(pixel(190, 50).a, 1);
      expect(pixel(10, 50), isNot(pixel(190, 50)));
    });

    testWidgets('flat effects paint one solid color and no glow', (
      tester,
    ) async {
      final flat = ChartTheme.light().copyWith(
        effects: const ChartEffects.flat(),
      );
      final pixel = await _raster(
        tester,
        (canvas) => const LineSeriesPainter(
          points: _flatLine,
          style: LineStyle(),
          seriesColor: color,
        ).paint(canvas, _space, flat),
      );
      expect(pixel(10, 50), color);
      expect(pixel(190, 50), color);
      // Well below the 2.5 px stroke: nothing painted.
      expect(pixel(100, 58).a, 0);
    });

    testWidgets('a single-color gradient is a flat stroke', (tester) async {
      const red = Color(0xFFFF0000);
      final pixel = await _raster(
        tester,
        (canvas) => const LineSeriesPainter(
          points: _flatLine,
          style: LineStyle(gradient: [red], glow: false),
          seriesColor: color,
        ).paint(canvas, _space, ChartTheme.light()),
      );
      expect(pixel(10, 50), red);
      expect(pixel(190, 50), red);
    });

    testWidgets('the glow spills below the stroke, and can be disabled', (
      tester,
    ) async {
      Future<double> alphaBelow(LineStyle style) async {
        final pixel = await _raster(
          tester,
          (canvas) => LineSeriesPainter(
            points: _flatLine,
            style: style,
            seriesColor: color,
          ).paint(canvas, _space, ChartTheme.light()),
        );
        return pixel(100, 58).a;
      }

      expect(await alphaBelow(const LineStyle()), greaterThan(0.05));
      expect(await alphaBelow(const LineStyle(glow: false)), 0);
      // Dashed strokes skip the automatic glow…
      expect(await alphaBelow(const LineStyle(dashPattern: [6, 4])), 0);
      // …unless it is asked for explicitly.
      expect(
        await alphaBelow(const LineStyle(dashPattern: [6, 4], glow: true)),
        greaterThan(0),
      );
    });

    testWidgets('muted series lose their glow', (tester) async {
      final pixel = await _raster(
        tester,
        (canvas) => const LineSeriesPainter(
          points: _flatLine,
          style: LineStyle(),
          seriesColor: color,
          opacityFactor: 0.3,
        ).paint(canvas, _space, ChartTheme.light()),
      );
      expect(pixel(100, 58).a, 0);
    });

    testWidgets('the end marker sits on the last point', (tester) async {
      // Ends mid-plot so the marker is clear of the canvas edge.
      const points = <Offset>[Offset(0, 5), Offset(5, 5)];
      Future<Color> pixelAboveEnd(LineStyle style) async {
        final pixel = await _raster(
          tester,
          (canvas) => LineSeriesPainter(
            points: points,
            style: style,
            seriesColor: color,
          ).paint(canvas, _space, ChartTheme.light()),
        );
        // 5 px above the last point: inside the marker's surface ring,
        // outside the stroke.
        return pixel(100, 45);
      }

      expect((await pixelAboveEnd(const LineStyle(glow: false))).a, 0);
      expect(
        await pixelAboveEnd(const LineStyle(glow: false, endMarker: true)),
        ChartTheme.light().surfaceColor,
      );
    });
  });

  group('bar painting', () {
    const color = Color(0xFF5B7CFA);
    const entries = <BarEntry>[BarEntry(x: 5, from: 0, to: 8, index: 0)];

    BarSeriesPainter painter({BarStyle style = const BarStyle()}) =>
        BarSeriesPainter(
          entries: entries,
          style: style,
          seriesColor: color,
          slotIndex: 0,
          slotCount: 1,
          domainBand: 1,
        );

    testWidgets('bars brighten from the baseline to the data end', (
      tester,
    ) async {
      final pixel = await _raster(
        tester,
        (canvas) => painter().paint(canvas, _space, ChartTheme.light()),
      );
      final base = pixel(100, 98);
      final top = pixel(100, 30);
      expect(base.a, 1);
      expect(top.a, 1);
      expect(base, isNot(top));
      expect(
        HSLColor.fromColor(top).lightness,
        greaterThan(HSLColor.fromColor(base).lightness),
      );
    });

    testWidgets('flat effects and single-color gradients paint flat bars', (
      tester,
    ) async {
      final flat = ChartTheme.light().copyWith(
        effects: const ChartEffects.flat(),
      );
      var pixel = await _raster(
        tester,
        (canvas) => painter().paint(canvas, _space, flat),
      );
      expect(pixel(100, 98), color);
      expect(pixel(100, 30), color);

      const red = Color(0xFFFF0000);
      pixel = await _raster(
        tester,
        (canvas) =>
            painter(style: const BarStyle(gradient: [red]))
                .paint(canvas, _space, ChartTheme.light()),
      );
      expect(pixel(100, 98), red);
      expect(pixel(100, 30), red);
    });
  });

  group('widgets', () {
    Widget host(Widget child, {ChartTheme? theme}) => MaterialApp(
      home: Scaffold(
        body: Center(
          child: SizedBox(
            width: 400,
            height: 300,
            child: theme == null
                ? child
                : ChartThemeScope(theme: theme, child: child),
          ),
        ),
      ),
    );

    const points = [DataPoint(0, 2), DataPoint(1, 5), DataPoint(2, 3)];
    const categories = [
      CategoryPoint('A', 3),
      CategoryPoint('B', 5),
      CategoryPoint('C', 2),
    ];

    testWidgets('every series type renders with flat effects', (tester) async {
      final flat = ChartTheme.light().copyWith(
        effects: const ChartEffects.flat(),
        gridDashPattern: const <double>[],
      );
      for (final chart in <Widget>[
        Chart(series: [AreaSeries<DataPoint>(data: points)]),
        Chart(series: [BarSeries<CategoryPoint>(data: categories)]),
        Chart(series: [ScatterSeries<DataPoint>(data: points)]),
        const DonutChart(data: categories),
        const Sparkline(data: [1, 3, 2, 5]),
      ]) {
        await tester.pumpWidget(host(chart, theme: flat));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      }
    });

    testWidgets('explicit gradients, end markers and ringless scatter render', (
      tester,
    ) async {
      await tester.pumpWidget(
        host(
          Chart(
            series: [
              LineSeries<DataPoint>(
                data: points,
                style: const LineStyle(
                  gradient: [Color(0xFFFF7A18), Color(0xFFAF002D)],
                  endMarker: true,
                ),
              ),
              ScatterSeries<DataPoint>(
                data: points,
                style: const ScatterStyle(strokeWidth: 0),
              ),
            ],
          ),
        ),
      );
      // Mid-entrance: the end marker rides the tip of the reveal.
      await tester.pump(const Duration(milliseconds: 120));
      expect(tester.takeException(), isNull);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      await tester.pumpWidget(
        host(
          Chart(
            series: [
              BarSeries<CategoryPoint>(
                data: categories,
                emphasizedIndex: 1,
                style: const BarStyle(
                  gradient: [Color(0xFF7C3AED), Color(0xFFF43F5E)],
                ),
              ),
            ],
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });

    testWidgets('hovering bars paints the band highlight without errors', (
      tester,
    ) async {
      await tester.pumpWidget(
        host(Chart(series: [BarSeries<CategoryPoint>(data: categories)])),
      );
      await tester.pumpAndSettle();
      final gesture = await tester.createGesture(kind: PointerDeviceKind.mouse);
      await gesture.addPointer(location: Offset.zero);
      addTearDown(gesture.removePointer);
      await gesture.moveTo(tester.getCenter(find.byType(Chart)));
      await tester.pump();
      expect(tester.takeException(), isNull);
    });
  });
}
