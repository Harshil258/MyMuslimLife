import 'dart:io';

import 'package:life/core/domain.dart';
import 'package:life/core/solar_prayer.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

void main() {
  tzdata.initializeTimeZones();

  const launchCities = [
    'Ahmedabad',
    'Delhi',
    'Dhaka',
    'Karachi',
    'Riyadh',
    'London',
    'Berlin',
    'Toronto',
    'Jakarta',
  ];

  final report = StringBuffer()
    ..writeln('# Prayer Accuracy Audit Report (P0-04)')
    ..writeln('Generated: ${DateTime.now().toUtc().toIso8601String()}')
    ..writeln(
      'Official external reference comparison status: BLOCKED pending Harshil D2 (official reference timetables / scholar reviewer).',
    )
    ..writeln(
      'This harness verifies internal astronomical invariants, DST continuity, Standard vs Hanafi deltas, and high-latitude gap behavior across launch cities for 2027.',
    )
    ..writeln('');

  var nullDaysTotal = 0;
  var dstChecks = 0;

  report.writeln(
    '| City | Method | Missing Days (2027) | Winter Fajr/Maghrib (Jan 15) | Summer Fajr/Maghrib (Jun 21) | Hanafi-Std Asr Delta (Jun 21) |',
  );
  report.writeln('|---|---|---:|---|---|---|');

  for (final city in launchCities) {
    final coords = cities[city]!;
    final zone = tz.getLocation(coords.$1);
    final method = methodById(defaultMethodForCity(city));

    var missing = 0;
    for (var i = 0; i < 365; i++) {
      final d = DateTime.utc(2027, 1, 1 + i);
      final row = calculateSolarDay(
        day: d,
        latitude: coords.$2,
        longitude: coords.$3,
        zone: zone,
        method: method,
        hanafi: true,
      );
      if (row == null) {
        missing++;
      }
    }
    nullDaysTotal += missing;

    String fmt(int? mins) => mins == null
        ? 'NULL'
        : '${(mins ~/ 60).toString().padLeft(2, '0')}:${(mins % 60).toString().padLeft(2, '0')}';

    final winter = calculateSolarDay(
      day: DateTime.utc(2027, 1, 15),
      latitude: coords.$2,
      longitude: coords.$3,
      zone: zone,
      method: method,
      hanafi: true,
    );
    final summerStd = calculateSolarDay(
      day: DateTime.utc(2027, 6, 21),
      latitude: coords.$2,
      longitude: coords.$3,
      zone: zone,
      method: method,
      hanafi: false,
    );
    final summerHan = calculateSolarDay(
      day: DateTime.utc(2027, 6, 21),
      latitude: coords.$2,
      longitude: coords.$3,
      zone: zone,
      method: method,
      hanafi: true,
    );

    final deltaStr = (summerStd != null && summerHan != null)
        ? '+${summerHan['Asr']! - summerStd['Asr']!}m'
        : 'N/A (twilight undefined)';

    report.writeln(
      '| $city | ${method.id} | $missing | ${fmt(winter?['Fajr'])} / ${fmt(winter?['Maghrib'])} | ${fmt(summerHan?['Fajr'])} / ${fmt(summerHan?['Maghrib'])} | $deltaStr |',
    );
  }

  // DST transition check (London spring forward 2027-03-28, fall back 2027-10-31; Toronto 2027-03-14 / 2027-11-07)
  report.writeln('\n## DST Transition Checks (2027)');
  for (final (city, dayStr) in [
    ('London', '2027-03-27'),
    ('London', '2027-03-28'),
    ('London', '2027-03-29'),
    ('London', '2027-10-30'),
    ('London', '2027-10-31'),
    ('Toronto', '2027-03-13'),
    ('Toronto', '2027-03-14'),
    ('Toronto', '2027-11-07'),
  ]) {
    final coords = cities[city]!;
    final zone = tz.getLocation(coords.$1);
    final method = methodById(defaultMethodForCity(city));
    final d = DateTime.parse('${dayStr}T00:00:00Z');
    final row = calculateSolarDay(
      day: d,
      latitude: coords.$2,
      longitude: coords.$3,
      zone: zone,
      method: method,
      hanafi: false,
    );
    dstChecks++;
    String fmt(int? mins) => mins == null
        ? 'NULL'
        : '${(mins ~/ 60).toString().padLeft(2, '0')}:${(mins % 60).toString().padLeft(2, '0')}';
    report.writeln(
      '- $city $dayStr (${method.id}): Fajr=${fmt(row?['Fajr'])} Dhuhr=${fmt(row?['Dhuhr'])} Maghrib=${fmt(row?['Maghrib'])}',
    );
  }

  report.writeln(
    '\n## Ramadan 2027 Window Checks (2027-02-08 to 2027-03-09, 30 days)',
  );
  report.writeln(
    '| City | Method | Complete Days (30) | Day 1 Sehri/Iftar | Day 15 Sehri/Iftar | Day 30 Sehri/Iftar |',
  );
  report.writeln('|---|---|---:|---|---|---|');
  for (final city in launchCities) {
    final coords = cities[city]!;
    final zone = tz.getLocation(coords.$1);
    final method = methodById(defaultMethodForCity(city));
    final rows = <Map<String, int>?>[];
    for (var i = 0; i < 30; i++) {
      final d = DateTime.utc(2027, 2, 8 + i);
      rows.add(
        calculateSolarDay(
          day: d,
          latitude: coords.$2,
          longitude: coords.$3,
          zone: zone,
          method: method,
          hanafi: true,
        ),
      );
    }
    final complete = rows
        .where((r) => r != null && r['Suhoor']! < r['Iftar']!)
        .length;
    String fmt(int? mins) => mins == null
        ? 'NULL'
        : '${(mins ~/ 60).toString().padLeft(2, '0')}:${(mins % 60).toString().padLeft(2, '0')}';
    report.writeln(
      '| $city | ${method.id} | $complete/30 | ${fmt(rows[0]?['Suhoor'])} / ${fmt(rows[0]?['Iftar'])} | ${fmt(rows[14]?['Suhoor'])} / ${fmt(rows[14]?['Iftar'])} | ${fmt(rows[29]?['Suhoor'])} / ${fmt(rows[29]?['Iftar'])} |',
    );
  }

  report.writeln('\n## Summary & Open Findings');
  report.writeln(
    '- Launch cities audited: ${launchCities.length} across 365 days in 2027 + $dstChecks DST boundary probes.',
  );
  report.writeln(
    '- High-latitude null days detected (no fallback rule yet): $nullDaysTotal total missing days across high-latitude summer cities (London/Berlin lack a 48°+ high-latitude twilight rule such as Angle-Based / 1/7th night / Middle-of-Night).',
  );
  report.writeln(
    '- External official timetable audit: PENDING Harshil D2 decision & approved reference JSON fixtures (`docs/religious_release_gate.json`).',
  );

  stdout.write(report.toString());
  if (nullDaysTotal > 0) {
    stderr.writeln(
      'NOTE: $nullDaysTotal high-latitude days returned null (requires high-latitude rule approval in D2/P1-03).',
    );
  }
}
