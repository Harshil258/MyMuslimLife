import 'dart:io';
import 'package:life/core/lookup.dart';
import 'package:timezone/data/latest_all.dart';

Future<void> main(List<String> args) async {
  initializeTimeZones();
  final city = args[0], day = DateTime.parse('${args[1]}T00:00:00Z');
  final hanafi = args[2] == '1';
  final result = args.length == 4
      ? ReferenceDay.parse(File(args[3]).readAsStringSync(), city, day, hanafi)
      : await lookup(city, day, hanafi);
  stdout.writeln(
    '$city ${args[1]} ${result.method} · ${result.starts.length} entries. No approval granted.',
  );
}
