import 'package:timezone/timezone.dart';

import 'domain.dart';

/// User-maintained on-device configuration for a local masjid's jamaat times,
/// multiple Friday (Jumu'ah) congregations, and backwards leave-by planning.
/// Kept explicitly separate from calculated times so UI never blends them.
class MasjidConfig {
  const MasjidConfig({
    this.name = '',
    this.jamaatMinutes = const {},
    this.jumuahMinutes = const [],
    this.selectedJumuahIndex = 0,
    this.commuteMinutes = 10,
    this.prepMinutes = 10,
    this.updatedAtIso,
  });

  final String name;
  final Map<String, int> jamaatMinutes;
  final List<int> jumuahMinutes;
  final int selectedJumuahIndex;
  final int commuteMinutes;
  final int prepMinutes;
  final String? updatedAtIso;

  bool get hasAnyJamaat => jamaatMinutes.isNotEmpty || jumuahMinutes.isNotEmpty;

  factory MasjidConfig.fromState(Data state) {
    final raw = state['masjid'];
    if (raw is! Map) return const MasjidConfig();
    final map = <String, int>{};
    final rawJ = raw['jamaat'];
    if (rawJ is Map) {
      for (final p in prayers) {
        final v = rawJ[p];
        if (v is int && v >= 0 && v < 1440) {
          map[p] = v;
        }
      }
    }
    final jumuah = <int>[
      for (final v in (raw['jumuah'] as List? ?? const []))
        if (v is int && v >= 0 && v < 1440) v,
    ]..sort();
    final idx = ((raw['jumuahIndex'] as int?) ?? 0).clamp(
      0,
      jumuah.isEmpty ? 0 : jumuah.length - 1,
    );
    return MasjidConfig(
      name: (raw['name'] as String? ?? '').trim(),
      jamaatMinutes: map,
      jumuahMinutes: jumuah,
      selectedJumuahIndex: idx,
      commuteMinutes: ((raw['commute'] as int?) ?? 10).clamp(0, 180),
      prepMinutes: ((raw['prep'] as int?) ?? 10).clamp(0, 120),
      updatedAtIso: raw['updatedAt'] as String?,
    );
  }

  Map<String, dynamic> toMap() => {
    'name': name,
    'jamaat': jamaatMinutes,
    'jumuah': jumuahMinutes,
    'jumuahIndex': selectedJumuahIndex,
    'commute': commuteMinutes,
    'prep': prepMinutes,
    if (updatedAtIso != null) 'updatedAt': updatedAtIso,
  };
}

class LeaveByPlan {
  const LeaveByPlan({
    required this.prayer,
    required this.jamaat,
    required this.leaveBy,
    required this.prepStart,
    required this.isUserMasjid,
  });

  final String prayer;
  final TZDateTime jamaat;
  final TZDateTime leaveBy;
  final TZDateTime prepStart;
  final bool isUserMasjid;
}

/// Resolves jamaat time for [prayer] on [day]. Returns `(time, isUserMasjid)`.
/// Uses `Your masjid` manual/Jumu'ah times first, falling back to any imported
/// `mosque$prayer` entry in the timetable.
(TZDateTime?, bool) resolveJamaat(
  Agenda agenda,
  Data state,
  String prayer,
  DateTime day,
) {
  final cfg = MasjidConfig.fromState(state);
  if (prayer == 'Dhuhr' &&
      day.weekday == DateTime.friday &&
      cfg.jumuahMinutes.isNotEmpty) {
    final idx = cfg.selectedJumuahIndex.clamp(0, cfg.jumuahMinutes.length - 1);
    return (wall(agenda.zone, day, cfg.jumuahMinutes[idx]), true);
  }
  final manual = cfg.jamaatMinutes[prayer];
  if (manual != null) {
    return (wall(agenda.zone, day, manual), true);
  }
  final fromTable = agenda.prayer('mosque$prayer', day);
  return (fromTable, false);
}

/// Computes backwards leave-by and prep-start instants across DST boundaries
/// using timezone-aware subtraction.
LeaveByPlan? computeLeaveByForPrayer(
  Agenda agenda,
  Data state,
  String prayer,
  DateTime day,
) {
  final (jamaat, isUserMasjid) = resolveJamaat(agenda, state, prayer, day);
  if (jamaat == null) return null;
  final cfg = MasjidConfig.fromState(state);
  final leaveBy = jamaat.subtract(Duration(minutes: cfg.commuteMinutes));
  final prepStart = leaveBy.subtract(Duration(minutes: cfg.prepMinutes));
  return LeaveByPlan(
    prayer: prayer,
    jamaat: jamaat,
    leaveBy: leaveBy,
    prepStart: prepStart,
    isUserMasjid: isUserMasjid,
  );
}

/// Formats minutes `0..1439` as `HH:MM`.
String formatMinutes24(int minutes) {
  final clamped = minutes.clamp(0, 1439);
  final h = (clamped ~/ 60).toString().padLeft(2, '0');
  final m = (clamped % 60).toString().padLeft(2, '0');
  return '$h:$m';
}

/// Parses `HH:MM` (or `H:MM`) into minutes `0..1439`, or returns `null`.
int? parseMinutes24(String raw) {
  final match = RegExp(r'^(\d{1,2}):(\d{2})$').firstMatch(raw.trim());
  if (match == null) return null;
  final h = int.tryParse(match.group(1)!);
  final m = int.tryParse(match.group(2)!);
  if (h == null || m == null || h < 0 || h > 23 || m < 0 || m > 59) return null;
  return h * 60 + m;
}

/// Parses unstructured timetable text (for instance pasted OCR from a masjid
/// noticeboard photo) into a candidate jamaat map that MUST be shown on a
/// confirmation screen and NEVER auto-saved without explicit user approval.
Map<String, int> extractJamaatDraft(String rawText) {
  final found = <String, int>{};
  final lower = rawText.toLowerCase();
  final patterns = <String, RegExp>{
    'Fajr': RegExp(r'fajr[^0-9]{0,16}(\d{1,2}:\d{2})'),
    'Dhuhr': RegExp(r'(?:dhuhr|zuhr|zohr)[^0-9]{0,16}(\d{1,2}:\d{2})'),
    'Asr': RegExp(r'asr[^0-9]{0,16}(\d{1,2}:\d{2})'),
    'Maghrib': RegExp(r'maghrib[^0-9]{0,16}(\d{1,2}:\d{2})'),
    'Isha': RegExp(r'isha[^0-9]{0,16}(\d{1,2}:\d{2})'),
  };
  for (final entry in patterns.entries) {
    final m = entry.value.firstMatch(lower);
    if (m != null) {
      final mins = parseMinutes24(m.group(1)!);
      if (mins != null) found[entry.key] = mins;
    }
  }
  return found;
}
