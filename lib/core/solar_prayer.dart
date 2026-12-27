import 'dart:math' as math;

import 'package:timezone/timezone.dart' as tz;

import 'domain.dart';

/// Standard global twilight-angle conventions for local astronomical estimates.
/// Never claimed as an officially reviewed local masjid timetable.
class CalculationMethod {
  const CalculationMethod({
    required this.id,
    required this.name,
    required this.fajrAngle,
    this.ishaAngle,
    this.ishaMinutes,
    required this.regionHint,
  });

  final String id;
  final String name;
  final double fajrAngle;
  final double? ishaAngle;
  final int? ishaMinutes;
  final String regionHint;

  String get sourceLabel => ishaMinutes != null
      ? '$name (${fajrAngle.toStringAsFixed(1)}° / +${ishaMinutes}m)'
      : '$name (${fajrAngle.toStringAsFixed(1)}° / ${ishaAngle!.toStringAsFixed(1)}°)';
}

const calculationMethods = <CalculationMethod>[
  CalculationMethod(
    id: 'karachi',
    name: 'Karachi',
    fajrAngle: 18.0,
    ishaAngle: 18.0,
    regionHint: 'India, Pakistan, Bangladesh',
  ),
  CalculationMethod(
    id: 'mwl',
    name: 'MWL',
    fajrAngle: 18.0,
    ishaAngle: 17.0,
    regionHint: 'Global, Europe',
  ),
  CalculationMethod(
    id: 'isna',
    name: 'ISNA',
    fajrAngle: 15.0,
    ishaAngle: 15.0,
    regionHint: 'North America',
  ),
  CalculationMethod(
    id: 'makkah',
    name: 'Umm al-Qura',
    fajrAngle: 18.5,
    ishaMinutes: 90,
    regionHint: 'Saudi Arabia, Gulf',
  ),
  CalculationMethod(
    id: 'egypt',
    name: 'Egypt',
    fajrAngle: 19.5,
    ishaAngle: 17.5,
    regionHint: 'Egypt, Africa',
  ),
  CalculationMethod(
    id: 'kemenag',
    name: 'Kemenag / JAKIM',
    fajrAngle: 20.0,
    ishaAngle: 18.0,
    regionHint: 'Indonesia, Malaysia',
  ),
  CalculationMethod(
    id: 'diyanet',
    name: 'Diyanet',
    fajrAngle: 18.0,
    ishaAngle: 17.0,
    regionHint: 'Turkey',
  ),
];

CalculationMethod methodById(String? id) => calculationMethods.firstWhere(
  (m) => m.id == id,
  orElse: () => calculationMethods.first,
);

/// Returns a sensible default twilight convention for a known city's timezone
/// when no manually imported masjid timetable is loaded.
String defaultMethodForCity(String? city) {
  final zone = cities[city]?.$1;
  if (zone == null) return 'karachi';
  if (zone == 'Asia/Kolkata' ||
      zone == 'Asia/Dhaka' ||
      zone == 'Asia/Karachi') {
    return 'karachi';
  }
  if (zone.startsWith('America/')) return 'isna';
  if (zone == 'Asia/Riyadh' || zone == 'Asia/Dubai') return 'makkah';
  if (zone == 'Africa/Cairo') return 'egypt';
  if (zone == 'Asia/Jakarta' ||
      zone == 'Asia/Kuala_Lumpur' ||
      zone == 'Asia/Singapore') {
    return 'kemenag';
  }
  if (zone == 'Europe/Istanbul') return 'diyanet';
  return 'mwl';
}

