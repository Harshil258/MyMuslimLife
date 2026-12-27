import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:timezone/timezone.dart';

typedef Data = Map<String, dynamic>;
const cities = <String, (String, double, double)>{
  'Ahmedabad': ('Asia/Kolkata', 23.0225, 72.5714),
  'Delhi': ('Asia/Kolkata', 28.614, 77.209),
  'Mumbai': ('Asia/Kolkata', 19.076, 72.878),
  'Hyderabad': ('Asia/Kolkata', 17.385, 78.487),
  'Dhaka': ('Asia/Dhaka', 23.81, 90.41),
  'Sylhet': ('Asia/Dhaka', 24.89, 91.87),
  'Riyadh': ('Asia/Riyadh', 24.714, 46.675),
  'Madinah': ('Asia/Riyadh', 24.47, 39.61),
  'Jeddah': ('Asia/Riyadh', 21.54, 39.17),
  'London': ('Europe/London', 51.507, -0.128),
  'Berlin': ('Europe/Berlin', 52.52, 13.405),
  'Chicago': ('America/Chicago', 41.88, -87.63),
  'Dubai': ('Asia/Dubai', 25.204, 55.27),
  'Jakarta': ('Asia/Jakarta', -6.21, 106.85),
  'Istanbul': ('Europe/Istanbul', 41.0082, 28.9784),
  'Cairo': ('Africa/Cairo', 30.0444, 31.2357),
  'Kuala Lumpur': ('Asia/Kuala_Lumpur', 3.139, 101.6869),
  'Singapore': ('Asia/Singapore', 1.3521, 103.8198),
  'Karachi': ('Asia/Karachi', 24.8607, 67.0011),
  'Lahore': ('Asia/Karachi', 31.5204, 74.3587),
  'Toronto': ('America/Toronto', 43.6532, -79.3832),
  'New York': ('America/New_York', 40.7128, -74.006),
};
const prayers = ['Fajr', 'Dhuhr', 'Asr', 'Maghrib', 'Isha'];
const anchors = [...prayers, 'Suhoor', 'Iftar'];
String iso(DateTime d) => d.toIso8601String().substring(0, 10);
DateTime civil(DateTime d) => DateTime.utc(d.year, d.month, d.day);
DateTime date(String s) => DateTime.parse('${s}T00:00:00Z');
TZDateTime wall(Location z, DateTime day, int minutes, {bool later = false}) {
  final target = civil(day).add(Duration(minutes: minutes));
  final offsets = {
    for (final h in [-24, 0, 24])
      TZDateTime.from(
        target.add(Duration(hours: h)),
        z,
      ).timeZoneOffset.inMilliseconds,
  }.toList()..sort((a, b) => b.compareTo(a));
  for (int i = 0; i <= 1440; i++) {
    for (final offset in later ? offsets.reversed : offsets) {
      final t = TZDateTime.fromMillisecondsSinceEpoch(
        z,
        target.millisecondsSinceEpoch + i * 60000 - offset,
      );
      if (t.timeZoneOffset.inMilliseconds == offset) return t;
    }
  }
  throw FormatException();
}

TZDateTime? relative(TZDateTime? t, int offset) =>
    t?.add(Duration(minutes: offset));
bool repeats(DateTime start, DateTime d, int frequency, int interval) {
  if (d.isBefore(start)) return false;
  final days = d.difference(start).inDays;
  return switch (frequency) {
    1 => days % interval == 0,
    2 => days % (7 * interval) == 0,
    3 =>
      ((d.year - start.year) * 12 + d.month - start.month) % interval == 0 &&
          d.day == min(start.day, DateTime.utc(d.year, d.month + 1, 0).day),
    _ => days == 0,
  };
}

bool overlap(DateTime a, int length, DateTime b, int other) =>
    a.isBefore(b.add(Duration(minutes: other))) &&
    b.isBefore(a.add(Duration(minutes: length)));
void validateRevision(int before, int now) {
  if (before != now) throw StateError('stale');
}

