// Internal color helpers behind the default "depth" look: the two-tone
// gradients and soft glows the painters derive from a single series
// color. Not exported — the public surface is `ChartEffects` and the
// per-style `gradient` overrides.

import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/painting.dart' show HSLColor;

import 'chart_theme.dart';

/// Hue rotation (degrees) between a series color and its accent.
const double _kAccentHueShift = -24;

/// Largest lightness lift applied to the accent, and the lightness above
/// which no lift is applied at all (already-light colors — the dark-mode
/// palette — would only wash out).
const double _kAccentLift = 0.07;
const double _kAccentLiftCeiling = 0.70;

/// A brighter, hue-rotated partner for [color] — the second stop of the
/// automatic two-tone gradients.
///
/// The rotation runs toward the neighbor that keeps every palette hue
/// attractive (indigo → sky, amber → orange, rose → magenta), and
/// near-neutral colors are only lightened, so grays stay gray. [strength]
/// scales the whole effect: `1` is the full accent, `0` returns [color].
Color accentOf(Color color, {double strength = 1}) {
  if (strength <= 0) return color;
  final hsl = HSLColor.fromColor(color);
  final lift =
      math.min(
        _kAccentLift,
        math.max(0.0, _kAccentLiftCeiling - hsl.lightness),
      ) *
      strength;
  final lifted = (hsl.lightness + lift).clamp(0.0, 1.0);
  if (hsl.saturation < 0.08) {
    return hsl.withLightness(lifted).toColor();
  }
  return hsl
      .withHue((hsl.hue + _kAccentHueShift * strength) % 360)
      .withLightness(lifted)
      .toColor();
}

/// Multiplies the alpha of [color] by [factor].
Color fade(Color color, double factor) =>
    factor >= 1 ? color : color.withValues(alpha: color.a * factor);

/// The gradient stops a series paints with, from its base end to its
/// accent end: an explicit [override] when given (a single color means
/// "flat"), otherwise the automatic two-tone pair when the theme has
/// gradients enabled (toned down by [strength]), otherwise just [base].
List<Color> seriesGradient(
  Color base,
  ChartTheme theme, {
  List<Color>? override,
  double strength = 1,
}) {
  if (override != null && override.isNotEmpty) return override;
  if (!theme.effects.gradients) return <Color>[base];
  return <Color>[base, accentOf(base, strength: strength)];
}

/// Evenly spaced stops for [count] colors.
List<double> evenStops(int count) => <double>[
  for (var i = 0; i < count; i++) count == 1 ? 0 : i / (count - 1),
];
