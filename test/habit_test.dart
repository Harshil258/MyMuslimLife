import 'package:flutter_test/flutter_test.dart';
import 'package:life/core/domain.dart';
import 'package:life/core/habit.dart';
import 'package:life/core/store.dart';
import 'package:timezone/data/latest_all.dart';

void main() {
  initializeTimeZones();
  // Monday 2026-01-05 .. Sunday, fixed prayer times (UTC wall).
  final monday = DateTime.utc(2026, 1, 5);
  List<DateTime> week() => [
    for (var i = 0; i < 7; i++) monday.add(Duration(days: i)),
  ];
  Map<DateTime, Map<String, DateTime?>> times(List<DateTime> days) => {
    for (final d in days)
      d: {
        'Fajr': d.add(const Duration(hours: 5)),
        'Dhuhr': d.add(const Duration(hours: 12)),
        'Asr': d.add(const Duration(hours: 15)),
        'Maghrib': d.add(const Duration(hours: 18)),
        'Isha': d.add(const Duration(hours: 20)),
        'Suhoor': d.add(const Duration(hours: 4, minutes: 30)),
        'Iftar': d.add(const Duration(hours: 18)),
      },
  };
  Data base([Map<String, dynamic> extra = const {}]) => initial()
    ..addAll({
      'city': 'London',
      'alerts': [...prayers],
      'notifyPlan': notifyPreset(2),
      ...extra,
    });
  List<PlannedNotification> plan(Data data, {DateTime? now}) =>
      planNotifications(
        data: data,
        now: now ?? monday.subtract(const Duration(hours: 1)),
        days: week(),
        times: times(week()),
      );

  test('caps: non-prayer <=2/day and <=7/week, prayer exempt', () {
    final planned = plan(base());
    final capped = planned.where((p) => p.countsTowardCap).toList();
    expect(capped.length, lessThanOrEqualTo(7));
    for (final d in week()) {
      expect(
        capped.where((p) => iso(civil(p.time)) == iso(d)).length,
        lessThanOrEqualTo(2),
      );
    }
    // 7 days x 5 adhan + 7 Fajr pre-prayer nudges survive the cap.
    expect(planned.where((p) => p.kind == NotifyKind.adhan).length, 35);
    expect(planned.where((p) => p.kind == NotifyKind.prePrayer).length, 7);
    expect(
      planned
          .firstWhere((p) => p.kind == NotifyKind.prePrayer)
          .time
          .difference(monday.add(const Duration(hours: 5)))
          .inMinutes,
      -10,
    );
  });

  test('no plan, no surprise pings for existing users', () {
    final data = base()..remove('notifyPlan');
    expect(plan(data), isEmpty);
  });

  test('quiet hours silence extras, never enabled Fajr', () {
    final data = base({
      'quiet': {'start': 22 * 60 + 30, 'end': 7 * 60},
    });
    final planned = plan(data);
    expect(
      planned.any(
        (p) =>
            p.kind == NotifyKind.adhan &&
            p.prayer == 'Fajr' &&
            p.time == monday.add(const Duration(hours: 5)),
      ),
      isTrue,
    );
    for (final p in planned.where((p) => p.countsTowardCap)) {
      expect(
        inQuietHours(p.time.hour * 60 + p.time.minute, 22 * 60 + 30, 7 * 60),
        isFalse,
        reason: '$p inside quiet hours',
      );
    }
    expect(inQuietHours(23 * 60, 22 * 60 + 30, 7 * 60), isTrue);
    expect(inQuietHours(12 * 60, 22 * 60 + 30, 7 * 60), isFalse);
  });

  test('nothing non-prayer inside a prayer window', () {
    // Qur'an anchor Isha+30 is fine; force a clash via Maghrib anchor
    // post-adhkar (+20) vs Isha window is not a clash, so use a custom
    // check: every capped ping avoids [adhan, adhan+15).
    final planned = plan(base({'quranAnchor': 'Maghrib'}));
    for (final p in planned.where((p) => p.countsTowardCap)) {
      for (final d in week()) {
        for (final t in times([d])[d]!.values.whereType<DateTime>()) {
          expect(
            !p.time.isBefore(t) &&
                p.time.isBefore(t.add(const Duration(minutes: 15))),
            isFalse,
            reason: '$p inside prayer window $t',
          );
        }
      }
    }
  });

  test('Friday bundle replaces Qur\'an ping that day', () {
    final planned = plan(base());
    final friday = monday.add(const Duration(days: 4));
    expect(friday.weekday, DateTime.friday);
    expect(
      planned.any(
        (p) => p.kind == NotifyKind.jumuah && iso(civil(p.time)) == iso(friday),
      ),
      isTrue,
    );
    expect(
      planned.any(
        (p) => p.kind == NotifyKind.quran && iso(civil(p.time)) == iso(friday),
      ),
      isFalse,
    );
  });

  test('Ramadan sehri/iftar replace adhkar and Qur\'an pings', () {
    final planned = plan(base({'ramadan': true}));
    expect(planned.where((p) => p.kind == NotifyKind.ramadanSehri).length, 7);
    expect(planned.where((p) => p.kind == NotifyKind.ramadanIftar).length, 7);
    expect(
      planned.any(
        (p) => const {
          NotifyKind.postPrayerAdhkar,
          NotifyKind.morningAdhkar,
          NotifyKind.eveningAdhkar,
          NotifyKind.quran,
          NotifyKind.streakRescue,
        }.contains(p.kind),
      ),
      isFalse,
    );
    final sehri = planned.firstWhere((p) => p.kind == NotifyKind.ramadanSehri);
    expect(sehri.time, monday.add(const Duration(hours: 4)));
  });

  test('excused mode pauses prayer alerts and rescue, keeps streak', () {
    final data = base({
      'excusedFrom': iso(monday),
      'excusedUntil': iso(monday.add(const Duration(days: 4))),
      'prayerLog': {iso(monday.subtract(const Duration(days: 1))): 15},
    });
    final planned = plan(data);
    expect(
      planned.any(
        (p) =>
            (p.kind == NotifyKind.adhan ||
                p.kind == NotifyKind.prePrayer ||
                p.kind == NotifyKind.streakRescue) &&
            p.time.isBefore(monday.add(const Duration(days: 5))),
      ),
      isFalse,
    );
    final log = <String, dynamic>{
      for (var i = 1; i <= 5; i++) iso(monday.subtract(Duration(days: i))): 31,
    };
    expect(
      prayerStreakWithGrace(
        log,
        monday.add(const Duration(days: 2)),
        data: data,
      ),
      5,
    );
  });

  test('streak rescue max one/day and only after a partial yesterday', () {
    final data = base({
      'prayerLog': {
        for (var i = 1; i <= 7; i++)
          iso(monday.subtract(Duration(days: i))): 15,
      },
    });
    final planned = plan(data);
    final rescues = planned.where((p) => p.kind == NotifyKind.streakRescue);
    // Cap priority may drop rescue entirely; it must never exceed 1/day.
    for (final d in week()) {
      expect(
        rescues.where((p) => iso(civil(p.time)) == iso(d)).length,
        lessThanOrEqualTo(1),
      );
    }
    final full = base({
      'prayerLog': {iso(monday.subtract(const Duration(days: 1))): 31},
    });
    expect(plan(full).any((p) => p.kind == NotifyKind.streakRescue), isFalse);
  });

  test('bedtime Fajr prep for Fajr strugglers, after Isha', () {
    final planned = plan(base({'struggle': 'fajr'}));
    final bed = planned.where((p) => p.kind == NotifyKind.bedtimeFajrPrep);
    expect(bed, isNotEmpty);
    for (final p in bed) {
      expect(
        p.time.hour * 60 + p.time.minute,
        greaterThanOrEqualTo(20 * 60 + 30),
      );
    }
    // No struggle and no log: no bedtime nag.
    expect(
      plan(base()).any((p) => p.kind == NotifyKind.bedtimeFajrPrep),
      isFalse,
    );
  });

  test('grace streak forgives incomplete days, never resets harshly', () {
    final log = <String, dynamic>{
      iso(monday): 31,
      iso(monday.subtract(const Duration(days: 1))): 7,
      iso(monday.subtract(const Duration(days: 2))): 31,
      iso(monday.subtract(const Duration(days: 3))): 31,
    };
    expect(prayerStreakWithGrace(log, monday), 3);
    expect(prayerStreak(log, monday), 1);
  });

  test('weekly reflection and home personalization', () {
    final log = <String, dynamic>{
      iso(monday): 31,
      iso(monday.subtract(const Duration(days: 1))): 1,
    };
    final r = weeklyReflection(log, monday);
    expect((r.prayers, r.fajr, r.daysPresent, r.bestDay), (6, 2, 2, 5));
    expect(homeStepDose({'habitLevel': 0}), 1);
    expect(homeStepDose({'habitLevel': 2}), 5);
    expect(
      homePhase(
        now: monday.add(const Duration(hours: 4)),
        todayTimes: times([monday])[monday]!,
      ),
      'preFajr',
    );
    expect(homeLeadCard({'struggle': 'fajr'}, 'night'), 'fajrPrep');
    expect(homeLeadCard({}, 'friday'), 'jumuah');
  });

  test('per-prayer offset shifts timetable times, clamped', () {
    final data = base({
      'prayerOffsets': {'Fajr': 10, 'Isha': 99},
      'table': {
        'days': {
          iso(monday): {
            'Fajr': 300,
            'Dhuhr': 720,
            'Asr': 900,
            'Maghrib': 1080,
            'Isha': 1200,
          },
        },
      },
    });
    final agenda = Agenda(data);
    expect(agenda.prayer('Fajr', monday)!.minute, 10);
    expect(prayerOffset(data, 'Isha'), 30);
  });

  test('store merges plan into alarm channels within caps', () {
    final life = Life(
      base({
        'table': {
          'days': {
            for (var i = 0; i < 9; i++)
              iso(monday.add(Duration(days: i))): {
                'Fajr': 300,
                'Dhuhr': 720,
                'Asr': 900,
                'Maghrib': 1080,
                'Isha': 1200,
              },
          },
        },
      }),
    )..clock = () => monday.subtract(const Duration(hours: 1));
    final alarms = life.desiredAlarms();
    // Adhan/pre-prayer dominate; capped extras add at most 7 in week 1.
    expect(alarms.length, greaterThan(35));
    expect(alarms.toSet().length, alarms.length);
  });
}
