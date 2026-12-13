import 'dart:convert';
import 'dart:io';
import 'package:timezone/timezone.dart';
import 'domain.dart';

String _date(DateTime day) => iso(day).split('-').reversed.join('-');
Uri lookupUri(String city, DateTime day, bool hanafi) {
  final c = cities[city]!;
  return Uri.https('api.aladhan.com', '/v1/timings/${_date(day)}', {
    'latitude': '${c.$2}',
    'longitude': '${c.$3}',
    'school': hanafi ? '1' : '0',
  });
}

// Deliberately incompatible with the persistent timetable and alarm planner.
class ReferenceDay {
  final String method;
  final List<DateTime> starts;
  ReferenceDay(this.method, this.starts);
  static ReferenceDay parse(
    String body,
    String city,
    DateTime day,
    bool hanafi,
  ) {
    final Data root = jsonDecode(body);
    final c = cities[city]!;
    final Data data = root['data'], meta = data['meta'];
    if (root['code'] != 200 ||
        data['date']['gregorian']['date'] != _date(day) ||
        meta['timezone'] != c.$1 ||
        meta['latitude'] != c.$2 ||
        meta['longitude'] != c.$3 ||
        meta['school'] != (hanafi ? 'HANAFI' : 'STANDARD'))
      throw const FormatException();
    final String method = meta['method']['name'];
    if (method.trim().isEmpty || method.length > 160)
      throw const FormatException();
    final zone = getLocation(c.$1);
    final starts = <DateTime>[];
    for (final key in ['Fajr', 'Sunrise', ...prayers.skip(1)]) {
      final String raw = data['timings'][key];
      if (!RegExp(r'^([01]\d|2[0-3]):[0-5]\d$').hasMatch(raw))
        throw const FormatException();
      final minutes =
          int.parse(raw.substring(0, 2)) * 60 + int.parse(raw.substring(3));
      final t = wall(zone, day, minutes);
      if (civil(t) != civil(day) ||
          t.hour * 60 + t.minute != minutes ||
          (starts.isNotEmpty && !t.isAfter(starts.last)))
        throw const FormatException();
      starts.add(t);
    }
    return ReferenceDay(method, starts);
  }
}

Future<ReferenceDay> lookup(String city, DateTime day, bool hanafi) async {
  final client = HttpClient()..connectionTimeout = const Duration(seconds: 6);
  Future<ReferenceDay> read() async {
    final request = await client.getUrl(lookupUri(city, day, hanafi));
    request.followRedirects = false;
    final response = await request.close();
    if (response.statusCode != 200) throw const FormatException();
    final bytes = <int>[];
    await for (final chunk in response) {
      if (bytes.length + chunk.length > 32768) throw const FormatException();
      bytes.addAll(chunk);
    }
    return ReferenceDay.parse(utf8.decode(bytes), city, day, hanafi);
  }

  try {
    return await read().timeout(const Duration(seconds: 12));
  } finally {
    client.close(force: true);
  }
}