// Only independently reviewed file digests belong here. Never trust metadata from the file.
const approved = <String>{};
Data reviewed(String raw, String city, {Set<String> registry = approved}) {
  if (!registry.contains(sha256.convert(utf8.encode(raw)).toString()))
    throw FormatException();
  final Data file = jsonDecode(raw);
  if (file['city'] != city ||
      file['zone'] != cities[city]?.$1 ||
      file['source'] is! String ||
      file['version'] is! String ||
      (file['source'] as String).trim().isEmpty ||
      (file['version'] as String).trim().isEmpty)
    throw FormatException();
  final z = getLocation(file['zone']);
  final days = file['days'] as Data;
  if (days.isEmpty) throw FormatException();
  for (final entry in days.entries) {
    final d = date(entry.key);
    if (iso(d) != entry.key) throw FormatException();
    final row = entry.value as Data;
    var last = -1;
    for (final name in prayers) {
      final v = row[name];
      if (v is! int || v <= last) throw FormatException();
      last = v;
    }
    for (final minutes in row.values) {
      if (minutes is! int ||
          minutes < 0 ||
          minutes >= 1440 ||
          wall(z, d, minutes).hour * 60 + wall(z, d, minutes).minute != minutes)
        throw FormatException();
    }
  }
  return file;
}

double bearing(double lat, double lon) {
  const r = pi / 180;
  final delta = (39.8262 - lon) * r;
  return (atan2(
                sin(delta),
                cos(lat * r) * tan(21.4225 * r) - sin(lat * r) * cos(delta),
              ) /
              r +
          360) %
      360;
}

(int, int, int) hijri(DateTime d) {
  var days = civil(d).difference(DateTime.utc(622, 7, 19)).inDays;
  var year = (30 * days + 10646) ~/ 10631;
  days -= 354 * (year - 1) + (3 + 11 * year) ~/ 30;
  var month = 1;
  while (month < 12 && days >= 29 + month % 2) {
    days -= 29 + month % 2;
    month++;
  }
  return (year, month, days + 1);
}

/// Ordinals count original dates, so deleting an occurrence never extends a series.
int? occurrenceNumber(Data rule, DateTime d) {
  final start = date(rule['date']);
  final int interval = (rule['interval'] as int?) ?? 1,
      frequency = (rule['repeat'] as int?) ?? 0;
  if (d.isBefore(start) || interval < 1) return null;
  final diff = d.difference(start).inDays;
  int ordinal;
  if (frequency == 2 && (rule['days'] as List?)?.isNotEmpty == true) {
    final days = (rule['days'] as List).cast<int>().toSet();
    final week = (diff + start.weekday - 1) ~/ 7;
    if (!days.contains(d.weekday) || week % interval != 0) return null;
    ordinal =
        (week ~/ interval) * days.length +
        days.where((v) => v <= d.weekday).length -
        days.where((v) => v < start.weekday).length;
  } else {
    if (!repeats(start, d, frequency, interval)) return null;
    ordinal =
        1 +
        switch (frequency) {
          1 => diff ~/ interval,
          2 => diff ~/ (interval * 7),
          3 => ((d.year - start.year) * 12 + d.month - start.month) ~/ interval,
          _ => 0,
        };
  }
  if (rule['count'] != null && ordinal > rule['count']) return null;
  return ordinal;
}

class Entry {
  final Data task;
  final DateTime day;
  final TZDateTime? time;
  Entry(this.task, this.day, this.time);
  String get key => iso(day);
  bool get done => task['done'].contains(key);
  int get length => task['length'];
}

class Agenda {
  final Data data;
  Agenda(this.data);
  // Memoized per Agenda instance; Home keeps one Agenda per data
  // revision, so caches are exact and die with the revision.
  final _onCache = <DateTime, List<Entry>>{};
  final _prayerCache = <(String, DateTime), TZDateTime?>{};
  Object? _cachedTable;
  void _checkTable() {
    if (identical(_cachedTable, data['table'])) return;
    _cachedTable = data['table'];
    _prayerCache.clear();
    _onCache.clear();
  }

  Location get zone {
    final name = cities[data['city']]?.$1 ?? data['zone'];
    return timeZoneDatabase.locations[name] ?? UTC;
  }

  String monthKey(DateTime d) => "${data['city']}|${iso(d).substring(0, 7)}";
  int dateAdjustment(DateTime d) =>
      data['dateRevisions']?[monthKey(d)]?['offset'] ?? data['adjust'] ?? 0;
  TZDateTime? prayer(String name, DateTime day) {
    _checkTable();
    return _prayerCache.putIfAbsent((name, day), () {
      final v = data['table']?['days']?[iso(day)]?[name];
      if (v == null) return null;
      // Per-prayer masjid offset (-30..+30 min): calculated times can
      // be matched to the user's local masjid, the trust fix users
      // ask for when two nearby timetables disagree.
      final raw = (data['prayerOffsets'] as Map?)?[name];
      final offset = raw is int ? raw.clamp(-30, 30) : 0;
      return wall(zone, day, v).add(Duration(minutes: offset));
    });
  }

