import 'package:timezone/timezone.dart' as tz;

import 'domain.dart';
import 'masjid.dart';

/// Offline-generated share card payload formatted for messaging / system share
/// sheets without network access or contact scraping (§8, P1-15).
class OfflineShareCard {
  final String title;
  final String cityLine;
  final String methodSource;
  final List<String> lines;
  final String footer;

  const OfflineShareCard({
    required this.title,
    required this.cityLine,
    required this.methodSource,
    required this.lines,
    required this.footer,
  });

  String toShareText() => [
    title,
    cityLine,
    ...lines,
    methodSource,
    footer,
  ].where((s) => s.trim().isNotEmpty).join('\n');
}

String _fmtMin(tz.TZDateTime dt) =>
    '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';

/// Checks that [state['table']] belongs to [state['city']] so a stale city
/// timetable is never accidentally shared under a newly selected city name.
bool tableMatchesSelectedCity(Data state) {
  final city = (state['city'] as String?)?.trim();
  final table = state['table'] as Map?;
  if (city == null || city.isEmpty || table == null) return false;
  final tableCity = (table['city'] as String?)?.trim();
  if (tableCity == null || tableCity.isEmpty) return true;
  return tableCity.toLowerCase() == city.toLowerCase();
}

String _resolveMethodLabel(Data state) {
  final table = state['table'] as Map?;
  final method = table?['method'] as String?;
  final source = table?['source'] as String?;
  if (source != null && source.isNotEmpty) {
    return method != null ? '$source · $method' : source;
  }
  return method != null ? 'Offline estimate ($method)' : 'Offline estimate';
}

/// Generates a single-day Sehri & Iftar card stamped with city & method/source.
/// Returns `null` if city/table mismatch or prayer times are missing.
OfflineShareCard? buildSehriIftarCard(
  Agenda agenda,
  Data state,
  DateTime day, {
  required String suhoorLabel,
  required String iftarLabel,
}) {
  if (!tableMatchesSelectedCity(state)) return null;
  final suhoor = agenda.prayer('Suhoor', day);
  final iftar = agenda.prayer('Iftar', day);
  if (suhoor == null || iftar == null || !suhoor.isBefore(iftar)) return null;
  final city = state['city'] as String;
  final h = hijri(day.add(Duration(days: agenda.dateAdjustment(day))));
  return OfflineShareCard(
    title: 'Sehri & Iftar · ${iso(day)} (${h.$3}/${h.$2}/${h.$1} AH)',
    cityLine: '$city (${agenda.zone.name})',
    methodSource: 'Method: ${_resolveMethodLabel(state)}',
    lines: [
      '$suhoorLabel: ${_fmtMin(suhoor)}',
      '$iftarLabel: ${_fmtMin(iftar)}',
    ],
    footer: 'My Muslim Life — verify final sighting with your local masjid.',
  );
}

/// Generates a multi-day Ramadan / fasting timetable card stamped with city & method.
OfflineShareCard? buildRamadanTimetableCard(
  Agenda agenda,
  Data state,
  DateTime startDay, {
  int days = 7,
  String suhoorLabel = 'Suhoor',
  String iftarLabel = 'Iftar',
}) {
  if (!tableMatchesSelectedCity(state)) return null;
  final lines = <String>[];
  final origin = civil(startDay);
  for (var i = 0; i < days; i++) {
    final d = origin.add(Duration(days: i));
    final s = agenda.prayer('Suhoor', d);
    final f = agenda.prayer('Iftar', d);
    if (s == null || f == null) continue;
    lines.add(
      '${iso(d)} · $suhoorLabel ${_fmtMin(s)} · $iftarLabel ${_fmtMin(f)}',
    );
  }
  if (lines.isEmpty) return null;
  final city = state['city'] as String;
  return OfflineShareCard(
    title: '${days}-Day Fasting Timetable',
    cityLine: '$city (${agenda.zone.name})',
    methodSource: 'Method: ${_resolveMethodLabel(state)}',
    lines: lines,
    footer: 'My Muslim Life · Verify local moon sighting & masjid times.',
  );
}

/// Generates an offline card showcasing the "Leave-by + Start Again" calm loop.
OfflineShareCard? buildLeaveByCard(
  Agenda agenda,
  Data state,
  DateTime nowUtc, {
  MasjidConfig? masjid,
}) {
  if (!tableMatchesSelectedCity(state)) return null;
  final local = tz.TZDateTime.fromMillisecondsSinceEpoch(
    agenda.zone,
    nowUtc.millisecondsSinceEpoch,
  );
  final day = civil(local);
  final lines = <String>[];
  final cfg = masjid ?? MasjidConfig.fromState(state);
  for (final p in prayers) {
    final start = agenda.prayer(p, day);
    if (start == null || start.isBefore(local)) continue;
    final leavePlan = cfg.hasAnyJamaat
        ? computeLeaveByForPrayer(agenda, state, p, day)
        : null;
    lines.add('Next prayer: $p at ${_fmtMin(start)}');
    if (leavePlan != null) {
      lines.add(
        'Masjid Jamaat (${cfg.name.isEmpty ? "Local masjid" : cfg.name}): ${_fmtMin(leavePlan.jamaat)}',
      );
      lines.add(
        'Leave home by ${_fmtMin(leavePlan.leaveBy)} (commute ${cfg.commuteMinutes}m · prep ${cfg.prepMinutes}m)',
      );
    }
    break;
  }
  if (lines.isEmpty) return null;
  final daysPresent = prayerDaysPresent(
    (state['prayerLog'] as Map?)?.cast<String, dynamic>() ?? const {},
    day,
  );
  lines.add(
    daysPresent > 0
        ? '$daysPresent active prayer days this week · Return gently anytime'
        : 'Start Again anytime — calm reset, zero missed-day counters',
  );
  return OfflineShareCard(
    title: 'Leave-by & Calm Rhythm',
    cityLine: '${state['city']} (${agenda.zone.name})',
    methodSource: 'Method: ${_resolveMethodLabel(state)}',
    lines: lines,
    footer: 'My Muslim Life — Worship free forever',
  );
}

/// Formats a sourced dua share card verbatim with source attribution (§7.8).
OfflineShareCard buildSourcedDuaCard({
  required String title,
  required String arabic,
  required String translation,
  required String reference,
}) => OfflineShareCard(
  title: title,
  cityLine: '',
  methodSource: 'Source: $reference',
  lines: [arabic, translation],
  footer: 'Shared from My Muslim Life (sourced text only)',
);
