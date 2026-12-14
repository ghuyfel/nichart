# nichart

[![pub package](https://img.shields.io/pub/v/nichart.svg)](https://pub.dev/packages/nichart)
[![pub points](https://img.shields.io/pub/points/nichart)](https://pub.dev/packages/nichart/score)
[![likes](https://img.shields.io/pub/likes/nichart)](https://pub.dev/packages/nichart/score)
[![license: MIT](https://img.shields.io/badge/license-MIT-blue.svg)](https://github.com/ghuyfel/nichart/blob/main/LICENSE)

Beautiful, animated, theme-aware charts for Flutter — with gorgeous defaults.
Line, area, bar, scatter, donut and sparkline charts, each from a line or two
of code.

**[Try the live demo](https://ghuyfel.github.io/nichart/)** — the example
gallery running in your browser.

![A dark analytics dashboard built with nichart: sparkline stat cards, a glowing gradient area chart, a donut, grouped bars and a multi-series line chart](https://raw.githubusercontent.com/ghuyfel/nichart/main/doc/screenshots/hero.png)

Every chart above is the **default look**. No styling code was written to
get the gradients, the glow, the rounded bars or the dashed grid — that is
simply what nichart draws when you hand it data:

```dart
import 'package:nichart/nichart.dart';

Chart.line(data: [DataPoint(0, 2), DataPoint(1, 5), DataPoint(2, 3)])
```

## Install

```
flutter pub add nichart
```

If nichart saves you some styling work, a 👍 on
[pub.dev](https://pub.dev/packages/nichart) helps other Flutter developers
find it.

## Gallery

| | |
|---|---|
| ![Area chart with a muted comparison series](https://raw.githubusercontent.com/ghuyfel/nichart/main/doc/screenshots/area.png) | ![Multi-series line chart with glowing gradient strokes](https://raw.githubusercontent.com/ghuyfel/nichart/main/doc/screenshots/line.png) |
| ![Grouped bar chart with gradient-filled bars](https://raw.githubusercontent.com/ghuyfel/nichart/main/doc/screenshots/bars.png) | ![Stacked bar chart](https://raw.githubusercontent.com/ghuyfel/nichart/main/doc/screenshots/stacked.png) |
| ![Donut chart with a headline number in the center](https://raw.githubusercontent.com/ghuyfel/nichart/main/doc/screenshots/donut.png) | ![Scatter chart with ringed translucent markers](https://raw.githubusercontent.com/ghuyfel/nichart/main/doc/screenshots/scatter.png) |
| ![Crosshair, hover markers and tooltip on an area chart](https://raw.githubusercontent.com/ghuyfel/nichart/main/doc/screenshots/tooltip.png) | ![Hovering a bar group highlights its band and shows a tooltip](https://raw.githubusercontent.com/ghuyfel/nichart/main/doc/screenshots/bar_hover.png) |

![Stat cards with line and bar sparklines](https://raw.githubusercontent.com/ghuyfel/nichart/main/doc/screenshots/sparklines.png)

Light or dark is not a setting. Charts read the ambient `Theme` and flip
with it:

![The same dashboard in light mode](https://raw.githubusercontent.com/ghuyfel/nichart/main/doc/screenshots/hero_light.png)

## Why nichart

- **Depth by default.** Lines run through a two-tone gradient and float on
  a soft colored glow; bars brighten toward their data end; donut segments
  sweep through their own gradient; area fills ease out to the baseline.
  All of it is derived from one color per series, so your palette — or a
  single `color:` — is the only thing you ever choose.
- **Zero required configuration.** Every styling parameter has an
  opinionated default: 2.5 px round-capped strokes, monotone cubic smoothing
  (Fritsch–Carlson — no overshoot), a dashed horizontal grid that recedes
  behind the data, minimal axes, 11 px tabular-figure labels, an 8-color
  palette.
- **Automatic dark mode.** Charts derive their theme from
  `Theme.of(context)` — gridlines, labels, glows and palettes flip correctly
  with zero user code. Override per-subtree with `ChartThemeScope`, or
  white-label via `ChartTheme.fromColorScheme(scheme)`.
- **Motion built in.** Series animate in on first layout (path reveal,
  staggered bar growth), and data changes *morph* — points lerp old → new
  while the axes glide. Respects reduced-motion settings; opt out with
  `ChartAnimation.none()`.
- **Pure Dart.** All rendering via `dart:ui` on a custom `RenderBox` — no
  platform channels, no native code. Android, iOS, Windows, macOS, Linux, Web.

## Usage

Composed form:

```dart
Chart(
  axes: const ChartAxes.cartesian(
    x: TimeAxis(),
    y: NumericAxis(label: 'Users'),
  ),
  series: [
    LineSeries(
      data: thisWeek,
      style: const LineStyle(area: AreaFill.gradient()),
    ),
    LineSeries(
      data: lastWeek,
      style: const LineStyle.context(), // muted, dashed comparison series
    ),
  ],
)
```

Series draw themselves in — the stroke reveals along its path, the fill
follows, and an optional end marker rides the tip:

![Entrance animation: gradient area chart with a muted context series](https://raw.githubusercontent.com/ghuyfel/nichart/main/doc/gifs/hero.gif)

Every chart ships with a crosshair and tooltip (hover on desktop, drag or
long-press on touch):

![Crosshair and tooltip following the pointer](https://raw.githubusercontent.com/ghuyfel/nichart/main/doc/gifs/interact.gif)

Pan/zoom is one line more:

```dart
Chart(
  series: [LineSeries(data: points)],
  interactions: const [Crosshair(), ChartTooltip(), PanZoom()],
  controller: controller, // optional ChartController for programmatic zoom
)
```

Bars need zero axis configuration — the category axis is inferred from the
data, and when the data changes, the chart *morphs* instead of snapping:

![Bars morphing between datasets](https://raw.githubusercontent.com/ghuyfel/nichart/main/doc/gifs/morph.gif)

```dart
Chart(series: [BarSeries(data: weekCounts)])            // rounded weekday bars
Chart(series: [BarSeries(data: weekCounts, emphasizedIndex: 5)]) // highlight one
Chart(
  series: [/* ... */],
  emphasis: const SeriesEmphasis(id: 'north'),          // mute all but one series
)
```

### Make it yours

The defaults are derived from the series color, and each piece can be
overridden where you need it:

```dart
LineSeries(
  data: revenue,
  style: const LineStyle(
    gradient: [Color(0xFFFF7A18), Color(0xFFE5399B)], // your own stroke colors
    area: AreaFill.gradient(),
    endMarker: true,                                  // dot on the last point
  ),
)

BarSeries(
  data: weekCounts,
  style: const BarStyle(
    gradient: [Color(0xFF7C3AED), Color(0xFFF43F5E)], // baseline → data end
    cornerRadius: 10,
  ),
)
```

Prefer a quiet, print-like style? One line turns the gradients and glow
off for every chart in scope:

```dart
ChartThemeScope(
  theme: ChartTheme.of(context).copyWith(effects: const ChartEffects.flat()),
  child: Chart(series: [BarSeries(data: weekCounts)]),
)
```

`ChartEffects(glow: 0.5)` dials the glow down instead, and
`LineStyle(glow: false)` or a single-color `gradient:` opts one series out.

Series accept any element type — pass your domain models directly:

```dart
LineSeries(
  data: signups,
  xAccessor: (s) => s.day.toDouble(),
  yAccessor: (s) => s.count.toDouble(),
)
```

`DataPoint`, `TimePoint` and `CategoryPoint` are provided out of the box and
need no accessors.

Donuts and sparklines are one-liners too:

```dart
DonutChart(data: shares, center: Text('84%'))   // 72% cutout, sweep entrance
Sparkline(data: last30Days)                     // gradient mini line
Sparkline.bars(data: weekCounts, emphasizeLast: true)
```

Large data just works: series beyond ~2× the plot width in points are
LTTB-downsampled automatically (shape-preserving, raw data untouched),
scatter clouds batch through `drawRawPoints`, and the chart paints in three
isolated layers so the crosshair never repaints your series. The example
app includes a 500k-point stress page with a live fps readout.

## Status

**Stable (1.0)** — the public API follows semantic versioning; breaking
changes only in major releases. Milestones built along the way:

| Milestone | Contents | Status |
|---|---|---|
| M1 — Core | `RenderBox` shell, cartesian coordinates, `NumericScale` + nice ticks, `LineSeries` with monotone splines, grid/axes, light/dark theming, goldens | ✅ |
| M2 — Series | Area (gradient), Bar (grouped/stacked), Scatter, Time/Category scales, emphasis pattern | ✅ |
| M3 — Motion | Entrance animations, data-change morphing | ✅ |
| M4 — Interaction | Crosshair, tooltip, hover markers, pan/zoom, `ChartController` | ✅ |
| M5 — Scale | Layered repaint, LTTB downsampling, 100k-point stress test | ✅ |
| M6 — Polish | Donut, Sparkline, full gallery, pub.dev readiness | ✅ |

Charts are screen-reader friendly out of the box (auto-composed semantic
labels, overridable via `semanticLabel:`), and `ChartLegend` renders a
legend from the same series list the chart uses.

Planned as additive releases: horizontal bars, `LogScale`, right-to-left
layout (charts currently lay out left-to-right regardless of the ambient
`Directionality`; text shaping does follow it), and `PictureRecorder`-based
PNG/SVG export (painting is already decoupled from the widget layer by
design).

## Example

The [example app](example/) is a gallery that doubles as the documentation —
each page shows its own source. Try it in the browser at
[ghuyfel.github.io/nichart](https://ghuyfel.github.io/nichart/), or run it with `flutter run` from `example/`
(web, desktop and mobile).

## Feedback

Found a bug or missing a chart type? Open an
[issue](https://github.com/ghuyfel/nichart/issues). If the package is useful
to you, a like on [pub.dev](https://pub.dev/packages/nichart) or a star on
[GitHub](https://github.com/ghuyfel/nichart) is the easiest way to support it.

## Contributing

One-time setup after cloning — enables the pre-commit hook that
auto-formats staged Dart files (CI rejects unformatted code):

```
git config core.hooksPath .githooks
```

The README images are captured from the real widget pipeline, so they
always show what the package actually renders. Regenerate them after
visual changes:

```
flutter test tool/readme_screenshots_test.dart   # doc/screenshots/*.png
flutter test tool/readme_gifs_test.dart          # doc/gifs/*.gif
```

Releases publish from CI. Bump `version` in `pubspec.yaml`, add the
`CHANGELOG.md` entry, merge to `main`, then push a matching tag:

```
git tag v1.2.0 && git push origin v1.2.0
```

## License

MIT © ghuyfel
