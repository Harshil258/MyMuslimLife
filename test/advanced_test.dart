import "package:life/core/store.dart";
import 'package:flutter_test/flutter_test.dart';
import 'package:life/core/domain.dart';
import 'package:timezone/data/latest_all.dart';
import 'package:timezone/timezone.dart';

void main() {
  initializeTimeZones();
  final z = getLocation('Europe/London');
  final d = DateTime.utc(2026, 1, 7); // Wednesday
  Data rule() => {
    'id': 'task',
    'date': iso(d),
    'mode': 0,
    'length': 30,
    'repeat': 2,
    'interval': 2,
    'days': [1, 3, 5],
    'count': 4,
    'done': [],
    'skip': [],
  };
  test(
    'Weekly selection, interval and count do not backfill skipped occurrences',
    () {
      final t = rule()..['skip'] = ['2026-01-09'];
      final a = Agenda({
        'tasks': [t],
      });
      expect(
        [
          for (int i = 0; i < 35; i++)
            if (a.on(d.add(Duration(days: i))).isNotEmpty) i,
        ],
        [0, 12, 14],
      );
    },
  );
  test('Monthly caps and fold choice', () {
    final t = rule()
      ..addAll({'date': '2024-01-31', 'repeat': 3, 'interval': 1, 'count': 2});
    expect(occurrenceNumber(t, DateTime.utc(2024, 2, 29)), 2);
    expect(occurrenceNumber(t, DateTime.utc(2024, 3, 31)), isNull);
    final fold = DateTime.utc(2026, 10, 25);
    expect(
      wall(z, fold, 90, later: true).difference(wall(z, fold, 90)).inHours,
      1,
    );
  });
  test('Shift suggestion spans midnight and avoids fixed events', () {
    final a = Agenda({
      'city': 'London',
      'tasks': [
        rule()..addAll({'mode': 1, 'minutes': 1380, 'length': 60}),
      ],
    });
    expect(a.slot(d, 1380, 360, 30)!.day, 8);
    expect(a.slot(d, 1380, 0, 30), isNull);
  });
  test('Busy mode hides only the chosen flexible occurrence until expiry', () {
    final t = rule();
    final a = Agenda({
      'tasks': [t],
      'busy': {
        'date': iso(d),
        'ids': ['task'],
        'expires': d.add(const Duration(hours: 8)).millisecondsSinceEpoch,
      },
    });
    expect(a.visible(a.on(d).single, d), false);
    expect(a.visible(a.on(d).single, d.add(const Duration(hours: 9))), true);
    t['mode'] = 1;
    t['minutes'] = 60;
    expect(a.visible(a.on(d).single, d), true);
  });
  test('Nearby city has a distance limit', () {
    expect(nearestCity(23.81, 90.41), ('Dhaka', 0));
    expect(nearestCity(0, 0), isNull);
    expect(nearestCity(double.nan, 0), isNull);
  });
  test('Quiet hours overnight, focus end and channel preference', () {
    final life = Life(
      initial()..addAll({
        'city': 'London',
        'channel': 2,
        'timerNotify': true,
        'quiet': {'start': 1380, 'end': 360},
      }),
    )..clock = () => d;
    for (final minutes in [1, 359, 360, 1379, 1380, 1441]) {
      final end = d.add(Duration(minutes: minutes)).millisecondsSinceEpoch;
      life.data['end'] = end;
      expect(
        life.desiredChannels(),
        [360, 1379].contains(minutes) ? {end: 2} : isEmpty,
      );
    }
    life.data['timerNotify'] = false;
    expect(life.desiredChannels(), isEmpty);
  });
}
