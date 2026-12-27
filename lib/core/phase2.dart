import 'package:timezone/timezone.dart' as tz;

import 'domain.dart';

/// Phase 2 pure domain helpers for Ramadan, Shawwal post-Eid bridge, Friday
/// experience, shame-free Qur'an planning, private fasting/sadaqah ledgers,
/// feeling check-ins, and offline global search (`P2-01`..`P2-06`).

// ---------------------------------------------------------------------------
// P2-01 & P2-02: Ramadan mode, Khatm recalculation & Shawwal post-Eid bridge
// ---------------------------------------------------------------------------

/// Checks whether calendar month (or days within 3 days before 1 Ramadan)
/// qualifies for an opt-in Ramadan auto-suggest banner without forcing switch.
bool shouldSuggestRamadan(Data state, DateTime todayUtc) {
  if (state['ramadan'] == true || state['ramadanPromptDismissed'] == true) {
    return false;
  }
  final adjust = (state['adjust'] as int?) ?? 0;
  final shifted = todayUtc.add(Duration(days: adjust));
  final h = hijri(shifted);
  if (h.$2 == 9) return true;
  if (h.$2 == 8 && h.$3 >= 27) return true;
  return false;
}

/// Checks whether today is on or right after Eid al-Fitr (1–12 Shawwal) to
/// show the gentle Post-Eid Shawwal Bridge + keep-one-anchor chooser (P2-02).
bool isShawwalBridgeWindow(Data state, DateTime todayUtc) {
  final adjust = (state['adjust'] as int?) ?? 0;
  final h = hijri(todayUtc.add(Duration(days: adjust)));
  return h.$2 == 10 && h.$3 >= 1 && h.$3 <= 12;
}

class KhatmPlanPace {
  const KhatmPlanPace({
    required this.juzCompleted,
    required this.juzRemaining,
    required this.daysRemaining,
    required this.pagesPerDay,
  });

  final int juzCompleted;
  final int juzRemaining;
  final int daysRemaining;
  final int pagesPerDay;
}

/// Shame-free flexible Khatm pace helper: recalculates from remaining Juz and
/// remaining days without any penalty or overdue debt counters.
KhatmPlanPace computeKhatmPace(Data state, DateTime todayUtc) {
  final juzMask = (state['khatmMask'] as int?) ?? 0;
  var done = 0;
  for (var i = 0; i < 30; i++) {
    if ((juzMask & (1 << i)) != 0) done++;
  }
  final remainingJuz = (30 - done).clamp(0, 30);
  final adjust = (state['adjust'] as int?) ?? 0;
  final h = hijri(todayUtc.add(Duration(days: adjust)));
  final daysLeft = h.$2 == 9 ? (30 - h.$3 + 1).clamp(1, 30) : 30;
  final totalPagesLeft = remainingJuz * 20;
  final pagesPerDay = remainingJuz == 0
      ? 0
      : (totalPagesLeft / daysLeft).ceil();
  return KhatmPlanPace(
    juzCompleted: done,
    juzRemaining: remainingJuz,
    daysRemaining: daysLeft,
    pagesPerDay: pagesPerDay,
  );
}

/// Odd nights 21, 23, 25, 27, 29 presented equally — never pinpoints
/// Laylat al-Qadr to a single night (§7.8).
const lastTenNightsOdd = <int>[21, 23, 25, 27, 29];

/// Shawwal post-Eid single-anchor choices (P2-02).
const shawwalAnchors = <(String, String)>[
  ('daily_ayah', 'One reflective Qur’an Ayah per day'),
  ('shawwal_six', 'Track 6 voluntary Shawwal fasts gently'),
  ('morning_adhkar', 'Short Morning Adhkar (3 duas)'),
  ('fajr_bedtime', 'Keep backwards bedtime from Fajr'),
];

// ---------------------------------------------------------------------------
// P2-03: Friday Jumu'ah experience checklist
// ---------------------------------------------------------------------------