  Entry? resolve(Data task, DateTime d) {
    if (occurrenceNumber(task, d) == null ||
        (task['until'] != null && iso(d).compareTo(task['until']) > 0) ||
        task['skip'].contains(iso(d)))
      return null;
    final time = switch (task['mode']) {
      1 =>
        task['instant'] != null
            ? TZDateTime.fromMillisecondsSinceEpoch(zone, task['instant'])
            : wall(zone, d, task['minutes'], later: task['late'] == true),
      2 => relative(prayer(task['anchor'], d), task['offset']),
      _ => null,
    };
    return Entry(task, d, time);
  }

  /// Check a rolling year, plus the next three occurrences even for sparse rules.
  /// Keep the candidate list independent of the number of DST notices.
  ({List<Entry> preview, List<Entry> conflicts}) inspect(
    Data rule, {
    Entry? replacing,
    bool future = false,
  }) {
    final start = date(rule['date']);
    final preview = <Entry>[], conflicts = <Entry>[];
    final cache = <DateTime, List<Entry>>{};
    final encountered = <(String, String)>{};
    final until = rule['until'] == null ? null : date(rule['until']);
    final timed = rule['mode'] == 1 || rule['mode'] == 2;
    for (int i = 0; i < 6200; i++) {
      if (preview.length >= 3 && (i >= 366 || !timed)) break;
      final day = start.add(Duration(days: i));
      if (until != null && day.isAfter(until)) break;
      final e = resolve(rule, day);
      if (e != null) {
        if (preview.length < 3) preview.add(e);
        if (e.time != null) {
          for (int j = -1; j <= 1; j++) {
            final key = civil(e.time!).add(Duration(days: j));
            for (final other in cache.putIfAbsent(key, () => on(key))) {
              if (other.time == null) continue;
              if (replacing != null &&
                  other.task['id'] == replacing.task['id'] &&
                  (future
                      ? !other.day.isBefore(replacing.day)
                      : other.key == replacing.key))
                continue;
              if (overlap(e.time!, e.length, other.time!, other.length) &&
                  encountered.add((other.task['id'] as String, other.key)))
                conflicts.add(other);
            }
          }
        }
        if (rule['count'] != null &&
            occurrenceNumber(rule, day) == rule['count'])
          break;
      }
      if (rule['repeat'] == 0) break;
    }
    return (preview: preview, conflicts: conflicts);
  }

  bool visible(Entry e, DateTime at) {
    final b = data['busy'];
    return !(e.task['mode'] == 0 &&
        b != null &&
        b['date'] == e.key &&
        b['expires'] > at.millisecondsSinceEpoch &&
        b['ids'].contains(e.task['id']));
  }

  TZDateTime? slot(
    DateTime day,
    int from,
    int until,
    int minutes, {
    DateTime? after,
  }) {
    final begin = wall(zone, day, from);
    final end = wall(
      zone,
      day.add(Duration(days: until <= from ? 1 : 0)),
      until,
    );
    final first = after != null && after.isAfter(begin)
        ? TZDateTime.fromMillisecondsSinceEpoch(
            zone,
            ((after.millisecondsSinceEpoch + 59999) ~/ 60000) * 60000,
          )
        : begin;
    return freeSlot(first, end, minutes, [
      for (final i in [-1, 0, 1]) ...on(day.add(Duration(days: i))),
    ]);
  }

  List<Entry> on(DateTime day) {
    _checkTable();
    return _onCache.putIfAbsent(day, () => _onUncached(day));
  }

  List<Entry> _onUncached(DateTime day) {
    final result = <Entry>[];
    for (final task in data['tasks']) {
      // A fixed instant can cross two civil dates when switching zones.
      if (task['repeat'] == 0 && task['mode'] == 1 && task['instant'] != null) {
        final instant = TZDateTime.fromMillisecondsSinceEpoch(
          zone,
          task['instant'],
        );
        if (civil(instant) == day) {
          final entry = resolve(task, date(task['date']));
          if (entry != null) result.add(entry);
        }
        continue;
      }
      for (final i in [-1, 0, 1]) {
        final e = resolve(task, day.add(Duration(days: i)));
        if (e != null && civil(e.time ?? e.day) == day) result.add(e);
      }
    }
    result.sort(
      (a, b) => (a.time?.millisecondsSinceEpoch ?? 9000000000000000).compareTo(
        b.time?.millisecondsSinceEpoch ?? 9000000000000000,
      ),
    );
    return result;
  }
}

