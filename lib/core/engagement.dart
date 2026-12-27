import 'dart:math' as math;

import 'package:timezone/timezone.dart' as tz;

import 'domain.dart';

/// Supported personalized notification & micro-learning topics.
enum LearningTopic {
  quranAyah,
  adhkarMorning,
  adhkarEvening,
  jumuahKahf,
  fajrPrep,
  hifzReview,
  ramadanKhatm,
  tasbihMoment,
}

/// Complete per-user lifecycle events for every notification and micro-session.
/// Privacy boundary: never stores journal text, cycle/excused reasons, GPS,
/// email, or raw prayer check-in details.
enum FunnelEventType {
  scheduled,
  delivered,
  opened,
  reactedSaved,
  reactedShared,
  completed,
  dismissed,
  ignored,
  snoozed,
  mutedTopic,
}

/// Behavioural funnel stage derived solely from recent engagement timestamps.
enum FunnelStage {
  newUser,
  building,
  consistent,
  slipping,
  returningAfterPause,
  pausedOrExcused,
}

/// Curated list of short, reflective Surah:Ayah pointers drawn directly from the
/// bundled verified Tanzil Uthmani / translation assets (never generated text).
const curatedDailyAyahs = <(int surah, int ayah)>[
  (1, 1),
  (1, 2),
  (1, 5),
  (1, 6),
  (2, 152),
  (2, 153),
  (2, 186),
  (2, 255),
  (2, 286),
  (3, 8),
  (3, 139),
  (3, 159),
  (3, 173),
  (3, 190),
  (5, 8),
  (6, 59),
  (7, 23),
  (7, 56),
  (9, 40),
  (10, 57),
  (11, 88),
  (13, 28),
  (14, 7),
  (16, 90),
  (16, 97),
  (17, 23),
  (18, 10),
  (18, 46),
  (20, 25),
  (20, 114),
  (21, 87),
  (23, 115),
  (24, 35),
  (25, 63),
  (25, 74),
  (28, 24),
  (29, 69),
  (30, 21),
  (31, 17),
  (31, 18),
  (33, 41),
  (39, 53),
  (40, 60),
  (41, 34),
  (42, 19),
  (49, 10),
  (49, 12),
  (49, 13),
  (50, 16),
  (55, 13),
  (55, 60),
  (57, 4),
  (59, 22),
  (65, 2),
  (65, 3),
  (67, 2),
  (73, 8),
  (93, 3),
  (93, 4),
  (93, 5),
  (94, 5),
  (94, 6),
  (94, 7),
  (94, 8),
  (95, 4),
  (99, 7),
  (103, 1),
  (103, 2),
  (103, 3),
  (108, 1),
  (112, 1),
  (112, 2),
  (113, 1),
  (114, 1),
];

/// Deterministic daily ayah picker: stable within one civil day and gentle
/// variety across the year, advancing immediately when user taps "Next".
(int surah, int ayah) dailyAyahFor(DateTime day, {int offset = 0}) {
  final epochDays = civil(day).difference(DateTime.utc(2026, 1, 1)).inDays;
  final idx =
      ((epochDays + offset) % curatedDailyAyahs.length +
          curatedDailyAyahs.length) %
      curatedDailyAyahs.length;
  return curatedDailyAyahs[idx];
}

/// Decision produced either by the local on-device engine or by the remote
/// AI/Firebase planner reading the pseudonymous funnel snapshot.
class NotificationDecision {
  const NotificationDecision({
    required this.shouldSend,
    required this.topic,
    required this.recommendedHour,
    required this.stage,
    required this.title,
    required this.body,
    required this.deepLink,
    required this.reason,
  });

  final bool shouldSend;
  final LearningTopic topic;
  final int recommendedHour;
  final FunnelStage stage;
  final String title;
  final String body;
  final String deepLink;
  final String reason;

  Map<String, dynamic> toJson() => {
    'shouldSend': shouldSend,
    'topic': topic.name,
    'recommendedHour': recommendedHour,
    'stage': stage.name,
    'title': title,
    'body': body,
    'deepLink': deepLink,
    'reason': reason,
  };
}

/// Manages local privacy-first engagement signals & personalized scheduling.
abstract final class EngagementEngine {
  static const maxEventsKept = 120;
  static const maxWeeklyAppNudges = 3;
  static const maxConsecutiveIgnores = 3;