const fridayChecklistItems = <(String, String)>[
  ('ghusl', 'Ghusl & clean attire before Jumu’ah'),
  ('kahf', 'Read or listen to Surah Al-Kahf'),
  ('early', 'Leave by masjid target time cleanly'),
  ('salawat', 'Send abundant Salawat & afternoon Dua'),
];

// ---------------------------------------------------------------------------
// P2-04: Flexible Qur'an plan + Feeling check-in + Parents/commitments lite
// ---------------------------------------------------------------------------

class QuranPlanProgress {
  const QuranPlanProgress({
    required this.totalPages,
    required this.pagesRead,
    required this.targetDays,
    required this.daysLeft,
    required this.dailyTargetPages,
  });

  final int totalPages;
  final int pagesRead;
  final int targetDays;
  final int daysLeft;
  final int dailyTargetPages;
}

/// Recalculates a 604-page (or custom target) Qur'an reading plan peacefully.
/// Missed days simply redistribute cleanly over remaining days (no debt).
QuranPlanProgress recalculateQuranPlan(Data state, DateTime nowUtc) {
  final plan = (state['quranPlan'] as Map?) ?? const {};
  final total = ((plan['totalPages'] as int?) ?? 604).clamp(10, 604);
  final targetDays = ((plan['targetDays'] as int?) ?? 30).clamp(1, 365);
  final startIso = plan['startIso'] as String? ?? iso(nowUtc);
  final pagesRead = ((state['mushafPage'] as int?) ?? 1).clamp(1, total);

  DateTime startDate;
  try {
    startDate = date(startIso);
  } catch (_) {
    startDate = civil(nowUtc);
  }
  final elapsed = civil(
    nowUtc,
  ).difference(startDate).inDays.clamp(0, targetDays);
  final leftDays = (targetDays - elapsed).clamp(1, targetDays);
  final remaining = (total - pagesRead).clamp(0, total);
  final daily = remaining == 0 ? 0 : (remaining / leftDays).ceil();

  return QuranPlanProgress(
    totalPages: total,
    pagesRead: pagesRead,
    targetDays: targetDays,
    daysLeft: leftDays,
    dailyTargetPages: daily,
  );
}

class FeelingSupportSuggestion {
  const FeelingSupportSuggestion({
    required this.feelingKey,
    required this.label,
    required this.gentleNote,
    required this.recommendedRoute,
    required this.recommendedActionLabel,
  });

  final String feelingKey;
  final String label;
  final String gentleNote;
  final String recommendedRoute;
  final String recommendedActionLabel;
}

/// Calm, non-diagnostic feeling check-in suggestions linking to sourced texts.
const feelingSupportOptions = <FeelingSupportSuggestion>[
  FeelingSupportSuggestion(
    feelingKey: 'peaceful',
    label: 'Peaceful / Grateful',
    gentleNote: 'Carry gratitude gently — read one Ayah or short remembrance.',
    recommendedRoute: '/tools/adhkar/27',
    recommendedActionLabel: 'Open Gratitude & Morning Adhkar',
  ),
  FeelingSupportSuggestion(
    feelingKey: 'anxious',
    label: 'Anxious / Restless',
    gentleNote:
        'Pause cleanly without pressure. Verified duas for ease are offline.',
    recommendedRoute: '/tools/adhkar/27',
    recommendedActionLabel: 'Open Calming Adhkar',
  ),
  FeelingSupportSuggestion(
    feelingKey: 'tired',
    label: 'Low energy / Heavy',
    gentleNote:
        'Switch to Rest or Recovery mode anytime — your tasks stay safe.',
    recommendedRoute: '/today/adapt',
    recommendedActionLabel: 'Switch to Rest / Gentle Day',
  ),
  FeelingSupportSuggestion(
    feelingKey: 'seeking',
    label: 'Need clarity / guidance',
    gentleNote: 'Explore Istikhara & decision guidance cleanly offline.',
    recommendedRoute: '/tools/adhkar/26',
    recommendedActionLabel: 'Open Guidance (Istikhara)',
  ),
];

