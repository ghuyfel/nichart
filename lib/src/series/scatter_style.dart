import 'dart:ui';

import 'package:meta/meta.dart';

/// Visual style for a `ScatterSeries`.
///
/// Defaults are the product: translucent markers inside a crisp
/// full-color ring, so single points stay sharp while overlapping ones
/// build up into visible density.
@immutable
class ScatterStyle {
  /// Creates a scatter style. Every parameter has an opinionated default.
  const ScatterStyle({
    this.radius = 4.5,
    this.opacity = 0.42,
    this.strokeWidth = 1.5,
    this.color,
  });

  /// Marker radius in logical pixels.
  final double radius;

  /// Opacity of the marker fill. Translucent by default so overlapping
  /// points read as density instead of hiding each other.
  final double opacity;

  /// Width of the full-color ring around each marker; 0 draws none. Very
  /// large series (drawn as one point batch) skip the ring.
  final double strokeWidth;

  /// Explicit marker color. When null the color comes from the series
  /// (`Series.color`) or the theme palette.
  final Color? color;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ScatterStyle &&
          other.radius == radius &&
          other.opacity == opacity &&
          other.strokeWidth == strokeWidth &&
          other.color == color;

  @override
  int get hashCode => Object.hash(radius, opacity, strokeWidth, color);
}