/// Computes local minute-of-day prayer times for one civil date using standard
/// astronomical solar-declination and equation-of-time approximations.
/// Returns `null` if twilight angles do not resolve (extreme polar summer).
Map<String, int>? calculateSolarDay({
  required DateTime day,
  required double latitude,
  required double longitude,
  required tz.Location zone,
  required CalculationMethod method,
  required bool hanafi,
}) {
  final utcDay = civil(day);
  final noonProbe = tz.TZDateTime(
    zone,
    utcDay.year,
    utcDay.month,
    utcDay.day,
    12,
  );
  final tzOffsetHours = noonProbe.timeZoneOffset.inMinutes / 60.0;

  // Julian date at local noon (approx UTC).
  final jd =
      _julianDate(utcDay.year, utcDay.month, utcDay.day) -
      longitude / (15 * 24);
  final d = jd - 2451545.0;

  const deg2rad = math.pi / 180.0;
  const rad2deg = 180.0 / math.pi;

  double fixAngle(double a) => (a % 360.0 + 360.0) % 360.0;
  double fixHour(double h) => (h % 24.0 + 24.0) % 24.0;

  final g = fixAngle(357.529 + 0.98560028 * d);
  final q = fixAngle(280.459 + 0.98564736 * d);
  final l = fixAngle(
    q + 1.915 * math.sin(g * deg2rad) + 0.020 * math.sin(2 * g * deg2rad),
  );
  final e = 23.439 - 0.00000036 * d;

  final ra =
      math.atan2(
        math.cos(e * deg2rad) * math.sin(l * deg2rad),
        math.cos(l * deg2rad),
      ) *
      rad2deg /
      15.0;
  final eqt = q / 15.0 - fixHour(ra);
  final decl =
      math.asin(math.sin(e * deg2rad) * math.sin(l * deg2rad)) * rad2deg;

  final dhuhrHours = fixHour(12.0 + tzOffsetHours - longitude / 15.0 - eqt);

  double? hourAngle(double altitudeDeg) {
    final num =
        math.sin(altitudeDeg * deg2rad) -
        math.sin(latitude * deg2rad) * math.sin(decl * deg2rad);
    final den = math.cos(latitude * deg2rad) * math.cos(decl * deg2rad);
    if (den.abs() < 1e-9) return null;
    final cosHa = num / den;
    if (cosHa < -1.0 || cosHa > 1.0) return null;
    return math.acos(cosHa) * rad2deg / 15.0;
  }

  final sunriseHa = hourAngle(-0.833);
  final fajrHa = hourAngle(-method.fajrAngle);
  if (sunriseHa == null || fajrHa == null) return null;

  final asrFactor = hanafi ? 2.0 : 1.0;
  final asrAlt =
      math.atan(
        1.0 / (asrFactor + math.tan((latitude - decl).abs() * deg2rad)),
      ) *
      rad2deg;
  final asrHa = hourAngle(asrAlt);
  if (asrHa == null) return null;

  final fajrH = dhuhrHours - fajrHa;
  final sunriseH = dhuhrHours - sunriseHa;
  final asrH = dhuhrHours + asrHa;
  final maghribH = dhuhrHours + sunriseHa;

  double ishaH;
  if (method.ishaMinutes != null) {
    ishaH = maghribH + method.ishaMinutes! / 60.0;
  } else {
    final ishaHa = hourAngle(-method.ishaAngle!);
    if (ishaHa == null) return null;
    ishaH = dhuhrHours + ishaHa;
  }

  int toMin(double h) => (h * 60.0).round().clamp(0, 1439);

  final fajr = toMin(fajrH);
  final sunrise = toMin(sunriseH);
  final dhuhr = toMin(dhuhrHours);
  final asr = toMin(asrH);
  final maghrib = toMin(maghribH);
  final isha = toMin(ishaH);

  // Enforce strict chronological ordering on valid days.
  if (!(fajr < sunrise &&
      sunrise < dhuhr &&
      dhuhr < asr &&
      asr < maghrib &&
      maghrib < isha)) {
    return null;
  }

  return {
    'Fajr': fajr,
    'Sunrise': sunrise,
    'Dhuhr': dhuhr,
    'Asr': asr,
    'Maghrib': maghrib,
    'Isha': isha,
    'Suhoor': fajr,
    'Iftar': maghrib,
  };
}

/// Builds a 365-day local-estimate timetable matching [Agenda]'s exact schema.
/// Clearly tagged with `localEstimate: true` so the UI never presents it as
/// an officially reviewed masjid timetable.
Data buildEstimatedTable({
  required String city,
  required DateTime startDay,
  required String methodId,
  required bool hanafi,
  int daysCount = 365,
}) {
  final coords = cities[city];
  if (coords == null) throw ArgumentError('Unknown city: $city');
  final zone = tz.getLocation(coords.$1);
  final method = methodById(methodId);
  final base = civil(startDay);
  final days = <String, dynamic>{};

  for (var i = 0; i < daysCount; i++) {
    final d = base.add(Duration(days: i));
    final row = calculateSolarDay(
      day: d,
      latitude: coords.$2,
      longitude: coords.$3,
      zone: zone,
      method: method,
      hanafi: hanafi,
    );
    if (row != null) {
      days[iso(d)] = row;
    }
  }

  return {
    'city': city,
    'zone': coords.$1,
    'source': 'Local estimate · ${method.name}',
    'version': hanafi ? 'Hanafi' : 'Standard',
    'localEstimate': true,
    'method': method.id,
    'days': days,
  };
}

/// Rebuilds an on-device solar estimate table when no reviewed `raw` table is
/// present but the user selected a calculation method and known city.
void restoreSolarEstimate(Data data, {DateTime? now}) {
  if (data['table'] == null &&
      data['calcMethod'] is String &&
      cities.containsKey(data['city'])) {
    try {
      data['table'] = buildEstimatedTable(
        city: data['city'] as String,
        startDay: (now ?? DateTime.now()).subtract(const Duration(days: 1)),
        methodId: data['calcMethod'] as String,
        hanafi: data['hanafi'] == true,
      );
    } catch (_) {}
  }
}

double _julianDate(int year, int month, int day) {
  var y = year;
  var m = month;
  if (m <= 2) {
    y -= 1;
    m += 12;
  }
  final a = (y / 100).floor();
  final b = 2 - a + (a / 4).floor();
  return (365.25 * (y + 4716)).floor() +
      (30.6001 * (m + 1)).floor() +
      day +
      b -
      1524.5;
}
