import 'dart:convert';
import 'dart:io';
import 'package:crypto/crypto.dart';
import 'package:life/core/domain.dart';
import 'package:timezone/data/latest.dart';

/// Offline numerical comparison only. Cannot write the production registry.
String compareYear(
  String candidate,
  String reference,
  String city,
  int year,
  int tolerance,
) {
  if (!cities.containsKey(city) ||
      year < 1900 ||
      year > 9998 ||
      tolerance < 0 ||
      tolerance >= 1440)
    throw ArgumentError('Invalid comparison scope');
  String digest(String s) => sha256.convert(utf8.encode(s)).toString();
  Data parse(String s) => reviewed(s, city, registry: {digest(s)});
  final a = parse(candidate), b = parse(reference);
  if (a['source'].trim().toLowerCase() == b['source'].trim().toLowerCase())
    throw FormatException('A different source is required');
  final end = DateTime.utc(year + 1);
  final start = DateTime.utc(year);
  final n = end.difference(start).inDays;
  if (a['days'].length != n || b['days'].length != n)
    throw FormatException('Expected exactly $n days per file');
  var checks = 0;
  for (var d = start; d.isBefore(end); d = d.add(const Duration(days: 1))) {
    final day = iso(d);
    final Data? row = a['days'][day], ref = b['days'][day];
    if (row == null || ref == null) throw FormatException('Missing $day');
    for (final key in row.keys) {
      final v = ref[key];
      if (v is! int || (row[key] - v).abs() > tolerance)
        throw FormatException('Missing or outside tolerance on $day for $key');
      checks++;
    }
  }
  return '$checks values compared across $n days. Candidate SHA-256 ${digest(candidate)}. Human review required.';
}

void main(List<String> args) {
  try {
    if (args.length != 5)
      throw ArgumentError(
        'Expected city year toleranceMinutes candidate.json reference.json',
      );
    initializeTimeZones();
    stdout.writeln(
      compareYear(
        File(args[3]).readAsStringSync(),
        File(args[4]).readAsStringSync(),
        args[0],
        int.parse(args[1]),
        int.parse(args[2]),
      ),
    );
  } catch (e) {
    stderr.writeln('Comparison failed. $e');
    exitCode = 1;
  }
}