/// Search an explicit local window. Appointments are read-only inputs.
TZDateTime? freeSlot(
  TZDateTime start,
  TZDateTime limit,
  int minutes,
  Iterable<Entry> entries,
) {
  var candidate = start;
  final busy = entries.where((e) => e.time != null).toList()
    ..sort((a, b) => a.time!.compareTo(b.time!));
  for (final e in busy) {
    if (overlap(candidate, minutes, e.time!, e.length)) {
      candidate = e.time!.add(Duration(minutes: e.length));
    }
  }
  return candidate.add(Duration(minutes: minutes)).isAfter(limit)
      ? null
      : candidate;
}

/// Deliberately narrow offline iCalendar subset. Never opens a URL or attachment.
Data calendarEvent(String raw, Location zone) {
  if (raw.length > 65536) throw FormatException();
  final lines = raw
      .trim()
      .replaceAll(RegExp(r'\r?\n[ \t]'), '')
      .split(RegExp(r'\r?\n'));
  if (lines.first != 'BEGIN:VCALENDAR' ||
      lines.last != 'END:VCALENDAR' ||
      lines.where((v) => v == 'BEGIN:VEVENT').length != 1 ||
      lines.where((v) => v == 'END:VEVENT').length != 1)
    throw FormatException();
  final first = lines.indexOf('BEGIN:VEVENT'),
      last = lines.indexOf('END:VEVENT');
  if (last <= first) throw FormatException();
  final fields = <String, String>{};
  for (final line in lines.sublist(first + 1, last)) {
    final p = line.indexOf(':');
    if (p < 1) throw FormatException();
    final key = line.substring(0, p);
    if ([
          'BEGIN',
          'END',
          'RRULE',
          'RDATE',
          'EXDATE',
          'RECURRENCE-ID',
        ].contains(key) ||
        fields.containsKey(key))
      throw FormatException();
    fields[key] = line.substring(p + 1).trim();
  }
  DateTime instant(String? v) {
    if (v == null || !RegExp(r'^\d{8}T\d{4}00Z$').hasMatch(v))
      throw FormatException();
    final value = DateTime.parse(v);
    if (value
            .toIso8601String()
            .replaceAll(RegExp('[-:]'), '')
            .replaceAll('.000', '') !=
        v)
      throw FormatException();
    return value;
  }

  final title = fields['SUMMARY'] ?? '', uid = fields['UID'] ?? '';
  final start = instant(fields['DTSTART']);
  final length = instant(fields['DTEND']).difference(start).inMinutes;
  if (title.isEmpty ||
      title.length > 120 ||
      uid.isEmpty ||
      uid.length > 512 ||
      length < 5 ||
      length > 720 ||
      fields['STATUS'] == 'CANCELLED')
    throw FormatException();
  final day = TZDateTime.from(start, zone);
  return {
    'uid': uid,
    'id': 'ical:$uid',
    'title': title,
    'note': '',
    'mode': 1,
    'zone': zone.name,
    'minutes': day.hour * 60 + day.minute,
    'instant': start.millisecondsSinceEpoch,
    'date': iso(day),
    'length': length,
    'repeat': 0,
    'interval': 1,
    'done': [],
    'skip': [],
    'alert': false,
  };
}

/// A proximity hint, not a jurisdiction, timetable or prayer method.
(String, int)? nearestCity(double latitude, double longitude) {
  if (!latitude.isFinite ||
      !longitude.isFinite ||
      latitude.abs() > 90 ||
      longitude.abs() > 180)
    return null;
  const r = pi / 180;
  double best = 75;
  String? choice;
  for (final city in cities.entries) {
    final point = city.value;
    final q =
        pow(sin((latitude - point.$2) * r / 2), 2) +
        cos(latitude * r) *
            cos(point.$2 * r) *
            pow(sin((longitude - point.$3) * r / 2), 2);
    final km = 12742 * asin(sqrt(q.clamp(0, 1)));
    if (km < best) {
      best = km;
      choice = city.key;
    }
  }
  return choice == null ? null : (choice, best.round());
}

