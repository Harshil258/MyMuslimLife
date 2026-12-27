import 'package:flutter/services.dart';
import 'package:timezone/timezone.dart' as tz;

import 'domain.dart';
import 'store.dart';

/// Pure presentation snapshot synchronized to the Android home/lock widget.
class WidgetSnapshot {
  final String nextPrayerName;
  final String nextPrayerTime;
  final String countdown;
  final String cityLabel;
  final String adhkarLabel;
  final String adhkarRoute;
  final String quranLabel;
  final String quranRoute;
  final bool showDate;

  const WidgetSnapshot({
    required this.nextPrayerName,
    required this.nextPrayerTime,
    required this.countdown,
    required this.cityLabel,
    required this.adhkarLabel,
    required this.adhkarRoute,
    required this.quranLabel,
    required this.quranRoute,
    required this.showDate,
  });

  Map<String, dynamic> toMap() => {
    'nextPrayer': '$nextPrayerName · $nextPrayerTime',
    'countdown': countdown,
    'cityLabel': cityLabel,
    'adhkarLabel': adhkarLabel,
    'adhkarRoute': adhkarRoute,
    'quranLabel': quranLabel,
    'quranRoute': quranRoute,
    'showDate': showDate,
  };
}

String _hhmm(int minutes) =>
    '${(minutes ~/ 60).toString().padLeft(2, '0')}:${(minutes % 60).toString().padLeft(2, '0')}';

String _formatCountdown(int deltaMinutes) {
  if (deltaMinutes <= 0) return 'Now';
  if (deltaMinutes < 60) return 'in ${deltaMinutes}m';
  final h = deltaMinutes ~/ 60;
  final m = deltaMinutes % 60;
  return m == 0 ? 'in ${h}h' : 'in ${h}h ${m}m';
}

/// Builds a DST-, timezone-, and rollover-safe snapshot for home/lock widgets.
WidgetSnapshot buildWidgetSnapshot(Agenda agenda, Data state, DateTime nowUtc) {
  final local = tz.TZDateTime.fromMillisecondsSinceEpoch(
    agenda.zone,
    nowUtc.millisecondsSinceEpoch,
  );
  final today = civil(local);

  String nextName = 'Prayer';
  String nextTime = '--:--';
  String countdown = 'Set city';

  tz.TZDateTime? picked;
  String? pickedName;
  for (final name in prayers) {
    final p = agenda.prayer(name, today);
    if (p != null && !p.isBefore(local)) {
      picked = p;
      pickedName = name;
      break;
    }
  }

  if (picked == null) {
    final tomorrow = today.add(const Duration(days: 1));
    final fajr = agenda.prayer(prayers[0], tomorrow);
    if (fajr != null) {
      picked = fajr;
      pickedName = prayers[0];
    }
  }

  if (picked != null && pickedName != null) {
    final diffMin = picked.difference(local).inMinutes;
    nextName = pickedName;
    nextTime = _hhmm(picked.hour * 60 + picked.minute);
    countdown = _formatCountdown(diffMin);
  }

  final quranSaved = state['quranLastRead'] as Map?;
  final surah = quranSaved?['surah'] as int?;
  final ayah = quranSaved?['ayah'] as int?;
  final quranRoute = (surah != null && surah >= 1 && surah <= 114)
      ? (ayah != null && ayah >= 1
            ? '/tools/quran/$surah?ayah=$ayah'
            : '/tools/quran/$surah')
      : '/tools/quran';
  final quranLabel = surah != null
      ? "${quranSaved?['name'] ?? 'Surah $surah'}"
      : "Qur'an";

  final morning = local.hour < 15;
  final adhkarRoute = morning ? '/tools/adhkar/0' : '/tools/adhkar/1';
  final adhkarLabel = morning ? 'Morning adhkar' : 'Evening adhkar';

  return WidgetSnapshot(
    nextPrayerName: nextName,
    nextPrayerTime: nextTime,
    countdown: countdown,
    cityLabel: (state['city'] as String?) ?? 'Offline',
    adhkarLabel: adhkarLabel,
    adhkarRoute: adhkarRoute,
    quranLabel: quranLabel,
    quranRoute: quranRoute,
    showDate: state['widgetDate'] == true,
  );
}

/// Validates native widget/notification deep-link targets before navigation.
String? allowedWidgetDeepLink(String? route) {
  if (route == null || route.isEmpty) return null;
  if (route == '/today' ||
      route == '/tools/prayer' ||
      route == '/tools/adhkar' ||
      route == '/tools/adhkar/0' ||
      route == '/tools/adhkar/1' ||
      route == '/tools/quran') {
    return route;
  }
  final surahMatch = RegExp(
    r'^/tools/quran/(\d+)(?:\?ayah=(\d+))?$',
  ).firstMatch(route);
  if (surahMatch != null) {
    final s = int.tryParse(surahMatch.group(1)!);
    final a = surahMatch.group(2) == null
        ? 1
        : int.tryParse(surahMatch.group(2)!);
    if (s != null && s >= 1 && s <= 114 && a != null && a >= 1) return route;
  }
  return null;
}

/// Applies a pending notification action (`mark_done:...` or `postpone:...`)
/// cleanly without deleting tasks or rewriting prayer schedules.
bool applyNotificationAction(
  Data state,
  String action, {
  required Agenda agenda,
  required DateTime nowUtc,
}) {
  if (action.startsWith('mark_done:')) {
    final local = tz.TZDateTime.fromMillisecondsSinceEpoch(
      agenda.zone,
      nowUtc.millisecondsSinceEpoch,
    );
    final today = civil(local);
    var targetIndex = -1;
    for (var i = 0; i < prayers.length; i++) {
      final t = agenda.prayer(prayers[i], today);
      if (t != null && !t.isAfter(local.add(const Duration(minutes: 20)))) {
        targetIndex = i;
      }
    }
    if (targetIndex < 0) return false;
    final log =
        (state['prayerLog'] as Map?)?.cast<String, dynamic>() ??
        <String, dynamic>{};
    final k = iso(today);
    final mask = (log[k] as int?) ?? 0;
    log[k] = mask | (1 << targetIndex);
    state['prayerLog'] = log;
    return true;
  }
  if (action.startsWith('postpone:')) {
    state['lastPostponeEpoch'] = nowUtc.millisecondsSinceEpoch;
    return true;
  }
  return false;
}

/// Pushes current widget snapshot over `life/device` (no-op in headless tests).
Future<bool> syncHomeWidget(
  Agenda agenda,
  Data state,
  DateTime nowUtc, {
  MethodChannel channel = native,
}) async {
  try {
    final snap = buildWidgetSnapshot(agenda, state, nowUtc);
    return await channel.invokeMethod<bool>('syncWidget', snap.toMap()) == true;
  } on MissingPluginException {
    return false;
  } catch (_) {
    return false;
  }
}

/// Reads and clears any pending widget route + notification action queue.
Future<({String? route, List<String> actions})> consumeNativePending({
  MethodChannel channel = native,
}) async {
  try {
    final res = await channel.invokeMethod<Map>('consumePending');
    if (res == null) return (route: null, actions: const <String>[]);
    final route = allowedWidgetDeepLink(res['route'] as String?);
    final actions = ((res['actions'] as List?) ?? const [])
        .whereType<String>()
        .toList();
    return (route: route, actions: actions);
  } on MissingPluginException {
    return (route: null, actions: const <String>[]);
  } catch (_) {
    return (route: null, actions: const <String>[]);
  }
}
