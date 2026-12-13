import 'dart:io';
import 'package:life/core/domain.dart';
import 'package:life/core/lookup.dart';
import 'package:timezone/data/latest_all.dart';

Future<void> main(List<String> args) async {
  initializeTimeZones();
  final day = date(args.single);
  for (final city in cities.keys) {
    try {
      final result = await lookup(city, day, false);
      stdout.writeln(
        '$city · ${iso(day)} · ${result.method} · ${result.starts.length} fields',
      );
    } catch (e) {
      stderr.writeln('$city · ${e.runtimeType}');
      exitCode = 1;
    }
  }
}
