import 'dart:io';

/// Reproducible localization generator that strips the Material delegate
/// emitted by Flutter 3.50's gen-l10n so the app stays Material-free.
///
/// Usage:
///   dart run tool/gen_l10n.dart
Future<void> main() async {
  final result = await Process.run('flutter', ['gen-l10n'], runInShell: true);
  stdout.write(result.stdout);
  stderr.write(result.stderr);
  if (result.exitCode != 0) exit(result.exitCode);

  final file = File('lib/l10n/app_localizations.dart');
  if (!file.existsSync()) {
    stderr.writeln('Missing ${file.path} after flutter gen-l10n.');
    exit(1);
  }

  var src = file.readAsStringSync();
  final materialImport = RegExp(
    r"import 'package:material"
    r"_ui/material_ui\.dart' show GlobalMaterialLocalizations;\n",
  );
  const widgetsImport =
      "import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;\n";
  src = src.replaceAll(materialImport, widgetsImport);
  src = src.replaceAll(
    '    ...GlobalMaterialLocalizations.delegates,',
    '    GlobalWidgetsLocalizations.delegate,',
  );
  file.writeAsStringSync(src);
  stdout.writeln('Patched ${file.path} to remove GlobalMaterialLocalizations.');
}
