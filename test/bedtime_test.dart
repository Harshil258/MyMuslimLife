import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:life/core/domain.dart';
import 'package:life/core/habit.dart';
import 'package:life/core/store.dart';
import 'package:timezone/data/latest_all.dart';
import 'package:timezone/timezone.dart' as tz;

import 'ui_test.dart' show mount, tap;

void main() {
  initializeTimeZones();

  test('computeBedtimeFromFajr crosses midnight and spring DST accurately', () {
    final london = tz.getLocation('Europe/London');
    // Spring forward 2026-03-29 (01:00 -> 02:00 BST). Fajr 05:00 BST (04:00 UTC).
    final fajr = wall(london, DateTime.utc(2026, 3, 29), 300);
    final res = computeBedtimeFromFajr(
      fajr: fajr,
      sleepHours: 7,
      wakeBeforeFajrMinutes: 30,
      weekendExtraHour: true, // Sunday -> +1h = 8h sleep
    );
    expect(res.wakeGoal.hour, 4);
    expect(res.wakeGoal.minute, 30);
    // 04:30 BST - 8h elapsed = 19:30 GMT on March 28 across 23h spring-forward night.
    expect(res.bedtime.day, 28);
    expect(res.bedtime.hour, 19);
    expect(res.bedtime.minute, 30);
    expect(res.windDown.hour, 19);
    expect(res.windDown.minute, 0);
  });

  testWidgets(
    'P1-08 Bedtime-from-Fajr persists wake goal, weekend variant, and honest alarm status',
    (t) async {
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(native, (call) async => true);
      addTearDown(() => messenger.setMockMethodCallHandler(native, null));

      final life = Life(
        initial()..addAll({
          'stage': 8,
          'age': 'adult',
          'city': 'London',
          'lang': 'en',
          'table': {
            'source': 'Synthetic',
            'version': 'test',
            'days': {
              '2026-03-28': {'Fajr': 300, 'Isha': 1140},
              '2026-03-29': {'Fajr': 300},
            },
          },
        }),
      )..clock = () => DateTime.utc(2026, 3, 28, 20, 15);

      await mount(t, life);
      await tap(t, 'Next prayer · Fajr');
      await tap(t, 'Plan sleep before Fajr');

      await tap(t, '30m');
      await tap(t, 'Weekend +1h sleep (active today)');
      await tap(t, 'Save wind-down bedtime cue (user-set only)');
      expect(
        find.textContaining('Fajr alert is OFF — enable it in Prayer times'),
        findsOneWidget,
      );

      await t.scrollUntilVisible(
        find.text('Save'),
        200,
        scrollable: find.byType(Scrollable).last,
      );
      await tap(t, 'Save');
      expect(life.data['bedtimePrefs']['wakeBefore'], 30);
      expect(life.data['bedtimePrefs']['weekendVariant'], true);
      expect(life.data['bedtimePrefs']['cueEnabled'], true);
      expect(life.data['notifyPlan']['bedtimeFajrPrep'], true);
    },
  );
}