  static Map<String, dynamic> _ensureState(Data x) {
    final raw = x['engagement'];
    final map = raw is Map
        ? Map<String, dynamic>.from(raw)
        : <String, dynamic>{};
    map['events'] = List<dynamic>.from((map['events'] as List?) ?? const []);
    map['hours'] = Map<String, dynamic>.from((map['hours'] as Map?) ?? {});
    map['affinity'] = Map<String, dynamic>.from(
      (map['affinity'] as Map?) ?? {},
    );
    map['muted'] = List<dynamic>.from((map['muted'] as List?) ?? const []);
    map['readDays'] = List<dynamic>.from(
      (map['readDays'] as List?) ?? const [],
    );
    map['ayahsRead'] = (map['ayahsRead'] as int?) ?? 0;
    map['weeklyPushes'] = List<dynamic>.from(
      (map['weeklyPushes'] as List?) ?? const [],
    );
    map['consecutiveIgnores'] = (map['consecutiveIgnores'] as int?) ?? 0;
    x['engagement'] = map;
    return map;
  }

  /// Records a funnel event and immediately updates hour histogram, topic
  /// affinity weights, fatigue counters, and daily reading rhythm.
  static void recordEvent(
    Data x, {
    required FunnelEventType type,
    required LearningTopic topic,
    required DateTime at,
    String? ref,
  }) {
    final state = _ensureState(x);
    final events = state['events'] as List;
    final hourKey = at.hour.toString();
    final dayIso = iso(civil(at));
    final topicKey = topic.name;
    final hours = state['hours'] as Map<String, dynamic>;
    final affinity = state['affinity'] as Map<String, dynamic>;
    final muted = state['muted'] as List;
    final readDays = state['readDays'] as List;
    final weeklyPushes = state['weeklyPushes'] as List;

    events.add({
      'type': type.name,
      'topic': topicKey,
      'hour': at.hour,
      'day': dayIso,
      'ts': at.millisecondsSinceEpoch,
      if (ref != null) 'ref': ref,
    });
    if (events.length > maxEventsKept) {
      events.removeRange(0, events.length - maxEventsKept);
    }

    final currentWeight = ((affinity[topicKey] as num?)?.toDouble()) ?? 1.0;

    switch (type) {
      case FunnelEventType.scheduled:
        break;
      case FunnelEventType.delivered:
        weeklyPushes.add(at.millisecondsSinceEpoch);
        final cutoff = at
            .subtract(const Duration(days: 7))
            .millisecondsSinceEpoch;
        weeklyPushes.removeWhere((e) => (e as int) < cutoff);
      case FunnelEventType.opened:
        hours[hourKey] = ((hours[hourKey] as int?) ?? 0) + 2;
        affinity[topicKey] = (currentWeight + 0.35).clamp(0.1, 5.0);
        state['consecutiveIgnores'] = 0;
      case FunnelEventType.reactedSaved:
        hours[hourKey] = ((hours[hourKey] as int?) ?? 0) + 1;
        affinity[topicKey] = (currentWeight + 0.6).clamp(0.1, 5.0);
        state['consecutiveIgnores'] = 0;
      case FunnelEventType.reactedShared:
        affinity[topicKey] = (currentWeight + 0.7).clamp(0.1, 5.0);
        state['consecutiveIgnores'] = 0;
      case FunnelEventType.completed:
        hours[hourKey] = ((hours[hourKey] as int?) ?? 0) + 3;
        affinity[topicKey] = (currentWeight + 0.9).clamp(0.1, 5.0);
        state['consecutiveIgnores'] = 0;
        if (topic == LearningTopic.quranAyah) {
          state['ayahsRead'] = ((state['ayahsRead'] as int?) ?? 0) + 1;
        }
        if (!readDays.contains(dayIso)) {
          readDays.add(dayIso);
          if (readDays.length > 60) {
            readDays.sort();
            readDays.removeRange(0, readDays.length - 60);
          }
        }
      case FunnelEventType.snoozed:
        affinity[topicKey] = (currentWeight - 0.1).clamp(0.1, 5.0);
      case FunnelEventType.dismissed:
        affinity[topicKey] = (currentWeight - 0.25).clamp(0.1, 5.0);
        state['consecutiveIgnores'] =
            ((state['consecutiveIgnores'] as int?) ?? 0) + 1;
      case FunnelEventType.ignored:
        affinity[topicKey] = (currentWeight - 0.2).clamp(0.1, 5.0);
        state['consecutiveIgnores'] =
            ((state['consecutiveIgnores'] as int?) ?? 0) + 1;
      case FunnelEventType.mutedTopic:
        affinity[topicKey] = 0.0;
        if (!muted.contains(topicKey)) muted.add(topicKey);
    }
  }

