import 'package:flutter_test/flutter_test.dart';
import 'package:life/core/domain.dart';
import 'package:life/core/solar_prayer.dart';
import 'package:timezone/data/latest_all.dart';
import 'package:timezone/timezone.dart' as tz;

void main() {
  initializeTimeZones();

  test(
    'Solar calculation produces sensible chronological times for Ahmedabad',
    () {
      final row = calculateSolarDay(
        day: DateTime.utc(2026, 12, 27),
        latitude: 23.0225,
        longitude: 72.5714,
        zone: tz.getLocation('Asia/Kolkata'),
        method: methodById('karachi'),
        hanafi: true,
      );
      expect(row, isNotNull);
      expect(row!['Fajr']!, inInclusiveRange(330, 390)); // ~05:30–06:30 IST
      expect(row['Sunrise']!, inInclusiveRange(410, 460)); // ~06:50–07:40 IST
      expect(row['Dhuhr']!, inInclusiveRange(730, 790)); // ~12:10–13:10 IST
      expect(row['Maghrib']!, inInclusiveRange(1050, 1110)); // ~17:30–18:30 IST
      expect(row['Isha']!, inInclusiveRange(1130, 1200)); // ~18:50–20:00 IST
    },
  );

  test('Hanafi Asr is later than Standard Asr', () {
    final zone = tz.getLocation('Asia/Kolkata');
    final std = calculateSolarDay(
      day: DateTime.utc(2026, 6, 15),
      latitude: 28.614,
      longitude: 77.209,
      zone: zone,
      method: methodById('karachi'),
      hanafi: false,
    )!;
    final hanafi = calculateSolarDay(
      day: DateTime.utc(2026, 6, 15),
      latitude: 28.614,
      longitude: 77.209,
      zone: zone,
      method: methodById('karachi'),
      hanafi: true,
    )!;
    expect(hanafi['Asr']!, greaterThan(std['Asr']!));
  });

  test(
    'buildEstimatedTable creates a valid 365-day Agenda-compatible table',
    () {
      final table = buildEstimatedTable(
        city: 'London',
        startDay: DateTime.utc(2026, 1, 1),
        methodId: 'mwl',
        hanafi: false,
      );
      expect(table['localEstimate'], true);
      expect(table['city'], 'London');
      expect((table['days'] as Map).length, greaterThan(200));
      final agenda = Agenda({'city': 'London', 'table': table});
      expect(agenda.prayer('Fajr', DateTime.utc(2026, 3, 15)), isNotNull);
    },
  );

  test(
    'defaultMethodForCity and restoreSolarEstimate survive cold restart without raw JSON',
    () {
      expect(defaultMethodForCity('Ahmedabad'), 'karachi');
      expect(defaultMethodForCity('London'), 'mwl');
      expect(defaultMethodForCity('Toronto'), 'isna');
      expect(defaultMethodForCity('Riyadh'), 'makkah');
      expect(defaultMethodForCity('Jakarta'), 'kemenag');

      final data = <String, dynamic>{
        'city': 'Ahmedabad',
        'calcMethod': 'karachi',
        'hanafi': true,
        'table': null,
      };
      restoreSolarEstimate(data, now: DateTime.utc(2026, 12, 27));
      expect(data['table'], isNotNull);
      expect(data['table']['localEstimate'], true);
      expect(data['table']['version'], 'Hanafi');
      final agenda = Agenda(data);
      expect(agenda.prayer('Fajr', DateTime.utc(2026, 12, 27)), isNotNull);
      expect(agenda.prayer('Asr', DateTime.utc(2026, 12, 27)), isNotNull);
    },
  );
}
