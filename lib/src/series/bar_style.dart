import 'dart:ui';

import 'package:flutter/foundation.dart' show listEquals;
import 'package:meta/meta.dart';

/// How multiple `BarSeries` share a category band.
enum BarArrangement {
  /// Series sit side by side within the band. The default.
  grouped,

  /// Series stack on top of each other, positives up and negatives down,
  /// with a 2 px gap between segments.
  stacked,
}

/// Visual style for a `BarSeries`.
///
/// Defaults are the product: bars at most 36 px thick, rounded on the data
/// end only (square at the baseline) and filled with a two-tone gradient
/// that brightens toward the data end.
@immutable
class BarStyle {
  /// Creates a bar style. Every parameter has an opinionated default.
  const BarStyle({
    this.maxThickness = 36,
    this.cornerRadius = 7,
    this.color,
    this.gradient,
    this.mutedOpacity = 0.3,
  });

  /// Maximum bar thickness in logical pixels. Bars shrink to fit their
  /// band but never grow beyond this.
  final double maxThickness;

  /// Corner radius on the data end of the bar (the baseline end is always
  /// square). Clamped to half the bar thickness.
  final double cornerRadius;

  /// Explicit bar color. When null the color comes from the series
  /// (`Series.color`) or the theme palette.
  final Color? color;

  /// Explicit fill gradient, running from the baseline to the data end.
  ///
  /// When null the fill uses the automatic two-tone gradient derived from
  /// the bar color (or a flat color when the theme's
  /// `ChartEffects.gradients` is off). Pass a single color for flat bars
  /// on this series only.
  final List<Color>? gradient;

  /// Opacity multiplier applied to non-emphasized bars when
  /// `BarSeries.emphasizedIndex` (or `Sparkline.bars(emphasizeLast:)`)
  /// highlights one bar.
  final double mutedOpacity;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is BarStyle &&
          other.maxThickness == maxThickness &&
          other.cornerRadius == cornerRadius &&
          other.color == color &&
          listEquals(other.gradient, gradient) &&
          other.mutedOpacity == mutedOpacity;

  @override
  int get hashCode => Object.hash(
    maxThickness,
    cornerRadius,
    color,
    gradient == null ? null : Object.hashAll(gradient!),
    mutedOpacity,
  );
}