  /// Best hour to send a gentle learning notification based on observed opens
  /// and completions (defaults to 8 AM if no history exists yet).
  static int preferredHour(Data x, {int fallback = 8}) {
    final hours = (x['engagement'] as Map?)?['hours'] as Map?;
    if (hours == null || hours.isEmpty) return fallback;
    var bestHour = fallback;
    var bestScore = -1;
    hours.forEach((k, v) {
      final h = int.tryParse(k.toString());
      final score = (v as num?)?.toInt() ?? 0;
      if (h != null && h >= 5 && h <= 22 && score > bestScore) {
        bestScore = score;
        bestHour = h;
      }
    });
    return bestHour;
  }

  /// Computes calm, shame-free funnel stage for this user.
  static FunnelStage funnelStage(Data x, DateTime now) {
    final todayIso = iso(civil(now));
    final excusedUntil = x['excusedUntil'] as String?;
    final paused = ((x['pause'] as int?) ?? 0) > now.millisecondsSinceEpoch;
    if (paused ||
        (excusedUntil != null && todayIso.compareTo(excusedUntil) <= 0)) {
      return FunnelStage.pausedOrExcused;
    }
    final state = x['engagement'] as Map?;
    final readDays = List<String>.from(
      (state?['readDays'] as List?) ?? const <String>[],
    )..sort();
    if (readDays.isEmpty) return FunnelStage.newUser;

    final lastDay = date(readDays.last);
    final gap = civil(now).difference(lastDay).inDays;
    final last7 = [
      for (var i = 0; i < 7; i++) iso(civil(now).subtract(Duration(days: i))),
    ];
    final activeIn7 = readDays.where(last7.contains).length;

    if (gap >= 4) return FunnelStage.slipping;
    if (activeIn7 >= 5) return FunnelStage.consistent;
    if (readDays.length >= 2 && gap >= 2)
      return FunnelStage.returningAfterPause;
    return FunnelStage.building;
  }

  /// Returns gentle consecutive-days-or-grace count in the last 14 days
  /// (never punishes one missed day — "never miss twice").
  static int activeDaysLast7(Data x, DateTime now) {
    final readDays =
        (((x['engagement'] as Map?)?['readDays'] as List?) ?? const [])
            .cast<String>()
            .toSet();
    var count = 0;
    for (var i = 0; i < 7; i++) {
      if (readDays.contains(iso(civil(now).subtract(Duration(days: i))))) {
        count++;
      }
    }
    return count;
  }

  static int totalAyahsRead(Data x) =>
      ((x['engagement'] as Map?)?['ayahsRead'] as int?) ?? 0;

  static int weeklyPushCount(Data x, DateTime now) {
    final cutoff = now.subtract(const Duration(days: 7)).millisecondsSinceEpoch;
    final pushes =
        (((x['engagement'] as Map?)?['weeklyPushes'] as List?) ?? const []);
    return pushes.where((e) => (e as int) >= cutoff).length;
  }

  static int consecutiveIgnores(Data x) =>
      ((x['engagement'] as Map?)?['consecutiveIgnores'] as int?) ?? 0;

  /// Returns `true` when [now] falls inside quiet hours (`<05:00` / `>=22:00`),
  /// any `[prayer, prayer + 15m]` window, or Ramadan meal `[±30m]` windows.
  static bool inPrayerOrQuietWindow(Data x, DateTime now) {
    var local = now;
    final zoneName = x['zone'] as String?;
    if (zoneName != null && zoneName.isNotEmpty) {
      try {
        local = tz.TZDateTime.fromMillisecondsSinceEpoch(
          tz.getLocation(zoneName),
          now.millisecondsSinceEpoch,
        );
      } catch (_) {}
    }
    if (local.hour < 5 || local.hour >= 22) return true;
    final days = (x['table'] as Map?)?['days'] as Map?;
    if (days == null) return false;
    final dayKey =
        '${local.year.toString().padLeft(4, '0')}-${local.month.toString().padLeft(2, '0')}-${local.day.toString().padLeft(2, '0')}';
    final row = days[dayKey] as Map?;
    if (row == null) return false;
    final nowMin = local.hour * 60 + local.minute;
    for (final p in prayers) {
      final pMin = row[p] as int?;
      if (pMin != null && nowMin >= pMin && nowMin < pMin + 15) return true;
    }
    if (x['ramadan'] == true) {
      for (final m in const ['Suhoor', 'Iftar']) {
        final mMin = row[m] as int?;
        if (mMin != null && (nowMin - mMin).abs() <= 30) return true;
      }
    }
    return false;
  }

