import 'dart:math' as math;
import 'dart:ui';

import '../core/coordinate_space.dart';
import '../style/chart_theme.dart';
import '../style/color_effects.dart';
import 'area_fill.dart';
import 'line_style.dart';
import 'monotone_spline.dart';
import 'series_painter.dart';

/// Above this many painted points a line is too dense for a glow to read
/// as anything but haze, so the automatic glow is skipped.
const int _kGlowMaxPoints = 512;

/// End-marker geometry: a series-color dot inside a surface ring.
const double _kEndMarkerRadius = 3.5;
const double _kEndMarkerRing = 2;

/// Paints a `LineSeries` or `AreaSeries`: an optional area fill below a
/// smooth (or linear) gradient stroke that floats on a soft glow.
class LineSeriesPainter extends SeriesPainter {
  /// Creates a painter for the given domain-space [points].
  ///
  /// [seriesColor] is the already-resolved palette/series color; the
  /// [style] may still override it (explicit color or context styling).
  /// [opacityFactor] mutes the whole series (used by `SeriesEmphasis`).
  /// [morphFrom], when set, holds previous-data points aligned index-wise
  /// with [points]; the painter lerps between the two by the `morph`
  /// progress.
  const LineSeriesPainter({
    required this.points,
    required this.style,
    required this.seriesColor,
    this.opacityFactor = 1,
    this.morphFrom,
  });

  /// Series data in domain space (`dx` = x value, `dy` = y value).
  final List<Offset> points;

  /// Previous-data points aligned to [points], or null when not morphing.
  final List<Offset>? morphFrom;

  /// The visual style to paint with.
  final LineStyle style;

  /// Resolved base color for this series.
  final Color seriesColor;

  /// Opacity multiplier for the whole series (1 = full).
  final double opacityFactor;

  @override
  void paint(
    Canvas canvas,
    CoordinateSpace space,
    ChartTheme theme, {
    double entrance = 1,
    double morph = 1,
  }) {
    if (entrance <= 0) return;
    final display = _displayPoints(morph);
    final pixels = <Offset>[
      for (final p in display)
        if (p.dx.isFinite && p.dy.isFinite) space.toPixel(p),
    ];
    if (pixels.isEmpty) return;

    final color = fade(
      style.color ?? (style.isContext ? theme.contextColor : seriesColor),
      opacityFactor,
    );

    if (pixels.length == 1) {
      // A single datum still deserves to be visible: draw a dot.
      canvas.drawCircle(
        pixels.first,
        style.strokeWidth * entrance,
        Paint()..color = color,
      );
      return;
    }

    final fullPath = style.interpolation == LineInterpolation.monotone
        ? monotonePath(pixels)
        : linearPath(pixels);
    // Progressive reveal along the path length during the entrance.
    var path = entrance < 1 ? _trimPath(fullPath, entrance) : fullPath;

    final area = style.area;
    if (area != null) {
      final frontier = entrance < 1 ? path.getBounds().right : double.infinity;
      _paintArea(canvas, space, pixels, fullPath, area, color, frontier);
    }

    final dash = style.dashPattern;
    final dashed = dash != null && dash.isNotEmpty;
    // Where the stroke currently ends — the end marker rides this tip.
    final tip = style.endMarker ? _pathEnd(path) : null;
    if (dashed) path = dashPath(path, dash);

    // Stroke colors: context and explicitly flat styles stay one color,
    // everything else runs through a left-to-right gradient.
    final colors = style.isContext
        ? <Color>[color]
        : <Color>[
            for (final c in seriesGradient(
              color,
              theme,
              override: style.gradient,
            ))
              style.gradient == null ? c : fade(c, opacityFactor),
          ];
    // The gradient is anchored to the plot, not to the data, so it stays
    // put while the series pans, zooms or morphs underneath it.
    final left = space.plotArea.left;
    final right = space.plotArea.right;
    Shader? shaderFor(List<Color> stops) => stops.length < 2 || right <= left
        ? null
        : Gradient.linear(
            Offset(left, 0),
            Offset(right, 0),
            stops,
            evenStops(stops.length),
          );

    final glowStrength = theme.effects.glow;
    final glow =
        style.glow ??
        (!dashed && opacityFactor >= 1 && pixels.length <= _kGlowMaxPoints);
    if (glow && glowStrength > 0) {
      // A blurred copy of the stroke, dropped slightly below it: a neon
      // halo on dark surfaces, a soft colored shadow on light ones.
      final dark = theme.brightness == Brightness.dark;
      final alpha = ((dark ? 0.55 : 0.34) * glowStrength).clamp(0.0, 1.0);
      final glowColors = <Color>[for (final c in colors) fade(c, alpha)];
      final glowPaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = style.strokeWidth + 1.5
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, dark ? 7 : 5);
      final shader = shaderFor(glowColors);
      if (shader != null) {
        glowPaint.shader = shader;
      } else {
        glowPaint.color = glowColors.first;
      }
      canvas.save();
      canvas.translate(0, dark ? 3 : 5);
      canvas.drawPath(path, glowPaint);
      canvas.restore();
    }