const gratitudePrompts = <String>[
  'One quiet blessing I noticed since Fajr today',
  'Someone who eased my day whom I can remember in Dua',
  'A small honest step I took without chasing perfection',
];

const parentConnectionTemplates = <String>[
  'Call Ammi / Abba for 5 calm minutes',
  'Check on an elderly relative or neighbor',
  'Make Dua for parents and family offline',
];

// ---------------------------------------------------------------------------
// P2-05: Private fasting & Sadaqah record (ZERO payment collection paths)
// ---------------------------------------------------------------------------

class FastEntry {
  const FastEntry({required this.dateIso, required this.kind, this.note = ''});
  final String dateIso;
  final String kind; // 'ramadan' | 'shawwal' | 'voluntary' | 'qada' | 'excused'
  final String note;

  Map<String, dynamic> toMap() => {
    'date': dateIso,
    'kind': kind,
    if (note.isNotEmpty) 'note': note,
  };
}

class SadaqahRecord {
  const SadaqahRecord({
    required this.dateIso,
    required this.amountNote,
    required this.intention,
  });

  final String dateIso;
  final String amountNote; // private local text/number only, zero payment SDKs
  final String intention;

  Map<String, dynamic> toMap() => {
    'date': dateIso,
    'amountNote': amountNote,
    'intention': intention,
  };
}

/// Offline shopping & prep list templates (`lists()` integration, P2-05).
const offlineListTemplates = <String, List<String>>{
  'Ramadan Suhoor & Iftar prep': [
    'Dates & water',
    'Oats / light Suhoor staples',
    'Fresh fruit & hydration',
  ],
  'Jumu’ah & Eid readiness': [
    'Clean prayer attire prepared',
    'Masjid Leave-by time checked',
    'Zakat al-Fitr reminder settled locally',
  ],
};

// ---------------------------------------------------------------------------
// P2-06: Offline Global Search across tools, tasks, duas, lists, and notes
// ---------------------------------------------------------------------------

class GlobalSearchHit {
  const GlobalSearchHit({
    required this.category,
    required this.title,
    required this.subtitle,
    required this.route,
    required this.isPrivate,
  });

  final String category;
  final String title;
  final String subtitle;
  final String route;
  final bool isPrivate;
}

