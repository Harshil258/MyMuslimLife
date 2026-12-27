import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:life/core/solar_prayer.dart';
import 'package:life/core/store.dart';
import 'package:timezone/data/latest_all.dart';

import 'ui_test.dart' show mount, tap;

void main() {
  initializeTimeZones();

  Map<String, dynamic> ahmedabadTable(DateTime day) => buildEstimatedTable(
    city: 'Ahmedabad',
    startDay: day.subtract(const Duration(days: 1)),
    methodId: 'karachi',
    hanafi: true,
    daysCount: 5,
  );

  testWidgets(
    'P1-06 Today renders correct moment across Dawn, Morning, Midday, Night, Friday, Ramadan, Excused',
    (t) async {
      final scenarios =
          <
            ({
              DateTime clock,
              String title,
              bool ramadan,
              String? excusedIso,
              bool bedtime,
            })
          >[
            (
              clock: DateTime.utc(2026, 12, 26, 22, 30),
              title: 'Dawn before Fajr',
              ramadan: false,
              excusedIso: null,
              bedtime: true,
            ),
            (
              clock: DateTime.utc(2026, 12, 27, 2, 0),
              title: 'Morning anchor',
              ramadan: false,
              excusedIso: null,
              bedtime: false,
            ),
            (
              clock: DateTime.utc(2026, 12, 27, 8, 0),
              title: 'Midday pause',
              ramadan: false,
              excusedIso: null,
              bedtime: false,
            ),
            (
              clock: DateTime.utc(2026, 12, 27, 16, 0),
              title: 'Evening & night wind-down',
              ramadan: false,
              excusedIso: null,
              bedtime: true,
            ),
            (
              clock: DateTime.utc(2027, 1, 1, 8, 0),
              title: 'Jumu’ah & Surah Al-Kahf',
              ramadan: false,
              excusedIso: null,
              bedtime: false,
            ),
            (
              clock: DateTime.utc(2027, 2, 10, 8, 0),
              title: 'Ramadan rhythm',
              ramadan: true,
              excusedIso: null,
              bedtime: false,
            ),
            (
              clock: DateTime.utc(2026, 12, 27, 8, 0),
              title: 'Rest & essentials',
              ramadan: false,
              excusedIso: '2026-12-27',
              bedtime: false,
            ),
          ];

      for (final s in scenarios) {
        final life = Life(
          initial()..addAll({
            'stage': 8,
            'age': 'adult',
            'city': 'Ahmedabad',
            'lang': 'en',
            'ramadan': s.ramadan,
            if (s.excusedIso != null) 'excusedFrom': s.excusedIso,
            if (s.excusedIso != null) 'excusedUntil': s.excusedIso,
            'table': ahmedabadTable(s.clock),
          }),
        )..clock = () => s.clock;
        // Unmount previous App instance cleanly so _App.life rebinds.
        await t.pumpWidget(const SizedBox.shrink());
        await t.pump();
        await mount(t, life);
        expect(find.text(s.title), findsOneWidget, reason: '${s.clock}');
        expect(find.text('5 Minutes'), findsOneWidget);
        expect(find.text('Day mode'), findsOneWidget);
        if (s.bedtime) {
          expect(find.text('Plan sleep before Fajr'), findsWidgets);
        }
      }
    },
  );

  testWidgets(
    'P1-06 Start Again shows after >7 days absence with zero missed-day count',
    (t) async {
      final life = Life(
        initial()..addAll({
          'stage': 8,
          'age': 'adult',
          'city': 'Ahmedabad',
          'lang': 'en',
          'table': ahmedabadTable(DateTime.utc(2026, 12, 27)),
          // Last activity was 10 days earlier.
          'prayerLog': {'2026-12-17': 3},
        }),
      )..clock = () => DateTime.utc(2026, 12, 27, 8);

      await mount(t, life);
      expect(find.text('Start Again — Fresh beginning today'), findsOneWidget);
      expect(find.textContaining('10 days'), findsNothing);
      await tap(t, 'Dismiss');
      expect(life.data['startAgainDismissedAt'], '2026-12-27');
      expect(find.text('Start Again — Fresh beginning today'), findsNothing);
    },
  );
}
