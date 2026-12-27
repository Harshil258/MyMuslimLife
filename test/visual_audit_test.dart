import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:life/core/solar_prayer.dart';
import 'package:life/core/store.dart';
import 'package:life/design/gallery.dart';
import 'package:life/main.dart';
import 'package:timezone/data/latest_all.dart';

const _outDir =
    '/Users/harshilvekariya/.gemini/antigravity/brain/de961d51-f8c8-492d-9841-623aab02762a/scratch/shots';

Future<void> _loadBundledFonts() async {
  const families = {
    'Manrope': ['assets/fonts/Manrope.ttf'],
    'Editorial': ['assets/fonts/dmserifdisplay-DMSerifDisplay-Regular.ttf'],
    'Noto Naskh Arabic': ['assets/fonts/NotoNaskhArabic.ttf'],
    'Noto Sans Devanagari': ['assets/fonts/NotoSansDevanagari.ttf'],
    'Noto Sans Bengali': ['assets/fonts/NotoSansBengali.ttf'],
  };
  for (final e in families.entries) {
    final loader = FontLoader(e.key);
    for (final path in e.value) {
      final bytes = File(path).readAsBytesSync();
      loader.addFont(Future.value(ByteData.sublistView(bytes)));
    }
    await loader.load();
  }
}

Future<void> _saveShot(WidgetTester t, GlobalKey key, String name) async {
  await t.pumpAndSettle();
  // Ensure bundled webp assets finish decoding before capture.
  await t.runAsync(() async {
    final ctx = key.currentContext!;
    await precacheImage(const AssetImage('assets/art/evening.webp'), ctx);
    await precacheImage(const AssetImage('assets/art/daylight.webp'), ctx);
  });
  await t.pumpAndSettle();
  await t.runAsync(() async {
    final boundary =
        key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final img = await boundary.toImage(pixelRatio: 2.0);
    final data = await img.toByteData(format: ui.ImageByteFormat.png);
    Directory(_outDir).createSync(recursive: true);
    File('$_outDir/$name').writeAsBytesSync(data!.buffer.asUint8List());
  });
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  initializeTimeZones();

  testWidgets('Render key screens for visual inspection', (t) async {
    await t.runAsync(() async {
      await _loadBundledFonts();
      await initializeDateFormatting();
    });

    t.view.physicalSize = const Size(375, 812);
    t.view.devicePixelRatio = 1.0;
    addTearDown(t.view.reset);

    final table = buildEstimatedTable(
      city: 'Ahmedabad',
      startDay: DateTime.utc(2026, 12, 26),
      methodId: 'karachi',
      hanafi: true,
      daysCount: 30,
    );

    // 1. Today Light
    final key1 = GlobalKey();
    final lightLife = Life(
      initial()..addAll({
        'stage': 8,
        'age': 'adult',
        'city': 'Ahmedabad',
        'lang': 'en',
        'dark': false,
        'table': table,
        'prayerLog': {'2026-12-27': 3},
      }),
    )..clock = () => DateTime.utc(2026, 12, 27, 7, 10);
    await t.pumpWidget(
      RepaintBoundary(
        key: key1,
        child: ProviderScope(
          overrides: [provider.overrideWith((_) => lightLife)],
          child: const App(),
        ),
      ),
    );
    await _saveShot(t, key1, 'visual_today_light.png');

    // 2. Today Dark
    final key2 = GlobalKey();
    final darkLife = Life(
      initial()..addAll({
        'stage': 8,
        'age': 'adult',
        'city': 'Ahmedabad',
        'lang': 'en',
        'dark': true,
        'table': table,
        'prayerLog': {'2026-12-27': 3},
      }),
    )..clock = () => DateTime.utc(2026, 12, 27, 7, 10);
    await t.pumpWidget(
      RepaintBoundary(
        key: key2,
        child: ProviderScope(
          overrides: [provider.overrideWith((_) => darkLife)],
          child: const App(),
        ),
      ),
    );
    await _saveShot(t, key2, 'visual_today_dark.png');

    // 3. Tools screen (light)
    await t.tap(find.text('Tools').last);
    await _saveShot(t, key2, 'visual_tools_dark.png');

    // 4. Today RTL Arabic
    final key4 = GlobalKey();
    final arLife = Life(
      initial()..addAll({
        'stage': 8,
        'age': 'adult',
        'city': 'Madinah',
        'lang': 'ar',
        'dark': false,
        'table': buildEstimatedTable(
          city: 'Madinah',
          startDay: DateTime.utc(2026, 12, 26),
          methodId: 'makkah',
          hanafi: false,
          daysCount: 30,
        ),
      }),
    )..clock = () => DateTime.utc(2026, 12, 27, 9, 10);
    await t.pumpWidget(
      RepaintBoundary(
        key: key4,
        child: ProviderScope(
          overrides: [provider.overrideWith((_) => arLife)],
          child: const App(),
        ),
      ),
    );
    await _saveShot(t, key4, 'visual_today_ar_rtl.png');

    // 5. Quran Surah 1 Reader (Arabic + English)
    final quranKey = GlobalKey();
    final quranLife = Life(
      initial()..addAll({
        'stage': 8,
        'age': 'adult',
        'city': 'Ahmedabad',
        'lang': 'en',
        'dark': false,
        'table': table,
      }),
    )..clock = () => DateTime.utc(2026, 12, 27, 7, 10);
    await t.pumpWidget(
      RepaintBoundary(
        key: quranKey,
        child: ProviderScope(
          overrides: [provider.overrideWith((_) => quranLife)],
          child: const App(),
        ),
      ),
    );
    await t.pumpAndSettle();
    await t.tap(find.text("Qur'an").last);
    await t.pumpAndSettle();
    await _saveShot(t, quranKey, 'visual_quran_index.png');
    await t.tap(find.text('Al-Faatiha'));
    await t.pumpAndSettle();
    await _saveShot(t, quranKey, 'visual_quran_reader.png');

    // 5b. Daily Ayah on Today (scrolled into view) & Personalized Learning
    final engKey = GlobalKey();
    final engLife = Life(
      initial()..addAll({
        'stage': 8,
        'age': 'adult',
        'city': 'Ahmedabad',
        'lang': 'en',
        'dark': false,
        'table': table,
      }),
    )..clock = () => DateTime.utc(2026, 12, 27, 7, 10);
    await t.pumpWidget(
      RepaintBoundary(
        key: engKey,
        child: ProviderScope(
          overrides: [provider.overrideWith((_) => engLife)],
          child: const App(),
        ),
      ),
    );
    await t.pumpAndSettle();
    final markRead = find.text('Mark read');
    await t.ensureVisible(markRead);
    await t.pumpAndSettle();
    await _saveShot(t, engKey, 'visual_today_daily_ayah.png');

    final router = GoRouter.of(t.element(find.byType(PageViewLife)));
    router.go('/plan/day');
    await t.pumpAndSettle();
    await _saveShot(t, engKey, 'visual_plan.png');
    router.go('/circle');
    await t.pumpAndSettle();
    await _saveShot(t, engKey, 'visual_circle.png');
    router.go('/settings');
    await t.pumpAndSettle();
    await _saveShot(t, engKey, 'visual_settings.png');
    router.go('/settings/insights');
    await t.pumpAndSettle();
    await _saveShot(t, engKey, 'visual_insights.png');

    // 6. Component Gallery
    final key5 = GlobalKey();
    await t.pumpWidget(
      RepaintBoundary(key: key5, child: const LifeGalleryApp()),
    );
    await _saveShot(t, key5, 'visual_gallery.png');
  });
}