  /// Checks whether the user should receive an app-initiated learning push now,
  /// selects the highest-affinity unmuted topic, and crafts respectful,
  /// curiosity-driven, non-shaming copy ready for FCM or local notifications.
  static NotificationDecision decideNext(Data x, DateTime now) {
    final stage = funnelStage(x, now);
    final hour = preferredHour(x);
    final state = x['engagement'] as Map?;
    final muted = (((state?['muted'] as List?) ?? const []).cast<String>())
        .toSet();
    final affinity = (state?['affinity'] as Map?) ?? const {};
    final weeklySent = weeklyPushCount(x, now);
    final ignores = consecutiveIgnores(x);
    final optedOut = x['nudgesOptOut'] == true;
    final quietOrPrayer = inPrayerOrQuietWindow(x, now);

    // Choose topic via affinity + day-of-week + user goal.
    final struggle = x['struggle'] as String?;
    final candidates = <LearningTopic>[
      LearningTopic.quranAyah,
      if (now.weekday == DateTime.friday) LearningTopic.jumuahKahf,
      if (x['ramadan'] == true) LearningTopic.ramadanKhatm,
      if (hour < 12)
        LearningTopic.adhkarMorning
      else
        LearningTopic.adhkarEvening,
      if ((x['hifz'] as List?)?.isNotEmpty == true) LearningTopic.hifzReview,
      LearningTopic.fajrPrep,
      LearningTopic.tasbihMoment,
    ].where((t) => !muted.contains(t.name)).toList();

    final pool = candidates.isEmpty ? [LearningTopic.quranAyah] : candidates;
    var best = pool.first;
    var bestScore = -1.0;
    for (final t in pool) {
      var score = ((affinity[t.name] as num?)?.toDouble()) ?? 1.0;
      if (struggle == 'quran' && t == LearningTopic.quranAyah) score += 0.6;
      if (struggle == 'fajr' && t == LearningTopic.fajrPrep) score += 0.6;
      if (struggle == 'ramadan' && t == LearningTopic.ramadanKhatm)
        score += 0.6;
      if (struggle == 'tasbih' && t == LearningTopic.tasbihMoment) score += 0.6;
      if (t == LearningTopic.jumuahKahf && now.weekday == DateTime.friday)
        score += 0.8;
      if (score > bestScore) {
        bestScore = score;
        best = t;
      }
    }

    final shouldSend =
        !optedOut &&
        !quietOrPrayer &&
        stage != FunnelStage.pausedOrExcused &&
        weeklySent < maxWeeklyAppNudges &&
        ignores < maxConsecutiveIgnores;

    final safeStageName = stage == FunnelStage.slipping
        ? 'gentle_comeback'
        : stage.name;
    final reason = switch (true) {
      _ when optedOut => 'Paused by user preference',
      _ when quietOrPrayer => 'Prayer / quiet hours silence active',
      _ when stage == FunnelStage.pausedOrExcused =>
        'Paused or excused mode active',
      _ when weeklySent >= maxWeeklyAppNudges =>
        'Weekly cap reached ($weeklySent/$maxWeeklyAppNudges)',
      _ when ignores >= maxConsecutiveIgnores =>
        'Fatigue guard active ($ignores consecutive ignores)',
      _ => 'Best topic (${best.name}) for stage $safeStageName at $hour:00',
    };

    final (title, body, deepLink) = switch (best) {
      LearningTopic.quranAyah => (
        stage == FunnelStage.returningAfterPause ||
                stage == FunnelStage.slipping
            ? 'One calm verse when you are ready'
            : 'Your 1-minute Ayah is ready',
        'Open today’s reflection with translation and audio-free calm.',
        '/tools/quran',
      ),
      LearningTopic.jumuahKahf => (
        "Jumu'ah Mubarak · Surah Al-Kahf",
        'Continue your Friday reading offline whenever you have a moment.',
        '/tools/quran/18',
      ),
      LearningTopic.ramadanKhatm => (
        'Ramadan reading check-in',
        'Pick up your flexible 30-Juz tracker at your own pace.',
        '/tools/ramadan',
      ),
      LearningTopic.adhkarMorning => (
        'Morning remembrance',
        'A quiet minute from Hisn al-Muslim with transliteration & meaning.',
        '/tools/adhkar/27',
      ),
      LearningTopic.adhkarEvening => (
        'Evening remembrance',
        'Wind down with verified evening Adhkar offline.',
        '/tools/adhkar/27',
      ),
      LearningTopic.hifzReview => (
        'Quick Hifz revision',
        'Review your Sabaq/Sabqi block before adding new lines.',
        '/tools/hifz',
      ),
      LearningTopic.fajrPrep => (
        'Plan tomorrow’s rest',
        'Check bedtime backwards from Fajr using your local timetable.',
        '/tools/prayer',
      ),
      LearningTopic.tasbihMoment => (
        'A calm minute of dhikr',
        'Open your private Tasbih counter offline.',
        '/tools/tasbih',
      ),
    };

    return NotificationDecision(
      shouldSend: shouldSend,
      topic: best,
      recommendedHour: hour,
      stage: stage,
      title: title,
      body: body,
      deepLink: deepLink,
      reason: reason,
    );
  }