/// Explicit allowlist. Never serialize profile, imported UID, keys, device state
/// or authorization metadata into a human-readable export.
Data exportScope(
  Data state, {
  required bool tasks,
  required bool lists,
  required bool details,
}) {
  if (state['age'] != 'adult' || state['kid'] != null || (!tasks && !lists))
    throw StateError('scope');
  return {
    'schema': 2,
    if (tasks)
      'tasks': [
        for (final t in state['tasks'])
          {
            'title': t['title'],
            if (details)
              for (final field in [
                'date',
                'note',
                'mode',
                'minutes',
                'length',
                'category',
                'kind',
                'repeat',
                'interval',
                'days',
                'count',
                'until',
                'done',
                'skip',
                'alert',
                'from',
                'to',
                'instant',
                'zone',
                'late',
                'offset',
                'anchor',
              ])
                if (t.containsKey(field) &&
                    (!['anchor', 'offset'].contains(field) || t['mode'] == 2))
                  field: t[field],
          },
      ],
    if (lists)
      'lists': [
        for (final list in state['lists'])
          {
            'name': list['name'],
            'items': [
              for (final item in list['items'])
                {'title': item['title'], 'done': item['done']},
            ],
          },
      ],
  };
}

/// A trip changes the active wall clock, never the UTC instant of an appointment.
/// Only the original reviewed file is retained. Revalidate on returning home.
void startTrip(Data state, String destination, DateTime at, Duration duration) {
  final home = state['city'];
  if (!cities.containsKey(home) ||
      !cities.containsKey(destination) ||
      home == destination ||
      state['trip'] != null ||
      duration.inMinutes <= 0 ||
      state['kid'] != null)
    throw StateError('Invalid trip');
  state['trip'] = {
    'home': home,
    'end': at.add(duration).millisecondsSinceEpoch,
    for (final k in ['adjust', 'raw', 'channels', 'alerts'])
      if (state[k] != null) k: state[k],
  };
  state['city'] = destination;
  for (final k in ['table', 'raw', 'channels', 'adjust', 'busy']) {
    state.remove(k);
  }
  state['alerts'] = [];
}

void returnHome(Data state) {
  final Data trip = state.remove('trip');
  state['city'] = trip['home'];
  for (final key in ['adjust', 'raw', 'table', 'channels', 'busy']) {
    state.remove(key);
  }
  state['alerts'] = [];
  if (trip['adjust'] != null) state['adjust'] = trip['adjust'];
  if (trip['raw'] != null) {
    try {
      final table = reviewed(trip['raw'], trip['home']);
      state['table'] = table;
      state['raw'] = trip['raw'];
      state['alerts'] = trip['alerts'] ?? [];
      if (trip['channels'] != null) state['channels'] = trip['channels'];
    } catch (_) {
      state.remove('table');
    }
  }
}

/// Widely observed Islamic days as (Hijri month, day, name). Names are
/// proper nouns; dates use the tabular civil estimate and must always be
/// Universal major Hijri calendar dates anchored to consensus dates;
/// always shown with the estimate label unless a local sighting authority
/// is recorded (local moon sighting may differ ±1-2). Laylat al-Qadr is
/// never pinpointed.
const islamicDays = <(int, int, String)>[
  (1, 1, 'Islamic New Year'),
  (9, 1, 'Ramadan begins'),
  (10, 1, 'Eid al-Fitr'),
  (12, 9, 'Day of Arafah'),
  (12, 10, 'Eid al-Adha'),
];

/// Opt-in dates observed differently across Sunni, Shia, and regional
/// traditions. Disabled by default; never displays a blended sectarian label.
const traditionIslamicDays = <(int, int, String, String)>[
  (
    1,
    10,
    '10 Muharram (Ashura)',
    'Observance & meaning vary across traditions',
  ),
  (3, 12, "12 Rabi' al-Awwal", 'Commemorated as Mawlid in many regions'),
  (7, 27, '27 Rajab', 'Al-Isra wal-Miraj in many regional calendars'),
  (8, 15, "15 Sha'ban", 'Mid-Sha\'ban observance in regional calendars'),
];

/// Region-aware initial Hijri day offset relative to tabular computation:
/// South Asian lunar committees often fall 1 day after Gulf tabular calendars.
int defaultHijriOffsetForCity(String? city) {
  if (city == null) return 0;
  final c = city.toLowerCase();
  const southAsia = {
    'ahmedabad',
    'delhi',
    'mumbai',
    'hyderabad',
    'bangalore',
    'chennai',
    'kolkata',
    'lucknow',
    'karachi',
    'lahore',
    'islamabad',
    'dhaka',
  };
  return southAsia.contains(c) ? -1 : 0;
}

