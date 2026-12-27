import 'dart:io';

/// CI guard enforcing zero Material imports/exports across lib/, test/,
/// integration_test/, and tool/.
///
/// Usage:
///   dart run tool/check_no_material.dart
void main() {
  final forbidden = RegExp(
    r'''package:(material_ui/|flutter/material\.dart|flutter/src/material/)''',
  );
  final dirs = ['lib', 'test', 'integration_test', 'tool'];
  final violations = <String>[];

  for (final dirPath in dirs) {
    final dir = Directory(dirPath);
    if (!dir.existsSync()) continue;
    for (final entity in dir.listSync(recursive: true)) {
      if (entity is! File || !entity.path.endsWith('.dart')) continue;
      if (entity.path.endsWith('check_no_material.dart')) continue;
      final lines = entity.readAsLinesSync();
      for (var i = 0; i < lines.length; i++) {
        if (forbidden.hasMatch(lines[i])) {
          violations.add('${entity.path}:${i + 1}: ${lines[i].trim()}');
        }
      }
    }
  }

  final pubspec = File('pubspec.yaml');
  if (pubspec.existsSync()) {
    final lines = pubspec.readAsLinesSync();
    for (var i = 0; i < lines.length; i++) {
      final line = lines[i];
      if (RegExp(
        r'^\s*(material_ui:|uses-material-design:\s*true)',
      ).hasMatch(line)) {
        violations.add('pubspec.yaml:${i + 1}: ${line.trim()}');
      }
    }
  }

  if (violations.isNotEmpty) {
    stderr.writeln('Forbidden Material references found:');
    for (final v in violations) {
      stderr.writeln('  $v');
    }
    exit(1);
  }
  stdout.writeln('OK: Zero forbidden Material imports or pubspec flags.');
}
