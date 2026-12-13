import 'package:life/core/store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:life/core/domain.dart';
import 'package:timezone/data/latest_all.dart';

void main() {
  initializeTimeZones();
  Data task(String id, String day, {int repeat = 0, int minute = 600}) => {
    'id': id,
    'date': day,
    'repeat': repeat,
    'mode': 1,
    'interval': 1,
    'minutes': minute,
    'length': 60,
    'done': [],
    'skip': [],
  };
  test('P08 later conflicts after preview, exclusions and horizon', () {
    final a = Agenda({
      'city': 'London',
      'tasks': [
        task('later', '2026-09-01'),
        task('excluded', '2026-09-02'),
        task('outside', '2027-01-03'),
      ],
    });
    final r = task('candidate', '2026-01-01', repeat: 1)
      ..['skip'] = ['2026-09-02'];
    final result = a.inspect(r);
    expect(result.preview.length, 3);
    expect(result.conflicts.map((e) => e.task['id']), ['later']);
  });
  test('P08 respects midnight spill, adjacent boundaries and edited scope', () {
    final old = task('old', '2026-01-01', repeat: 1, minute: 1430);
    final a = Agenda({
      'city': 'London',
      'tasks': [old],
    });
    final edited = a.resolve(old, date('2026-01-02'))!;
    final r = task('new', '2026-01-02', minute: 20);
    expect(
      a.inspect(r, replacing: edited, future: true).conflicts.single.key,
      '2026-01-01',
    );
    r['minutes'] = 50;
    expect(a.inspect(r, replacing: edited, future: true).conflicts, isEmpty);
  });
  test('P07 sparse preview checks third date beyond one year', () {
    final a = Agenda({
      'city': 'London',
      'tasks': [task('far', '2028-01-31')],
    });
    final r = task('r', '2026-01-31', repeat: 3)..['interval'] = 12;
    expect(a.inspect(r).conflicts.single.key, '2028-01-31');
  });

  test('Q49 meal reminders require active mode and source', () {
    final life = Life(initial())..clock = () => DateTime.utc(2026, 1, 1);
    life.data.addAll({
      'city': 'London',
      'notify': true,
      'tasks': [
        {
          ...task('meal', '2026-01-01'),
          'mode': 2,
          'anchor': 'Iftar',
          'offset': -15,
          'alert': true,
        },
      ],
      'table': {
        'days': {
          '2026-01-01': {'Iftar': 960},
        },
      },
    });
    expect(life.desiredAlarms(), isEmpty);
    life.data['ramadan'] = true;
    expect(
      life.desiredAlarms().single,
      DateTime.utc(2026, 1, 1, 15, 45).millisecondsSinceEpoch,
    );
    life.data.remove('table');
    expect(life.desiredAlarms(), isEmpty);
  });
  test('Q21 fixed instant survives crossing two civil dates', () {
    final item = task('travel', '2026-01-01')
      ..['instant'] = DateTime.utc(2026, 1, 2, 10, 30).millisecondsSinceEpoch;
    final a = Agenda({
      'zone': 'Pacific/Kiritimati',
      'tasks': [item],
    });
    expect(a.on(date('2026-01-03')).single.key, '2026-01-01');
    expect(a.on(date('2026-01-02')), isEmpty);
  });

  test(
    'Q26 task export allowlist excludes secrets and requires adult scope',
    () {
      final state = initial()
        ..addAll({
          'age': 'adult',
          'pin': 'secret',
          'tasks': [
            {
              'title': 'Plan',
              'note': 'private',
              'uid': 'private-uid',
              'mode': 0,
              'anchor': 'Fajr',
            },
          ],
        });
      final summary = exportScope(
        state,
        tasks: true,
        lists: false,
        details: false,
      );
      expect(summary['tasks'], [
        {'title': 'Plan'},
      ]);
      final full = exportScope(state, tasks: true, lists: false, details: true);
      expect(full['tasks'].single['note'], 'private');
      expect(full.toString(), isNot(contains('secret')));
      expect(full.toString(), isNot(contains('private-uid')));
      expect(full.toString(), isNot(contains('Fajr')));
      state['kid'] = 0;
      expect(
        () => exportScope(state, tasks: true, lists: true, details: true),
        throwsStateError,
      );
    },
  );
  test('Q07 revisions are isolated by civil month and city', () {
    final state = initial()
      ..addAll({
        'city': 'London',
        'adjust': -1,
        'dateRevisions': {
          'London|2026-02': {'offset': 1},
        },
      });
    final a = Agenda(state);
    expect(a.dateAdjustment(date('2026-02-01')), 1);
    expect(a.dateAdjustment(date('2026-03-01')), -1);
    state['city'] = 'Delhi';
    expect(a.dateAdjustment(date('2026-02-01')), -1);
  });
  test('Q21 travel rolls reminders back to home time at the boundary', () {
    final now = DateTime.utc(2026, 1, 1);
    final life = Life(
      initial()..addAll({
        'city': 'London',
        'notify': true,
        'tasks': [
          {...task('a', '2026-01-01', repeat: 1, minute: 600), 'alert': true},
        ],
      }),
    )..clock = () => now;
    startTrip(life.data, 'Delhi', now, const Duration(hours: 24));
    final alarms = life.desiredAlarms();
    expect(
      alarms.first,
      DateTime.utc(2026, 1, 1, 4, 30).millisecondsSinceEpoch,
    );
    expect(alarms[1], DateTime.utc(2026, 1, 2, 10).millisecondsSinceEpoch);
    expect(alarms.toSet().length, 7);
    expect(life.tripExpired, false);
    life.clock = () => now.add(const Duration(hours: 24));
    expect(life.tripExpired, true);
    returnHome(life.data);
    expect(life.data['city'], 'London');
    expect(life.data['trip'], isNull);
  });
  test(
    'Travel discards untrusted timetable and retains appointment instants',
    () {
      final now = DateTime.utc(2026, 3, 29);
      final instant = now.add(const Duration(hours: 8)).millisecondsSinceEpoch;
      final state = initial()
        ..addAll({
          'city': 'London',
          'adjust': 1,
          'raw': 'invalid',
          'table': {},
          'alerts': ['Fajr'],
          'tasks': [
            {...task('a', '2026-03-29'), 'instant': instant},
          ],
        });
      startTrip(state, 'Dubai', now, const Duration(hours: 6));
      expect(state['table'], isNull);
      expect(state['alerts'], isEmpty);
      expect(
        Agenda(state).on(now).single.time!.millisecondsSinceEpoch,
        instant,
      );
      expect(
        () => startTrip(state, 'Delhi', now, const Duration(hours: 1)),
        throwsStateError,
      );
      returnHome(state);
      expect(state['adjust'], 1);
      expect(state['table'], isNull);
      expect(state['raw'], isNull);
      expect(state['alerts'], isEmpty);
    },
  );
  test('P07 compare weekly ordinals to independent calendar enumeration', () {
    for (int initial = 0; initial < 7; initial++) {
      final start = DateTime.utc(2028, 2, 26 + initial);
      final firstMonday = start.subtract(Duration(days: start.weekday - 1));
      for (final interval in [1, 2, 4]) {
        final rule = task('weekly', iso(start), repeat: 2)
          ..addAll({
            'interval': interval,
            'days': [2, 4, 7],
            'count': 9,
          });
        final dates = <DateTime>[];
        for (int week = 0; week < 3; week++) {
          for (final index in [1, 3, 6]) {
            final day = firstMonday.add(
              Duration(days: interval * 7 * week + index),
            );
            if (!day.isBefore(start)) dates.add(day);
          }
        }
        for (final (i, d) in dates.indexed) {
          expect(occurrenceNumber(rule, d), i + 1);
        }
        expect(
          occurrenceNumber(
            rule,
            firstMonday.add(Duration(days: 7 * interval * 5 + 1)),
          ),
          isNull,
        );
      }
    }
  });
  test(
    'P07 skipped occurrence and series end remain independent of completion',
    () {
      final rule = task('monthly', '2028-01-31', repeat: 3)
        ..addAll({
          'skip': ['2028-02-29'],
          'done': ['2028-03-31'],
          'until': '2028-04-30',
        });
      final a = Agenda({
        'city': 'London',
        'tasks': [rule],
      });
      expect(a.on(date('2028-02-29')), isEmpty);
      expect(a.on(date('2028-03-31')).single.done, true);
      expect(a.on(date('2028-04-30')).single.done, false);
      expect(a.on(date('2028-05-31')), isEmpty);
      expect(a.inspect(rule).preview.map((e) => e.key), [
        '2028-01-31',
        '2028-03-31',
        '2028-04-30',
      ]);
    },
  );
}
