import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:life/core/store.dart';
import 'package:sqlite3/sqlite3.dart';
import 'package:timezone/data/latest_all.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  initializeTimeZones();
  late Directory dir;
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  bool fail = false;
  setUp(() {
    fail = false;
    dir = Directory.systemTemp.createTempSync();
    messenger.setMockMethodCallHandler(native, (call) async {
      switch (call.method) {
        case 'path':
          return dir.path;
        case 'zone':
          return 'Asia/Dhaka';
        case 'seal':
          if (fail) throw StateError('io');
          return Uint8List.fromList(
            utf8.encode(call.arguments as String).reversed.toList(),
          );
        case 'open':
          return utf8.decode((call.arguments as Uint8List).reversed.toList());
        case 'alarms':
          return true;
        case 'forget':
          return null;
      }
      throw StateError(call.method);
    });
  });
  tearDown(() {
    dir.deleteSync(recursive: true);
    messenger.setMockMethodCallHandler(native, null);
  });
  test(
    'V1 encrypted aggregate migrates once and reloads linked rows atomically',
    () async {
      final path = '${dir.path}/life.db';
      final old = sqlite3.open(path);
      old.execute(
        'CREATE TABLE snapshot(id INTEGER PRIMARY KEY, payload BLOB NOT NULL)',
      );
      final input = initial()
        ..addAll({
          'stage': 8,
          'lists': [
            {
              'name': 'Groceries',
              'items': [
                {'title': 'Milk', 'done': false},
              ],
            },
          ],
          'kids': [
            {'name': 'K', 'items': []},
          ],
          'tasks': [
            {
              'id': 'local',
              'title': 'Walk',
              'mode': 0,
              'repeat': 0,
              'date': '2026-01-01',
              'interval': 1,
              'done': [],
              'skip': [],
              'length': 30,
            },
          ],
        });
      old.execute('INSERT INTO snapshot VALUES (1,?)', [
        Uint8List.fromList(utf8.encode(jsonEncode(input)).reversed.toList()),
      ]);
      old.execute('PRAGMA user_version=1');
      old.dispose();
      var life = await Life.open();
      expect(life.data['lists'].single['name'], 'Groceries');
      expect(
        (await life.vault!
                .customSelect('SELECT COUNT(*) AS n FROM sealed_entity')
                .getSingle())
            .read<int>('n'),
        greaterThanOrEqualTo(3),
      );
      await life.commit((x) => x['tasks'].single['title'] = 'New title');
      fail = true;
      await expectLater(
        life.commit((x) => x['lists'].clear()),
        throwsA(anything),
      );
      fail = false;
      await life.vault!.close();
      life = await Life.open();
      expect(life.data['tasks'].single['title'], 'New title');
      expect(life.data['lists'].single['items'].single['title'], 'Milk');
      expect(life.data['kids'].single['name'], 'K');
      await life.reset();
      expect(
        await life.vault!.customSelect('SELECT * FROM sealed_entity').get(),
        isEmpty,
      );
      await life.vault!.close();
    },
  );
  test('Missing encrypted records fail closed', () async {
    final life = await Life.open();
    await life.commit((x) => x['lists'].add({'name': 'A', 'items': []}));
    await life.vault!.customStatement('DELETE FROM sealed_entity');
    await life.vault!.close();
    await expectLater(Life.open(), throwsStateError);
  });
}
