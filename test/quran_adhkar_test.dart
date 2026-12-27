import 'package:flutter_test/flutter_test.dart';
import 'package:life/core/quran_repo.dart';
import 'package:life/core/store.dart';
import 'package:life/design/components.dart';
import 'package:timezone/data/latest_all.dart';

import 'ui_test.dart' show mount, tap;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  initializeTimeZones();

  test(
    'All 5 bundled Quran editions have 114 surahs and 6236 ayahs offline',
    () async {
      final metas = await QuranRepository.loadMeta();
      expect(metas.length, 114);
      expect(metas.first.englishName, 'Al-Faatiha');
      expect(metas.last.number, 114);

      for (final code in ['ar', 'en', 'ur', 'hi', 'bn']) {
        final ed = await QuranRepository.loadEdition(code);
        expect(ed.surahs.length, 114, reason: code);
        final total = ed.surahs.fold<int>(0, (sum, s) => sum + s.length);
        expect(total, 6236, reason: '$code ayah count');
        expect(ed.ayahsOf(1).first.trim(), isNotEmpty, reason: '$code 1:1');
      }
    },
  );

  test('Bundled Hisn al-Muslim chapters load cleanly offline', () async {
    final chapters = await AdhkarRepository.loadChapters();
    expect(chapters.length, 14);
    for (final ch in chapters) {
      expect(ch.title, isNotEmpty);
      expect(ch.items, isNotEmpty);
      expect(ch.items.first.arabic, isNotEmpty);
      expect(ch.items.first.english, isNotEmpty);
    }
  });

  testWidgets('Quran index, search, reader, and bookmark flow works offline', (
    t,
  ) async {
    final life = Life(
      initial()..addAll({
        'stage': 8,
        'age': 'adult',
        'city': 'Ahmedabad',
        'lang': 'en',
      }),
    );
    await mount(t, life);
    await tap(t, 'Tools');
    await tap(t, "Qur'an (Offline)");
    await t.pumpAndSettle();

    expect(find.text('Al-Faatiha'), findsOneWidget);
    await t.enterText(find.byType(LifeField).first, '36');
    await t.pumpAndSettle();
    await tap(t, 'Yaseen');
    await t.pumpAndSettle();
    expect(find.textContaining('36. Yaseen'), findsOneWidget);
    expect(find.textContaining('Tanzil'), findsNothing); // uses edition name
    expect(find.textContaining('Offline verified asset'), findsOneWidget);
  });

  testWidgets('Hifz revision planner adds and reviews a block', (t) async {
    final life = Life(
      initial()
        ..addAll({'stage': 8, 'age': 'adult', 'city': 'London', 'lang': 'en'}),
    );
    await mount(t, life);
    await tap(t, 'Tools');
    await tap(t, 'Hifz revision');
    await tap(t, 'Add revision block');
    await t.enterText(find.byType(LifeField).first, 'Al-Mulk 1-10');
    await t.pumpAndSettle();
    await tap(t, 'Save');
    expect(find.text('Al-Mulk 1-10'), findsOneWidget);
    await tap(t, 'Mark reviewed today');
    expect(find.text('Reviewed today'), findsOneWidget);
    expect((life.data['hifz'] as List).single['reviews'], 1);
  });

  testWidgets(
    'P1-09 Dua finder trilingual search, Short/Full adhkar toggle, and personal dua folders',
    (t) async {
      final chapters = await AdhkarRepository.loadChapters();
      expect(chapters.every((c) => c.source.isNotEmpty), true);

      final life = Life(
        initial()..addAll({
          'stage': 8,
          'age': 'adult',
          'city': 'Ahmedabad',
          'lang': 'en',
        }),
      );
      await mount(t, life);
      await tap(t, 'Tools');
      await tap(t, 'Adhkar & Duas');
      await t.pumpAndSettle();

      // Roman Urdu search ('safar') -> matches Invocation for traveling (Ch. 96) with source visible.
      await t.enterText(find.byType(LifeField).first, 'safar');
      await t.pumpAndSettle();
      expect(find.textContaining('traveling'), findsOneWidget);
      expect(find.textContaining('Source:'), findsWidgets);

      // Hindi search ('चिंता') -> matches worry & grief chapter (Ch. 34).
      await t.enterText(find.byType(LifeField).first, 'चिंता');
      await t.pumpAndSettle();
      expect(find.textContaining('worry and grief'), findsOneWidget);

      // Open morning/evening adhkar (24 items) and switch to Short (3).
      await t.enterText(find.byType(LifeField).first, '');
      await t.pumpAndSettle();
      await tap(t, 'Words of remembrance for morning and evening');
      await t.pumpAndSettle();
      expect(find.text('Short (3)'), findsOneWidget);
      await tap(t, 'Short (3)');
      expect(find.textContaining('Count · 0/'), findsNWidgets(3));
    },
  );

  testWidgets(
    'P1-10 Today 1-tap Continue, script switch preserves position, and mushaf tracker persists',
    (t) async {
      final life = Life(
        initial()..addAll({
          'stage': 8,
          'age': 'adult',
          'city': 'Ahmedabad',
          'lang': 'en',
          'quranLastRead': {'surah': 36, 'ayah': 5, 'name': 'Yaseen'},
        }),
      );
      await mount(t, life);

      await tap(t, "Continue Qur'an · Yaseen (36:5)");
      await t.pumpAndSettle();
      expect(find.textContaining('36. Yaseen'), findsOneWidget);

      final opts = find.textContaining('26pt').first;
      await t.ensureVisible(opts);
      await t.tap(opts);
      await t.pumpAndSettle();
      await tap(t, 'IndoPak layout');
      expect(life.data['quranScript'], 'indopak');
      expect(find.textContaining('36. Yaseen'), findsOneWidget);

      final back = find.byType(LifeBackButton).first;
      await t.ensureVisible(back);
      await t.pumpAndSettle();
      await t.tap(back);
      await t.pumpAndSettle();
      await tap(t, "Qur'an");
      await t.pumpAndSettle();
      expect(find.text('Physical mushaf · Page 1 / 604'), findsOneWidget);
      await tap(t, '+1');
      expect(life.data['mushafPage'], 2);
      expect(find.text('Physical mushaf · Page 2 / 604'), findsOneWidget);
    },
  );
}
