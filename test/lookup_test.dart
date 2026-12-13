import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:life/core/lookup.dart';
import 'package:timezone/data/latest_all.dart';

void main() {
  initializeTimeZones();
  final day = DateTime.utc(2026, 12, 13);
  String sample({
    String zone = 'Europe/London',
    String time = '04:00',
    double lat = 51.507,
  }) => jsonEncode({
    'code': 200,
    'data': {
      'date': {
        'gregorian': {'date': '13-12-2026'},
      },
      'meta': {
        'latitude': lat,
        'longitude': -0.128,
        'timezone': zone,
        'school': 'STANDARD',
        'method': {'name': 'Synthetic'},
      },
      'timings': {
        'Fajr': time,
        'Sunrise': '05:00',
        'Dhuhr': '11:00',
        'Asr': '14:00',
        'Maghrib': '18:00',
        'Isha': '21:00',
      },
    },
  });
  test('Only city centre, date and Asr option are shared', () {
    expect(
      lookupUri('London', day, true).toString(),
      'https://api.aladhan.com/v1/timings/13-12-2026?latitude=51.507&longitude=-0.128&school=1',
    );
    expect(ReferenceDay.parse(sample(), 'London', day, false).starts.length, 6);
  });
  test('Mismatched, malformed and unordered responses fail closed', () {
    for (final input in [
      sample(zone: 'Europe/Berlin'),
      sample(lat: 51),
      sample(time: '25:01'),
      sample(time: '06:00'),
      sample(time: '--:--'),
    ]) {
      expect(
        () => ReferenceDay.parse(input, 'London', day, false),
        throwsFormatException,
      );
    }
    expect(
      () => ReferenceDay.parse(sample(), 'London', day, true),
      throwsFormatException,
    );
    expect(
      () => ReferenceDay.parse(
        sample(),
        'London',
        DateTime.utc(2026, 12, 14),
        false,
      ),
      throwsFormatException,
    );
  });
}
