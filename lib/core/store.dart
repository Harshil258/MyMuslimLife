import 'dart:convert';

import 'package:uuid/uuid.dart';
import 'package:crypto/crypto.dart';

import 'dart:io';

import 'package:flutter/services.dart';
import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:flutter/foundation.dart';
import 'package:timezone/timezone.dart';

import 'domain.dart';
import 'habit.dart';
import 'solar_prayer.dart';
import '../l10n/app_localizations.dart';

import 'dart:ui' show Locale, PlatformDispatcher;

const native = MethodChannel('life/device');

class Vault extends GeneratedDatabase {
  Vault(super.e);
  @override
  int get schemaVersion => 2;
  @override
  Iterable<TableInfo<Table, Object?>> get allTables => [];
  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) async {
      final schema = await rootBundle.loadString('assets/local_schema.sql');
      for (final sql in schema.replaceAll(RegExp('--.*'), '').split(';')) {
        if (sql.trim().isNotEmpty) await customStatement(sql);
      }
      await customStatement(
        'CREATE TABLE snapshot(id INTEGER PRIMARY KEY, payload BLOB NOT NULL)',
      );
      await _createEntities();
    },
    onUpgrade: (m, from, to) async {
      if (from == 1) await _createEntities();
    },
    beforeOpen: (_) async {
      await customStatement('PRAGMA foreign_keys=ON');
    },
  );
  Future<void> _createEntities() => customStatement('''
    CREATE TABLE sealed_entity(
      id TEXT PRIMARY KEY, owner INTEGER NOT NULL REFERENCES snapshot(id) ON DELETE CASCADE,
      payload BLOB NOT NULL, revision INTEGER NOT NULL DEFAULT 1 CHECK(revision>0)
    )''');
  Future<Uint8List> _seal(Object value) async =>
      await native.invokeMethod<Uint8List>('seal', jsonEncode(value)) ??
      (throw StateError('Cannot encrypt'));
  Future<Data> _open(Uint8List payload) async =>
      jsonDecode(
            await native.invokeMethod<String>('open', payload) ??
                (throw StateError('Cannot decrypt')),
          )
          as Data;

  // The encrypted manifest authenticates the ordering and exact ciphertext of
  // each row. Neither task identifiers nor record types are plaintext indices.
  final _cache = <String, (String, String, String)>{};
  static const groups = ['tasks', 'lists', 'kids', 'journal'];
  Future<Data?> load() async {
    final bytes = await read();
    if (bytes == null) return null;
    final root = await _open(bytes);
    if (!root.containsKey('storageVersion')) {
      await persist(root);
      return root;
    }
    if (root['storageVersion'] != 2) throw StateError('Newer storage version');
    final Data state = root['settings'];
    final records = await customSelect(
      'SELECT id,payload FROM sealed_entity WHERE owner=1',
    ).get();
    final byId = {
      for (final row in records)
        row.read<String>('id'): row.read<Uint8List>('payload'),
    };
    for (final group in groups) {
      final rows = <dynamic>[];
      for (final ref in (root[group] as List? ?? const [])) {
        final String id = ref['key'];
        final bytes = byId.remove(id);
        if (bytes == null || sha256.convert(bytes).toString() != ref['digest'])
          throw StateError('Incomplete encrypted store');
        final item = await _open(bytes);
        if (item['key'] != id || item['group'] != group)
          throw StateError('Invalid record binding');
        final value = item['value'];
        rows.add(value);
        _cache[_index(group, rows.length - 1, value)] = (
          id,
          jsonEncode(value),
          ref['digest'],
        );
      }
      state[group] = rows;
    }
    if (byId.isNotEmpty) throw StateError('Unexpected encrypted record');
    return state;
  }

  String _index(String group, int i, Data row) =>
      group == 'tasks' || group == 'journal'
      ? '$group/${row['id']}'
      : '$group/$i';
  Future<void> persist(Data state) async {
    final header = <String, dynamic>{
      'storageVersion': 2,
      'settings': {
        for (final e in state.entries)
          if (!groups.contains(e.key) && e.key != 'table') e.key: e.value,
      },
    };
    final pending = <String, Uint8List>{};
    final next = <String, (String, String, String)>{};
    for (final group in groups) {
      final order = <Data>[];
      for (final (i, value) in (state[group] as List? ?? const []).indexed) {
        final index = _index(group, i, value);
        if (next.containsKey(index)) throw StateError('Duplicate item');
        final previous = _cache[index];
        final id = previous?.$1 ?? const Uuid().v4();
        final text = jsonEncode(value);
        String digest;
        if (previous != null && previous.$2 == text) {
          digest = previous.$3;
        } else {
          final buffer = await _seal({
            'group': group,
            'key': id,
            'value': value,
          });
          pending[id] = buffer;
          digest = sha256.convert(buffer).toString();
        }
        next[index] = (id, text, digest);
        order.add({'key': id, 'digest': digest});
      }
      header[group] = order;
    }
    final envelope = await _seal(header);
    await transaction(() async {
      await customStatement(
        'INSERT INTO snapshot(id,payload) VALUES(1,?) ON CONFLICT(id) DO UPDATE SET payload=excluded.payload',
        [envelope],
      );
      for (final index in _cache.keys.where((k) => !next.containsKey(k))) {
        await customStatement('DELETE FROM sealed_entity WHERE id=?', [
          _cache[index]!.$1,
        ]);
      }
      for (final e in pending.entries) {
        await customStatement(
          'INSERT INTO sealed_entity(id,owner,payload) VALUES(?,1,?) ON CONFLICT(id) DO UPDATE SET payload=excluded.payload,revision=revision+1',
          [e.key, e.value],
        );
      }
    });
    _cache
      ..clear()
      ..addAll(next);
  }

  Future<void> clearData() async {
    await customStatement('DELETE FROM snapshot');
    _cache.clear();
  }

  Future<void> put(Uint8List bytes) => transaction(() async {
    await customStatement('INSERT OR REPLACE INTO snapshot VALUES(1,?)', [
      bytes,
    ]);
  });
  Future<Uint8List?> read() async => (await customSelect(
    'SELECT payload FROM snapshot',
  ).getSingleOrNull())?.read<Uint8List>('payload');
}

