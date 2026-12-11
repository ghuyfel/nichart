// Shared by the README asset generators (readme_gifs_test.dart and
// readme_screenshots_test.dart): the real Roboto font instead of the
// blocky test font, and a chart theme that uses it.

import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nichart/nichart.dart';

/// Seed color of the README's Material theme.
const Color readmeSeed = Color(0xFF5B7CFA);

/// Loads Roboto (regular, medium, bold) from the Flutter SDK cache, so
/// captures show real text instead of the test font's solid blocks.
Future<void> loadReadmeFonts(WidgetTester tester) async {
  await tester.runAsync(() async {
    final root =
        Platform.environment['FLUTTER_ROOT'] ??
        '${Platform.environment['USERPROFILE'] ?? Platform.environment['HOME']}'
            '/flutter';
    final fonts = Directory('$root/bin/cache/artifacts/material_fonts');
    final loader = FontLoader('Roboto');
    var found = 0;
    for (final name in const [
      'Roboto-Regular.ttf',
      'Roboto-Medium.ttf',
      'Roboto-Bold.ttf',
    ]) {
      final file = File('${fonts.path}/$name');
      if (!file.existsSync()) continue;
      final bytes = file.readAsBytesSync();
      loader.addFont(Future.value(ByteData.view(bytes.buffer)));
      found++;
    }
    if (found == 0) fail('Roboto not found under ${fonts.path}');
    await loader.load();
  });
}

/// The default chart theme for [scheme], with its text set in Roboto —
/// the chart's TextPainters don't inherit the app font family, so it has
/// to be set on the theme.
ChartTheme readmeChartTheme(ColorScheme scheme) {
  final base = ChartTheme.fromColorScheme(scheme);
  return base.copyWith(
    tickLabelStyle: base.tickLabelStyle.copyWith(fontFamily: 'Roboto'),
    axisLabelStyle: base.axisLabelStyle.copyWith(fontFamily: 'Roboto'),
    tooltipTextStyle: base.tooltipTextStyle.copyWith(fontFamily: 'Roboto'),
  );
}
