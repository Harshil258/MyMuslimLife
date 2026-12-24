import 'package:flutter_test/flutter_test.dart';
import 'package:life/core/domain.dart';
import 'package:timezone/data/latest_all.dart';
import 'package:timezone/timezone.dart';

void main() {
  initializeTimeZones();
  final zone = getLocation('Europe/London');
  test('Q12 gap advances and overlap defaults early', () {
    expect(wall(zone, DateTime.utc(2026, 3, 29), 90).hour, 2);
    expect(wall(zone, DateTime.utc(2026, 10, 25), 90).toUtc().hour, 0);
  });
  test('Q14 last day', () {
    expect(
      repeats(DateTime.utc(2024, 1, 31), DateTime.utc(2024, 2, 29), 3, 1),
      true,
    );
  });
  test('Q10 Q11 offset and unresolved', () {
    final d = DateTime.utc(2026);
    expect(relative(null, 30), isNull);
    for (final minutes in [1110, 1115, 1430]) {
      expect(
        relative(wall(zone, d, minutes), 30)!.difference(d).inMinutes,
        minutes + 30,
      );
    }
  });
  test('Q13 adjacent, overlap and stale', () {
    final d = DateTime.utc(2026);
    expect(overlap(d, 30, d.add(const Duration(minutes: 30)), 10), false);
    expect(overlap(d, 30, d, 10), true);
    expect(() => validateRevision(1, 2), throwsStateError);
  });
  test('Q02 unapproved', () {
    expect(() => reviewed('{}', 'London'), throwsFormatException);
  });
  test(
    'Q15 UTC iCalendar preserves identity and rejects unsupported recurrence',
    () {
      const raw =
          'BEGIN:VCALENDAR\nBEGIN:VEVENT\nSUMMARY:Study\nUID:1@local\nDTSTART:20261201T163000Z\nDTEND:20261201T170000Z\nEND:VEVENT\nEND:VCALENDAR';
      final event = calendarEvent(raw, zone);
      expect(event['length'], 30);
      expect(calendarEvent(raw, zone)['id'], event['id']);
      expect(
        () => calendarEvent(
          raw.replaceFirst('UID:', 'RRULE:FREQ=DAILY\nUID:'),
          zone,
        ),
        throwsFormatException,
      );
    },
  );

  test('special days upcoming sorted with countdown', () {
    final days = upcomingIslamicDays(DateTime.utc(2026, 12, 24));
    expect(days.length, 5);
    for (var i = 1; i < days.length; i++) {
      expect(days[i].$3, greaterThanOrEqualTo(days[i - 1].$3));
    }
    expect(days.first.$3, greaterThanOrEqualTo(0));
  });
  test('prayer streak grace for incomplete today', () {
    final log = {'2026-12-22': 31, '2026-12-23': 31, '2026-12-24': 7};
    expect(prayerStreak(log, DateTime.utc(2026, 12, 24)), 2);
    expect(prayerDaysPresent(log, DateTime.utc(2026, 12, 24)), 3);
  });
}