Data initial() => {
  'tasks': [],
  'lists': [],
  'kids': [],
  'journal': [],
  'style': 1,
  'stage': 0,
  'cards': [0, 1, 2, 3],
  'hidden': [],
  'alerts': [],
};
final provider = ChangeNotifierProvider<Life>(
  (_) => throw StateError('Missing repository'),
);

/// Last-resort recovery for a store that will not open (boot-error screen).
/// Deletes the encrypted database files and asks the platform to forget
/// alarms/keys, mirroring [Life.reset]. Only ever called after an explicit
/// user confirmation; the storage format itself is unchanged.
Future<void> eraseLocalStore() async {
  final path = await native.invokeMethod<String>('path');
  if (path != null) {
    for (final suffix in ['', '-wal', '-shm', '-journal']) {
      final file = File('$path/life.db$suffix');
      if (await file.exists()) await file.delete();
    }
  }
  try {
    await native.invokeMethod<bool>('alarms', <String, dynamic>{});
  } catch (_) {}
  try {
    await native.invokeMethod('forget');
  } catch (_) {}
}

class Life extends ChangeNotifier {
  Life(this.data, [this.vault]);
  Data data;
  final Vault? vault;
  int revision = 0;
  bool writing = false;
  DateTime Function() clock = DateTime.now;
  static Future<Life> open() async {
    final path = await native.invokeMethod<String>('path');
    final db = Vault(NativeDatabase(File('$path/life.db')));
    try {
      final data = await db.load() ?? initial();
      data['zone'] = await native.invokeMethod<String>('zone');
      data.remove('table');
      if (data['raw'] != null) {
        try {
          data['table'] = reviewed(data['raw'], data['city']);
        } catch (_) {
          data.remove('raw');
        }
      }
      restoreSolarEstimate(data);
      final life = Life(data, db);
      if (life.tripExpired) await life.commit(returnHome);
      return life;
    } catch (_) {
      await db.close();
      rethrow;
    }
  }

  Future<void> commit(void Function(Data) change) async {
    if (writing) throw StateError('busy');
    writing = true;
    try {
      final Data copy = jsonDecode(jsonEncode(data));
      change(copy);
      await vault?.persist(copy);
      data = copy;
      revision++;
      notifyListeners();
    } finally {
      writing = false;
    }
  }

  Future<void> reset() async {
    if (writing) throw StateError('busy');
    writing = true;
    try {
      if (vault != null) {
        await native.invokeMethod<bool>('alarms', <String, dynamic>{});
        await vault!.clearData();
      }
      data = initial()..['zone'] = data['zone'];
      revision++;
      notifyListeners();
      if (vault != null) await native.invokeMethod('forget');
    } finally {
      writing = false;
    }
  }

  List<int> desiredAlarms() => desiredChannels().keys.toList()..sort();
  String get body {
    final lang =
        data['lang'] ?? PlatformDispatcher.instance.locale.languageCode;
    return lookupAppLocalizations(
      Locale(['en', 'bn', 'hi', 'ar', 'ur'].contains(lang) ? lang : 'en'),
    ).reminderBody;
  }