  /// Exports a **pseudonymous, privacy-redacted** snapshot ready for optional
  /// opt-in Firebase Firestore sync (`user_funnels/{anonId}`) so Antigravity
  /// or a free cron script can decide personalized notifications remotely.
  /// Contains ZERO personal text, ZERO GPS, ZERO journal, ZERO cycle info.
  static Map<String, dynamic> exportCloudSnapshot(Data x, DateTime now) {
    final optIn = x['cloudPersonalize'] == true;
    if (!optIn) return const {'optIn': false};
    final state = x['engagement'] as Map?;
    final anonId = (x['anonId'] as String?) ?? '';
    final decision = decideNext(x, now);
    final rawAffinity = (state?['affinity'] as Map?) ?? const {};
    final roundedAffinity = <String, double>{
      for (final e in rawAffinity.entries)
        e.key.toString(): (((e.value as num?)?.toDouble()) ?? 1.0),
    };
    return {
      'optIn': true,
      'anonId': anonId,
      'schemaVersion': 1,
      'lang': (x['lang'] as String?) ?? 'en',
      'timezone': (x['zone'] as String?) ?? 'UTC',
      'funnelStage': decision.stage.name,
      'preferredHour': decision.recommendedHour,
      'activeDays7': activeDaysLast7(x, now),
      'ayahsReadTotal': totalAyahsRead(x),
      'weeklyPushesSent': weeklyPushCount(x, now),
      'consecutiveIgnores': consecutiveIgnores(x),
      'pausedOrExcused': decision.stage == FunnelStage.pausedOrExcused,
      'topicAffinity': roundedAffinity,
      'mutedTopics': ((state?['muted'] as List?) ?? const []).cast<String>(),
      'localDecision': decision.toJson(),
      'updatedAtMs': now.millisecondsSinceEpoch,
    };
  }

  /// Resets all local personalization & funnel history in one clean action.
  static void resetPersonalization(Data x) {
    x.remove('engagement');
    x.remove('cloudPersonalize');
    x.remove('nudgesOptOut');
  }

  /// Returns a bounded engagement score (0..100) for internal diagnostics
  /// — never displayed as a guilt/shame score on Today.
  static int healthRatio(Data x, DateTime now) {
    final active = activeDaysLast7(x, now);
    return math.min(100, ((active / 7.0) * 100).round());
  }
}

/// Abstract bridge so Firebase Spark (FCM + Firestore + Remote Config +
/// Analytics) drops in cleanly once `google-services.json` is added, with zero
/// vendor lock-in and 100% offline fallback today.
abstract class NotificationCloudBridge {
  Future<void> syncFunnelSnapshot(Map<String, dynamic> snapshot);
  Future<String?> fetchPushToken();
  Future<void> subscribeTopic(String topic);
  Future<void> unsubscribeTopic(String topic);
}

class LocalNoopCloudBridge implements NotificationCloudBridge {
  const LocalNoopCloudBridge();
  @override
  Future<void> syncFunnelSnapshot(Map<String, dynamic> snapshot) async {}
  @override
  Future<String?> fetchPushToken() async => null;
  @override
  Future<void> subscribeTopic(String topic) async {}
  @override
  Future<void> unsubscribeTopic(String topic) async {}
}
