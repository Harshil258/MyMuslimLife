import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:life/core/domain.dart';
import 'package:life/core/store.dart';
import 'package:timezone/data/latest_all.dart';

void main() {
  initializeTimeZones();
  final date = DateTime.utc(2026, 1, 1);
  Data activity() => {
    'date': iso(date),
    'length': 30,
    'mode': 1,
    'minutes': 90,
    'repeat': 1,
    'interval': 1,
    'alert': true,
    'skip': [],
    'done': [],
  };
  test(
    'Q19 exact intent excludes ordinary tasks, quiet hours and children',
    () {
      final life = Life(
        initial()..addAll({
          'notify': true,
          'city': 'London',
          'tasks': [
            activity(),
            {...activity(), 'kind': 2, 'minutes': 130},
          ],
          'timerNotify': true,
          'end': date.add(const Duration(minutes: 10)).millisecondsSinceEpoch,
        }),
      )..clock = () => date;
      Set<int> sensitive() {
        final requested = <int>{};
        life.desiredChannels(precise: requested);
        return requested;
      }

      expect(sensitive(), isEmpty);
      life.data['precise'] = true;
      expect(sensitive().length, 8);
      expect(
        sensitive(),
        isNot(
          contains(
            date.add(const Duration(minutes: 90)).millisecondsSinceEpoch,
          ),
        ),
      );
      life.data['quiet'] = {'start': 120, 'end': 140};
      expect(sensitive().length, 1);
      life.data['kid'] = 0;
      expect(sensitive(), isEmpty);
    },
  );
  test('Q16, Q22, Q49 alarm eligibility and deduplication', () {
    final life = Life(
      initial()..addAll({
        'city': 'London',
        'tasks': [activity(), activity()],
        'notify': true,
      }),
    )..clock = () => date;
    expect(life.desiredAlarms().length, 7);
    life.data['pause'] = date
        .add(const Duration(hours: 2))
        .millisecondsSinceEpoch;
    expect(life.desiredAlarms().length, 6);
    life.data.remove('pause');
    life.data['tasks'].removeLast();
    life.data['tasks'].single['done'].add(iso(date));
    expect(life.desiredAlarms().length, 6);
    life.data['tasks'].single['done'].clear();
    expect(life.desiredAlarms().length, 7);
    life.data['kid'] = 0;
    expect(life.desiredAlarms(), isEmpty);
  });
  test(
    'Q03, Q04, Q11 synthetic signed-off-list simulation, separate congregation and unresolved',
    () {
      final raw = jsonEncode({
        'source': 'TEST ONLY',
        'city': 'London',
        'zone': 'Europe/London',
        'version': 'test',
        'days': {
          iso(date): {
            'Fajr': 120,
            'Dhuhr': 600,
            'Asr': 800,
            'Maghrib': 1110,
            'Isha': 1430,
            'mosqueFajr': 140,
          },
        },
      });
      expect(() => reviewed(raw, 'London'), throwsFormatException);
      final table = reviewed(
        raw,
        'London',
        registry: {sha256.convert(utf8.encode(raw)).toString()},
      );
      final data = initial()
        ..addAll({
          'city': 'London',
          'table': table,
          'tasks': [
            activity()..addAll({
              'mode': 2,
              'anchor': 'Isha',
              'offset': 30,
              'repeat': 0,
            }),
          ],
        });
      final a = Agenda(data);
      expect(a.prayer('Fajr', date)!.minute, 0);
      expect(a.prayer('mosqueFajr', date)!.minute, 20);
      final e = a.on(date.add(const Duration(days: 1))).single;
      expect(e.key, iso(date));
      expect(e.time!.minute, 20);
      data.remove('table');
      expect(a.on(date).single.time, isNull);
    },
  );
  test('Q13 earliest free slot respects end and preserves appointment', () {
    final a = Agenda({
      'city': 'London',
      'tasks': [activity()],
    });
    final entries = a.on(date);
    final start = wall(a.zone, date, 80);
    expect(freeSlot(start, wall(a.zone, date, 180), 20, entries)!.hour, 2);
    expect(freeSlot(start, wall(a.zone, date, 125), 20, entries), isNull);
    expect(entries.single.time!.minute, 30);
  });
  test('Q08 normalized bearing and arithmetic calendar epoch', () {
    expect(bearing(51.507, -0.128), closeTo(119, 1));
    expect(hijri(DateTime.utc(2023, 7, 19)), (1445, 1, 1));
  });
  test('Q17 failed mutations are never published', () async {
    final life = Life(initial());
    await expectLater(
      life.commit((x) {
        x['age'] = 'adult';
        throw StateError('rollback');
      }),
      throwsStateError,
    );
    expect(life.data.containsKey('age'), false);
  });
}