  bool get tripExpired =>
      data['trip'] != null &&
      data['trip']['end'] <= clock().millisecondsSinceEpoch;
  Map<int, int> desiredChannels({Set<int>? precise}) {
    final instant = clock();
    final int? end = data['trip']?['end'];
    final times = _channels(data, instant, precise, before: end);
    if (end != null &&
        end < instant.add(const Duration(days: 7)).millisecondsSinceEpoch) {
      final home = {...data};
      returnHome(home);
      times.addAll(_channels(home, instant, precise, from: end));
    }
    return times;
  }

  Map<int, int> _channels(
    Data data,
    DateTime now,
    Set<int>? precise, {
    int? before,
    int? from,
  }) {
    final a = Agenda(data);
    final days = civil(TZDateTime.from(now, a.zone));
    final times = <int, int>{};
    void add(
      DateTime? t,
      int mode, {
      bool sensitive = false,
      bool quietExempt = false,
    }) {
      if (t == null) return;
      if (before != null && t.millisecondsSinceEpoch >= before ||
          from != null && t.millisecondsSinceEpoch < from)
        return;
      final q = quietExempt ? null : data['quiet'];
      if (q != null) {
        final lt = TZDateTime.from(t, a.zone);
        final m = lt.hour * 60 + lt.minute;
        final int start = q['start'], end = q['end'];
        if (start < end ? m >= start && m < end : m >= start || m < end) return;
      }
      if (t.isAfter(now) &&
          t.millisecondsSinceEpoch >= (data['pause'] ?? 0) &&
          t.isBefore(now.add(const Duration(days: 7)))) {
        if (sensitive && data['precise'] == true)
          precise?.add(t.millisecondsSinceEpoch);
        times.update(
          t.millisecondsSinceEpoch,
          (prior) => prior > mode ? prior : mode,
          ifAbsent: () => mode,
        );
      }
    }

    if (data['kid'] == null) {
      final int defaultMode = data['channel'] ?? 0;
      if (data['timerNotify'] == true && data['end'] != null)
        add(
          DateTime.fromMillisecondsSinceEpoch(data['end']),
          defaultMode,
          sensitive: true,
        );
      for (int i = 0; i <= 7; i++) {
        final d = days.add(Duration(days: i));
        // Excused/period mode pauses prayer alerts shame-free; the
        // habit plan below applies the same rule to its own kinds.
        if (!excusedOn(data, d)) {
          for (final p in data['alerts']) {
            add(
              a.prayer(p, d),
              data['channels']?[p] ?? defaultMode,
              sensitive: true,
              // Once a habit plan exists, enabled prayer alerts are
              // prayer-class: quiet hours silence extras, not Fajr.
              quietExempt: data['notifyPlan'] != null,
            );
          }
        }
        if (data['notify'] == true) {
          for (final e in a.on(d)) {
            if (e.task['mode'] == 2 &&
                ['Suhoor', 'Iftar'].contains(e.task['anchor']) &&
                data['ramadan'] != true)
              continue;
            if (!e.done && e.task['alert'] == true)
              add(e.time, defaultMode, sensitive: e.task['kind'] == 2);
          }
        }
      }
      // Habit notification plan: caps/quiet/prayer-window rules live in
      // core/habit.dart; here we only merge instants into the existing
      // alarm channel map (dedupe by instant keeps the adhan mode).
      // User-created task reminders above are appointments, not
      // engagement pings, so they stay outside the habit budget.
      if (data['notifyPlan'] != null) {
        final planDays = [
          for (int i = 0; i <= 7; i++) days.add(Duration(days: i)),
        ];
        final planned = planNotifications(
          data: data,
          now: now,
          days: planDays,
          times: {
            for (final d in planDays)
              d: {for (final name in anchors) name: a.prayer(name, d)},
          },
          minuteOfDay: (t) {
            final lt = TZDateTime.from(t, a.zone);
            return lt.hour * 60 + lt.minute;
          },
          wallTime: (day, minutes) => wall(a.zone, day, minutes),
        );
        for (final p in planned) {
          add(
            p.time,
            (p.kind == NotifyKind.adhan && p.prayer != null)
                ? (data['channels']?[p.prayer] ?? defaultMode)
                : defaultMode,
            sensitive: isPrayerClass(p.kind),
            quietExempt: isPrayerClass(p.kind),
          );
        }
      }
    }
    return times;
  }

  Future<bool> alarms() async {
    if (vault == null) return true;
    final precise = <int>{};
    final plan = desiredChannels(precise: precise);
    return await native.invokeMethod<bool>('alarms', {
          'times': plan.keys.toList(),
          'precise': precise.toList(),
          'modes': plan.values.toList(),
          'body': body,
        }) ??
        false;
  }
}