    final strokePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = style.strokeWidth
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final shader = shaderFor(colors);
    if (shader != null) {
      strokePaint.shader = shader;
    } else {
      strokePaint.color = colors.first;
    }
    canvas.drawPath(path, strokePaint);

    if (tip != null) {
      final t = right <= left
          ? 1.0
          : ((tip.dx - left) / (right - left)).clamp(0.0, 1.0);
      _paintEndMarker(canvas, theme, tip, _sample(colors, t));
    }
  }

  List<Offset> _displayPoints(double morph) {
    final from = morphFrom;
    if (from == null || morph >= 1) return points;
    return <Offset>[
      for (var i = 0; i < points.length; i++)
        Offset.lerp(i < from.length ? from[i] : points[i], points[i], morph)!,
    ];
  }

  void _paintArea(
    Canvas canvas,
    CoordinateSpace space,
    List<Offset> pixels,
    Path linePath,
    AreaFill area,
    Color lineColor,
    double frontier,
  ) {
    // Baseline: y = 0 when it is inside the domain, else the domain edge
    // nearest zero.
    final yScale = space.yScale;
    final baseValue = yScale.min <= 0 && yScale.max >= 0
        ? 0.0
        : (yScale.min > 0 ? yScale.min : yScale.max);
    final baseY = space.yToPixel(baseValue);

    final fillPath = Path.from(linePath)
      ..lineTo(pixels.last.dx, baseY)
      ..lineTo(pixels.first.dx, baseY)
      ..close();

    final fillColor = area.color == null
        ? lineColor
        : fade(area.color!, opacityFactor);
    final peak = fillColor.withValues(alpha: fillColor.a * area.opacity);

    final fillPaint = Paint();
    if (area.mode == AreaFillMode.solid) {
      fillPaint.color = peak;
    } else {
      // Gradient from the data edge (the point furthest from the baseline)
      // easing out to transparent at the baseline — most of the color sits
      // right under the line, where it reads as depth rather than weight.
      var extremeY = pixels.first.dy;
      for (final p in pixels) {
        if ((p.dy - baseY).abs() > (extremeY - baseY).abs()) {
          extremeY = p.dy;
        }
      }
      if ((extremeY - baseY).abs() < 1) {
        fillPaint.color = peak; // Degenerate flat area: flat fill.
      } else {
        fillPaint.shader = Gradient.linear(
          Offset(0, extremeY),
          Offset(0, baseY),
          <Color>[
            peak,
            peak.withValues(alpha: peak.a * 0.38),
            fillColor.withValues(alpha: 0),
          ],
          const <double>[0, 0.55, 1],
        );
      }
    }

    if (frontier.isFinite) {
      // Entrance: only fill up to the revealed part of the stroke.
      canvas.save();
      canvas.clipRect(
        Rect.fromLTRB(
          space.plotArea.left - 8,
          space.plotArea.top - 8,
          frontier,
          space.plotArea.bottom + 8,
        ),
      );
      canvas.drawPath(fillPath, fillPaint);
      canvas.restore();
    } else {
      canvas.drawPath(fillPath, fillPaint);
    }
  }

  void _paintEndMarker(
    Canvas canvas,
    ChartTheme theme,
    Offset center,
    Color color,
  ) {
    final glowStrength = theme.effects.glow;
    if (glowStrength > 0) {
      canvas.drawCircle(
        center,
        _kEndMarkerRadius + _kEndMarkerRing + 4,
        Paint()..color = fade(color, (0.24 * glowStrength).clamp(0.0, 1.0)),
      );
    }
    canvas.drawCircle(
      center,
      _kEndMarkerRadius + _kEndMarkerRing,
      Paint()..color = fade(theme.surfaceColor, opacityFactor),
    );
    canvas.drawCircle(center, _kEndMarkerRadius, Paint()..color = color);
  }

  /// The color at fraction [t] along evenly spaced [colors].
  Color _sample(List<Color> colors, double t) {
    if (colors.length == 1) return colors.first;
    final scaled = t * (colors.length - 1);
    final i = scaled.floor().clamp(0, colors.length - 2);
    return Color.lerp(colors[i], colors[i + 1], scaled - i)!;
  }

  Offset? _pathEnd(Path path) {
    Offset? end;
    for (final metric in path.computeMetrics()) {
      end = metric.getTangentForOffset(metric.length)?.position ?? end;
    }
    return end;
  }

  Path _trimPath(Path source, double fraction) {
    final metrics = source.computeMetrics().toList();
    var total = 0.0;
    for (final m in metrics) {
      total += m.length;
    }
    var remaining = total * fraction;
    final dest = Path();
    for (final m in metrics) {
      if (remaining <= 0) break;
      final take = math.min(remaining, m.length);
      dest.addPath(m.extractPath(0, take), Offset.zero);
      remaining -= take;
    }
    return dest;
  }
}
