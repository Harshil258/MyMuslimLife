import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:life/core/store.dart';
import 'package:life/main.dart';
import 'package:timezone/data/latest_all.dart';

void main() {
  initializeTimeZones();
  testWidgets('Host renders', (t) async {
    await t.runAsync(() async {
      for (final e in {
        'Manrope': 'Manrope.ttf',
        'Editorial': 'dmserifdisplay-DMSerifDisplay-Regular.ttf',
      }.entries) {
        await (FontLoader(
          e.key,
        )..addFont(rootBundle.load('assets/fonts/${e.value}'))).load();
      }
      await (FontLoader(
        'MaterialIcons',
      )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
    });
    t.view.physicalSize = const Size(390, 844);
    t.view.devicePixelRatio = 1;
    final life = Life(
      initial()
        ..addAll({'stage': 8, 'lang': 'en', 'age': 'adult', 'city': 'Dhaka'}),
    );
    final key = GlobalKey();
    await t.pumpWidget(
      RepaintBoundary(
        key: key,
        child: ProviderScope(
          overrides: [provider.overrideWith((_) => life)],
          child: const App(),
        ),
      ),
    );
    Future<void> capture(String file) async {
      await t.pumpAndSettle();
      final boundary =
          key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      await t.runAsync(() async {
        final image = await boundary.toImage(pixelRatio: 2);
        final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
        File(
          'docs/screenshots/$file.png',
        ).writeAsBytesSync(bytes!.buffer.asUint8List());
      });
    }

    await capture('today');
    await t.tap(find.byIcon(Icons.calendar_month_outlined));
    await capture('week');
    await t.tap(find.text('Monthly'));
    await capture('month');
    await t.tap(find.text('Show estimated Hijri dates'));
    await capture('dual_calendar');
    await t.tap(find.byIcon(Icons.widgets_outlined));
    await capture('tools');
    await t.tap(find.byIcon(Icons.timer_outlined));
    await capture('focus');
    await t.pageBack();
    await t.pumpAndSettle();
    await t.tap(find.byIcon(Icons.explore_outlined));
    await capture('qibla');
    await life.commit((x) => x['dark'] = true);
    await capture('night');
  });
}
