import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:life/core/ads_guard.dart';
import 'package:life/core/domain.dart';
import 'package:life/core/phase2.dart';
import 'package:life/core/solar_prayer.dart';
import 'package:life/core/store.dart';
import 'package:life/design/components.dart';
import 'package:life/main.dart';
import 'package:timezone/data/latest_all.dart';

import 'ui_test.dart' show mount, tap;

void main() {
  initializeTimeZones();

  group('Phase 2 domain logic (P2-01..P2-06)', () {
    test(
      'P2-01 Ramadan auto-suggest never surprise-switches & Khatm pace + Last 10 nights',
      () {
        // 2027-02-08 is around 1 Ramadan 1448 AH in tabular Hijri
        final inRamadan = DateTime.utc(2027, 2, 10, 8, 0);
        final state = initial();
        expect(shouldSuggestRamadan(state, inRamadan), true);
        expect(state['ramadan'], isNot(true));

        state['khatmMask'] = (1 << 10) - 1; // 10 juz done
        final pace = computeKhatmPace(state, inRamadan);
        expect(pace.juzCompleted, 10);
        expect(pace.juzRemaining, 20);
        expect(pace.pagesPerDay, greaterThan(0));
        expect(lastTenNightsOdd, [21, 23, 25, 27, 29]);
      },
    );

    test('P2-02 Shawwal bridge window & Ramadan ±30m ad exclusion', () {
      // Check Shawwal 2 (2027-03-11 approx)
      var probe = DateTime.utc(2027, 3, 1);
      while (hijri(probe).$2 != 10 || hijri(probe).$3 != 2) {
        probe = probe.add(const Duration(days: 1));
      }
      final state = initial();
      expect(isShawwalBridgeWindow(state, probe), true);
      expect(shawwalAnchors.length, 4);

      // Verify ±30m around Iftar has zero ads even on utility routes
      final table = buildEstimatedTable(
        city: 'Ahmedabad',
        startDay: DateTime.utc(2027, 2, 18),
        methodId: 'karachi',
        hanafi: true,
        daysCount: 3,
      );
      final s = initial()
        ..['age'] = 'adult'
        ..['city'] = 'Ahmedabad'
        ..['zone'] = 'Asia/Kolkata'
        ..['table'] = table
        ..['ramadan'] = true;
      final iftarMin = (table['days'] as Map)['2027-02-18']['Iftar'] as int;
      final nearIftarUtc = DateTime.utc(
        2027,
        2,
        18,
        0,
        0,
      ).add(Duration(minutes: iftarMin - 330 - 15));
      expect(
        AdPlacementGuard.canShowBannerOrNative(
          route: '/tools',
          state: s,
          agenda: Agenda(s),
          nowUtc: nearIftarUtc,
        ),
        false,
      );
    });

    test('P2-04 shame-free Quran reading recalculation & feeling support', () {
      final start = DateTime.utc(2027, 1, 1);
      final state = initial()
        ..['mushafPage'] = 100
        ..['quranPlan'] = {
          'totalPages': 604,
          'targetDays': 30,
          'startIso': iso(start),
        };
      // Day 20 -> 10 days left, 504 pages left -> ~51 pages/day, zero negative debt
      final later = start.add(const Duration(days: 20));
      final progress = recalculateQuranPlan(state, later);
      expect(progress.daysLeft, 10);
      expect(progress.dailyTargetPages, 51);
      expect(feelingSupportOptions, hasLength(4));
    });

    test(
      'P2-06 global offline search covers tools, tasks, personal duas, notes',
      () {
        final state = initial()
          ..['tasks'] = [
            {
              'id': 't1',
              'title': 'Buy dates before Iftar',
              'date': '2027-02-18',
            },
          ]
          ..['personalDuas'] = [
            {
              'id': 'd1',
              'title': 'Dua for exam ease',
              'folder': 'Guidance',
              'note': 'Before paper',
            },
          ]
          ..['quranNotes'] = {'2:186': 'Allah is near'};

        expect(
          globalOfflineSearch(state, 'iftar').length,
          greaterThanOrEqualTo(2),
        );
        expect(
          globalOfflineSearch(
            state,
            'exam',
          ).any((h) => h.category == 'Personal Dua'),
          true,
        );
        expect(
          globalOfflineSearch(
            state,
            'near',
          ).any((h) => h.category == 'Ayah note'),
          true,
        );
      },
    );
  });

  group('Phase 2 widgets (P2-01..P2-06)', () {
    testWidgets(
      'Ramadan opt-in suggest, Friday opt-in checklist, Quick Capture & templates work',
      (t) async {
        // Pick exact tabular 1 Ramadan
        var ramadanDay = DateTime.utc(2027, 2, 1);
        while (hijri(ramadanDay).$2 != 9) {
          ramadanDay = ramadanDay.add(const Duration(days: 1));
        }
        final table = buildEstimatedTable(
          city: 'Ahmedabad',
          startDay: ramadanDay.subtract(const Duration(days: 1)),
          methodId: 'karachi',
          hanafi: true,
          daysCount: 5,
        );
        final life =
            Life(
                initial()..addAll({
                  'stage': 8,
                  'age': 'adult',
                  'city': 'Ahmedabad',
                  'lang': 'en',
                  'table': table,
                }),
              )
              ..clock = () => DateTime.utc(
                ramadanDay.year,
                ramadanDay.month,
                ramadanDay.day,
                5,
                0,
              );

        await mount(t, life);

        // P2-01: Suggest banner appears on Ramadan without auto-enabling
        expect(find.text('Ramadan tools available'), findsOneWidget);
        expect(life.data['ramadan'], isNot(true));
        await tap(t, 'Enable Ramadan mode');
        expect(life.data['ramadan'], true);

        // Navigate to Ramadan mode -> check Last 10 nights & Private fast tracker
        final router = GoRouter.of(t.element(find.byType(PageViewLife)));
        router.go('/tools/ramadan');
        await t.pumpAndSettle();
        expect(find.text('Private fast & Taraweeh tracker'), findsOneWidget);
        expect(find.text('Last 10 odd nights planner'), findsOneWidget);
        expect(find.text('Private Sadaqah record (note only)'), findsOneWidget);

        await tap(t, 'Fasting today');
        expect((life.data['fastLog'] as Map).isNotEmpty, true);

        // P2-05: Offline prep list templates
        router.go('/plan/lists');
        await t.pumpAndSettle();
        await tap(t, '+ Ramadan Suhoor & Iftar prep');
        expect((life.data['lists'] as List).length, 1);

        // P2-06: Global Search & Quick Capture
        router.go('/search');
        await t.pumpAndSettle();
        await t.enterText(find.byType(LifeField).first, 'Bring miswak');
        await t.pumpAndSettle();
        await tap(t, '+ Task: Bring miswak');
        expect(
          (life.data['tasks'] as List).any((e) => e['title'] == 'Bring miswak'),
          true,
        );

        // P2-04: Space feeling check-in + Gratitude & Parents care
        router.go('/space');
        await t.pumpAndSettle();
        await tap(t, 'Calm');
        expect(find.text('Gratitude & parents care'), findsOneWidget);
        await tap(t, '+ Call Ammi / Abba for 5 calm minutes');
        expect(
          (life.data['tasks'] as List).any(
            (e) => e['title'] == 'Call Ammi / Abba for 5 calm minutes',
          ),
          true,
        );
      },
    );

    testWidgets(
      'P2-02 Shawwal bridge & P2-03 opt-in Friday checklist render cleanly',
      (t) async {
        final fri = DateTime.utc(2027, 4, 2); // Friday
        final table = buildEstimatedTable(
          city: 'Ahmedabad',
          startDay: fri.subtract(const Duration(days: 1)),
          methodId: 'karachi',
          hanafi: true,
          daysCount: 4,
        );
        final life = Life(
          initial()..addAll({
            'stage': 8,
            'age': 'adult',
            'city': 'Ahmedabad',
            'lang': 'en',
            'table': table,
          }),
        )..clock = () => DateTime.utc(fri.year, fri.month, fri.day, 4, 0);

        await mount(t, life);
        await tap(t, 'Friday Jumu’ah mode (opt-in)');
        expect(life.data['fridayMode'], true);
        expect(find.text("Jumu'ah preparation"), findsOneWidget);

        await t.pumpWidget(const SizedBox.shrink());
        await t.pump();

        var shawwal2 = DateTime.utc(2027, 3, 1);
        while (hijri(shawwal2).$2 != 10 || hijri(shawwal2).$3 != 2) {
          shawwal2 = shawwal2.add(const Duration(days: 1));
        }
        final sLife =
            Life(initial()..addAll({'stage': 8, 'age': 'adult', 'lang': 'en'}))
              ..clock = () => DateTime.utc(
                shawwal2.year,
                shawwal2.month,
                shawwal2.day,
                6,
                0,
              );
        await mount(t, sLife);
        expect(find.text('After Ramadan · Keep one anchor'), findsOneWidget);
        await tap(t, 'One reflective Qur’an Ayah per day');
        expect(sLife.data['shawwalAnchor'], 'daily_ayah');
      },
    );
  });
}