/// Next occurrences of [islamicDays] (plus [traditionIslamicDays] when opted in)
/// on/after [from], soonest first. [adjust] is the user's Hijri day offset (-2..+2).
List<(String, DateTime, int)> upcomingIslamicDays(
  DateTime from, {
  int adjust = 0,
  int count = 5,
  bool includeTraditionDates = false,
}) {
  final start = civil(from);
  final found = <(String, DateTime, int)>[];
  final seen = <String>{};
  final entries = <(int, int, String)>[
    ...islamicDays,
    if (includeTraditionDates)
      for (final t in traditionIslamicDays) (t.$1, t.$2, t.$3),
  ];
  for (var i = 0; i <= 400 && found.length < count; i++) {
    final day = start.add(Duration(days: i));
    final h = hijri(day.add(Duration(days: adjust)));
    for (final e in entries) {
      if (h.$2 == e.$1 && h.$3 == e.$2 && seen.add(e.$3)) {
        found.add((e.$3, day, i));
      }
    }
  }
  return found;
}

/// Shame-free prayer streak: consecutive days ending today (or yesterday,
/// so an incomplete today never breaks it) with all five prayers marked.
/// [log] maps ISO date -> bitmask of the five prayers.
int prayerStreak(Map<String, dynamic> log, DateTime today) {
  bool full(DateTime d) => ((log[iso(d)] as int?) ?? 0) & 31 == 31;
  var day = civil(today);
  if (!full(day)) day = day.subtract(const Duration(days: 1));
  var streak = 0;
  while (full(day)) {
    streak++;
    day = day.subtract(const Duration(days: 1));
  }
  return streak;
}

/// Days present this month (any prayer marked) — frequency, not pressure.
int prayerDaysPresent(Map<String, dynamic> log, DateTime today) {
  final prefix = iso(today).substring(0, 7);
  return log.entries
      .where((e) => e.key.startsWith(prefix) && ((e.value as int?) ?? 0) != 0)
      .length;
}

const dayModeOptions = <(String, String)>[
  ('normal', 'Normal'),
  ('office', 'Office'),
  ('wfh', 'WFH'),
  ('university', 'University'),
  ('exam', 'Exam'),
  ('busy', 'Busy'),
  ('rest', 'Rest'),
  ('night', 'Night shift'),
  ('travel', 'Travel'),
  ('friday', 'Friday'),
  ('ramadan', 'Ramadan'),
  ('recovery', 'Recovery'),
];

class PrayerConflict {
  const PrayerConflict({
    required this.entry,
    required this.prayerName,
    required this.prayerAt,
    required this.suggestedStart,
  });

  final Entry entry;
  final String prayerName;
  final TZDateTime prayerAt;
  final TZDateTime? suggestedStart;
}

/// Finds fixed tasks on [day] that overlap any trusted `[prayer, prayer + 15m]`
/// window, proposing an alternative start strictly inside a clear inter-prayer window.
List<PrayerConflict> findPrayerConflicts(
  Agenda agenda,
  List<Entry> dayEntries,
  DateTime day, {
  DateTime? after,
}) {
  final prayerTimes = <(String, TZDateTime)>[
    for (final p in prayers)
      if (agenda.prayer(p, day) != null) (p, agenda.prayer(p, day)!),
  ];
  if (prayerTimes.isEmpty) return const [];

  bool fitsSafely(TZDateTime candidate, int lengthMinutes) {
    if (after != null && candidate.isBefore(after)) return false;
    for (final (_, pAt) in prayerTimes) {
      if (overlap(candidate, lengthMinutes, pAt, 15)) return false;
    }
    for (final other in dayEntries) {
      if (!other.done &&
          other.time != null &&
          overlap(candidate, lengthMinutes, other.time!, other.length)) {
        return false;
      }
    }
    return true;
  }

  final out = <PrayerConflict>[];
  for (final e in dayEntries) {
    if (e.done || e.task['mode'] != 1 || e.time == null) continue;
    for (final (pName, pAt) in prayerTimes) {
      if (!overlap(e.time!, e.length, pAt, 15)) continue;
      TZDateTime? alt;
      // Search candidate offsets after the conflicted prayer inside today.
      for (var step = 20; step <= 720; step += 15) {
        final cand = pAt.add(Duration(minutes: step));
        if (civil(cand) != civil(day)) break;
        if (fitsSafely(cand, e.length)) {
          alt = cand;
          break;
        }
      }
      out.add(
        PrayerConflict(
          entry: e,
          prayerName: pName,
          prayerAt: pAt,
          suggestedStart: alt,
        ),
      );
      break;
    }
  }
  return out;
}
