import 'dart:ui';

import 'package:flutter/foundation.dart' show listEquals;
import 'package:meta/meta.dart';

import 'area_fill.dart';

/// How consecutive points of a line series are connected.
enum LineInterpolation {
  /// Monotone cubic (Fritsch–Carlson) — smooth with no overshoot.
  /// The default.
  monotone,

  /// Straight segments between points.
  linear,
}

/// Visual style for a `LineSeries` or `AreaSeries`.
///
/// The defaults are the product: a 2.5 px round-capped monotone-smooth
/// stroke that runs through a two-tone gradient and floats on a soft
/// colored glow. Add [area] for the signature gradient fill, and use
/// [LineStyle.context] for a muted, dashed comparison series ("last
/// period" next to "this period").
///
/// ```dart
/// LineSeries(data: thisPeriod, style: LineStyle(area: AreaFill.gradient()))
/// LineSeries(data: lastPeriod, style: const LineStyle.context())
/// ```
@immutable
class LineStyle {
  /// Creates a line style. Every parameter has an opinionated default.
  const LineStyle({
    this.strokeWidth = 2.5,
    this.interpolation = LineInterpolation.monotone,
    this.dashPattern,
    this.color,
    this.gradient,
    this.area,
    this.glow,
    this.endMarker = false,
  }) : isContext = false;

  /// A muted, dashed style for comparison ("context") series.
  ///
  /// Renders in the theme's `contextColor` (a low-emphasis gray) with a
  /// dash pattern, so the primary series stays the hero.
  const LineStyle.context({
    this.strokeWidth = 1.5,
    this.interpolation = LineInterpolation.monotone,
    this.dashPattern = const <double>[6, 4],
  }) : color = null,
       gradient = null,
       area = null,
       glow = false,
       endMarker = false,
       isContext = true;

  /// Stroke width in logical pixels.
  final double strokeWidth;

  /// How points are connected.
  final LineInterpolation interpolation;

  /// Alternating on/off dash lengths, or null for a solid stroke.
  final List<double>? dashPattern;

  /// Explicit stroke color. When null the color comes from the series
  /// (`Series.color`) or the theme palette; context styles use the theme's
  /// `contextColor`.
  final Color? color;

  /// Explicit stroke gradient, running left to right along the x axis.
  ///
  /// When null the stroke uses the automatic two-tone gradient derived
  /// from the series color (or a flat color when the theme's
  /// `ChartEffects.gradients` is off). Pass a single color for a flat
  /// stroke on this series only.
  final List<Color>? gradient;

  /// Fill painted between the line and the baseline, or null for none.
  final AreaFill? area;

  /// Whether the stroke floats on a soft colored glow.
  ///
  /// When null (the default) the glow follows the theme's
  /// `ChartEffects.glow` and is skipped where it would only add mud:
  /// dashed strokes, muted series and very dense series.
  final bool? glow;

  /// Whether the last point is marked with a dot — the "you are here"
  /// marker of a live or to-date series. It rides the tip of the stroke
  /// during the entrance animation.
  final bool endMarker;

  /// Whether this is a muted comparison style created with
  /// [LineStyle.context].
  final bool isContext;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! LineStyle) return false;
    final a = dashPattern;
    final b = other.dashPattern;
    final dashEqual =
        identical(a, b) ||
        (a != null &&
            b != null &&
            a.length == b.length &&
            () {
              for (var i = 0; i < a.length; i++) {
                if (a[i] != b[i]) return false;
              }
              return true;
            }());
    return other.strokeWidth == strokeWidth &&
        other.interpolation == interpolation &&
        dashEqual &&
        other.color == color &&
        listEquals(other.gradient, gradient) &&
        other.area == area &&
        other.glow == glow &&
        other.endMarker == endMarker &&
        other.isContext == isContext;
  }

  @override
  int get hashCode => Object.hash(
    strokeWidth,
    interpolation,
    dashPattern == null ? null : Object.hashAll(dashPattern!),
    color,
    gradient == null ? null : Object.hashAll(gradient!),
    area,
    glow,
    endMarker,
    isContext,
  );
}