/// Searches offline app features, planned tasks, private lists, personal duas,
/// and notes without touching network or exposing private text in pushes.
List<GlobalSearchHit> globalOfflineSearch(Data state, String rawQuery) {
  final q = rawQuery.trim().toLowerCase();
  if (q.isEmpty) return const [];
  final hits = <GlobalSearchHit>[];

  const coreTools = <(String, String, String, String)>[
    (
      'Prayer times',
      'Calculated starts, masjid jamaat & Leave-by',
      '/tools/prayer',
      'prayer adhan fajr dhuhr asr maghrib isha leave masjid',
    ),
    (
      'Qibla compass',
      'Offline compass bearing & manual fallback',
      '/tools/qibla',
      'qibla kaaba compass direction',
    ),
    (
      "Qur'an",
      'Offline surahs, IndoPak & Uthmani script, Continue',
      '/tools/quran',
      'quran quran surah ayah mushaf khatm read kahf',
    ),
    (
      'Adhkar & Dua Finder',
      'Morning, evening & trilingual Hisn al-Muslim search',
      '/tools/adhkar',
      'adhkar dua hisn morning evening istikhara travel sleep anxiety exam',
    ),
    (
      'Tasbih',
      'Discreet dhikr counter & saved sessions',
      '/tools/tasbih',
      'tasbih dhikr subhanallah alhamdulillah allahuakbar',
    ),
    (
      'Ramadan mode',
      'Suhoor, Iftar, Khatm, Taraweeh & Last 10 nights',
      '/tools/ramadan',
      'ramadan suhoor iftar sehri taraweeh eid khatm fast',
    ),
    (
      'Hifz revision',
      'Sabaq, Sabqi & Manzil blocks',
      '/tools/hifz',
      'hifz memorize revision sabaq sabqi',
    ),
    (
      'Hijri calendar',
      'Estimated lunar dates & local sightings',
      '/tools/hijri',
      'hijri lunar calendar muharram ramadan eid arafah',
    ),
    (
      'Adhan reliability',
      'Alarms, channels & battery diagnostics',
      '/tools/reliability',
      'adhan notification alarm battery reliable reliability',
    ),
    (
      'Zakat calculator',
      'Private local wealth & nisab estimation',
      '/tools/zakat',
      'zakat nisab charity sadaqah calculator',
    ),
    (
      'Lists & prep',
      'Private checklists & Ramadan templates',
      '/plan/lists',
      'list checklist shopping ramadan eid',
    ),
    (
      'Focus timer',
      'Prayer-window aware focus sessions',
      '/plan/focus',
      'focus timer study work pomodoro',
    ),
  ];

  for (final (title, sub, route, keys) in coreTools) {
    if (title.toLowerCase().contains(q) ||
        sub.toLowerCase().contains(q) ||
        keys.contains(q)) {
      hits.add(
        GlobalSearchHit(
          category: 'Tool',
          title: title,
          subtitle: sub,
          route: route,
          isPrivate: false,
        ),
      );
    }
  }

  for (final raw in (state['tasks'] as List?) ?? const []) {
    if (raw is! Map) continue;
    final t = (raw['title'] as String?) ?? '';
    if (t.toLowerCase().contains(q)) {
      hits.add(
        GlobalSearchHit(
          category: 'Task',
          title: t,
          subtitle: (raw['date'] as String?) ?? 'Planned task',
          route: '/plan/day',
          isPrivate: true,
        ),
      );
    }
  }

  for (final raw in (state['personalDuas'] as List?) ?? const []) {
    if (raw is! Map) continue;
    final t = (raw['title'] as String?) ?? '';
    final n = (raw['note'] as String?) ?? '';
    if (t.toLowerCase().contains(q) || n.toLowerCase().contains(q)) {
      hits.add(
        GlobalSearchHit(
          category: 'Personal Dua',
          title: t,
          subtitle: (raw['folder'] as String?) ?? 'Personal',
          route: '/tools/adhkar',
          isPrivate: true,
        ),
      );
    }
  }

  for (final raw in (state['lists'] as List?) ?? const []) {
    if (raw is! Map) continue;
    final t = (raw['title'] as String?) ?? '';
    if (t.toLowerCase().contains(q)) {
      hits.add(
        GlobalSearchHit(
          category: 'List',
          title: t,
          subtitle: 'Private checklist',
          route: '/plan/lists',
          isPrivate: true,
        ),
      );
    }
  }

  final notes = (state['quranNotes'] as Map?) ?? const {};
  for (final entry in notes.entries) {
    final val = entry.value?.toString() ?? '';
    if (val.toLowerCase().contains(q)) {
      hits.add(
        GlobalSearchHit(
          category: 'Ayah note',
          title: 'Surah:Ayah ${entry.key}',
          subtitle: val.length > 60 ? '${val.substring(0, 57)}...' : val,
          route: '/tools/quran',
          isPrivate: true,
        ),
      );
    }
  }

  return hits;
}

/// Computes live countdown text from [nowUtc] to target [TZDateTime] if valid.
String formatPrayerGap(tz.TZDateTime nowLocal, tz.TZDateTime target) {
  final mins = target.difference(nowLocal).inMinutes;
  if (mins <= 0) return 'Now';
  if (mins < 60) return '${mins}m left';
  return '${mins ~/ 60}h ${mins % 60}m left';
}
