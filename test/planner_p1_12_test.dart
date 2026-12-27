import 'package:flutter_test/flutter_test.dart';
import 'package:life/core/domain.dart';
import 'package:life/core/solar_prayer.dart';
import 'package:life/core/store.dart';
import 'package:timezone/data/latest_all.dart';

import 'ui_test.dart' show mount, tap;

void main() {
  initializeTimeZones();

  test(
    'P1-12 findPrayerConflicts places alternative outside all prayer windows',
    () {
      final table = buildEstimatedTable(
        city: 'Ahmedabad',
        startDay: DateTime.utc(2026, 12, 26),
        methodId: 'karachi',
        hanafi: true,
        daysCount: 5,
      );
      final dhuhrMin = (table['days'] as Map)['2026-12-27']['Dhuhr'] as int;
      final state = <String, dynamic>{
        'city': 'Ahmedabad',
        'zone': 'Asia/Kolkata',
        'table': table,
        'tasks': [
          {
            'id': 'overlap-task',
            'title': 'Client call',
            'mode': 1,
            'date': '2026-12-27',
            'minutes': dhuhrMin,
            'length': 30,
            'done': <dynamic>[],
            'skip': <dynamic>[],
            'repeat': 0,
            'interval': 1,
          },
        ],
      };
      final agenda = Agenda(state);
      final day = DateTime.utc(2026, 12, 27);
      final conflicts = findPrayerConflicts(agenda, agenda.on(day), day);

      expect(conflicts, hasLength(1));
      expect(conflicts.single.prayerName, 'Dhuhr');
      final alt = conflicts.single.suggestedStart!;
      // Must not overlap any prayer [p, p+15].
      for (final p in prayers) {
        final pAt = agenda.prayer(p, day)!;
        expect(overlap(alt, 30, pAt, 15), false, reason: 'Overlaps $p');
      }
    },
  );

  testWidgets(
    'P1-12 Day modes preserve tasks and conflict reschedule requires confirmation',
    (t) async {
      final table = buildEstimatedTable(
        city: 'Ahmedabad',
        startDay: DateTime.utc(2026, 12, 26),
        methodId: 'karachi',
        hanafi: true,
        daysCount: 5,
      );
      final dhuhrMin = (table['days'] as Map)['2026-12-27']['Dhuhr'] as int;
      final life = Life(
        initial()..addAll({
          'stage': 8,
          'age': 'adult',
          'city': 'Ahmedabad',
          'lang': 'en',
          'table': table,
          'tasks': [
            {
              'id': 'call-1',
              'title': 'Study review',
              'mode': 1,
              'date': '2026-12-27',
              'minutes': dhuhrMin,
              'length': 30,
              'done': <dynamic>[],
              'skip': <dynamic>[],
              'repeat': 0,
            },
          ],
        }),
      )..clock = () => DateTime.utc(2026, 12, 27, 4, 0);

      await mount(t, life);

      // Day mode switch never deletes tasks.
      await tap(t, 'Adjust your day');
      await tap(t, 'Exam');
      expect(life.data['dayMode'], 'exam');
      expect((life.data['tasks'] as List).length, 1);
      await t.binding.handlePopRoute();
      await t.pumpAndSettle();

      // Open Plan Agenda -> conflict card visible -> cancel preserves -> confirm moves cleanly.
      await tap(t, 'Plan');
      expect(find.text('Prayer conflict'), findsOneWidget);
      final moveBtn = find.textContaining('Move Study review to ').first;
      await t.ensureVisible(moveBtn);
      await t.tap(moveBtn);
      await t.pumpAndSettle();
      await tap(t, 'Cancel');
      expect(find.text('Prayer conflict'), findsOneWidget);

      await t.tap(moveBtn);
      await t.pumpAndSettle();
      await tap(t, 'Save');
      expect(find.text('Prayer conflict'), findsNothing);
      final dayEntries = Agenda(life.data).on(DateTime.utc(2026, 12, 27));
      expect(dayEntries, hasLength(1));
      expect(dayEntries.single.task['minutes'], isNot(dhuhrMin));
    },
  );
}
