import 'domain.dart';

/// Habit-first notification planning and personalization (pure logic).
///
/// Research basis (2026-12-24 mindset study): users accept prayer alerts
/// because each one *is* the product, and reject extra engagement pings.
/// So prayer-class alerts (adhan, optional pre-prayer nudge, Ramadan
/// sehri/iftar anchors) are exempt from the cap, while every other
/// habit notification shares a hard budget: at most 2 per day and 7 per
/// calendar week, none inside a prayer window (adhan .. adhan+15min,
/// except the prayer alert itself), none inside quiet hours, and Friday
/// / Ramadan bundles *replace* the ordinary adhkar/Qur'an pings instead
/// of adding to them. Streak rescue is at most one gentle ping a day and
/// never fires on excused days. No shame mechanics anywhere here.

enum NotifyKind {
  prePrayer,
  adhan,
  postPrayerAdhkar,
  morningAdhkar,
  eveningAdhkar,
  jumuah,
  ramadanSehri,
  ramadanIftar,
  quran,
  bedtimeFajrPrep,
  streakRescue,
}

/// Kinds exempt from the non-prayer cap (and from quiet hours: a user who
/// set quiet hours 22:30-07:00 still wants the Fajr alert they enabled).
bool isPrayerClass(NotifyKind k) => switch (k) {
  NotifyKind.prePrayer ||
  NotifyKind.adhan ||
  NotifyKind.ramadanSehri ||
  NotifyKind.ramadanIftar => true,
  _ => false,
};

/// Default per-kind toggles for a new habit plan. Morning/evening adhkar
/// as *separate* pings default off because they are bundled post-prayer;
/// the user can opt into separate ones in settings.
const defaultNotifyPlan = <String, bool>{
  'prePrayer': true, // Fajr only by default; see [prePrayerFor]
  'adhan': true,
  'postPrayerAdhkar': true,
  'morningAdhkar': false,
  'eveningAdhkar': true, // Maghrib bundle; caps still apply
  'jumuah': true,
  'ramadanSehri': true,
  'ramadanIftar': true,
  'quran': true,
  'bedtimeFajrPrep': true,
  'streakRescue': true,
};

/// Presets offered in onboarding: 0 minimal, 1 standard, 2 full. Even
/// "full" stays inside the same hard caps; it only enables more kinds
/// competing for the same budget.
Map<String, bool> notifyPreset(int preset) => switch (preset) {
  0 => {
    for (final k in defaultNotifyPlan.keys)
      k: const {'adhan', 'jumuah', 'ramadanSehri', 'ramadanIftar'}.contains(k),
  },
  2 => {for (final k in defaultNotifyPlan.keys) k: true},
  _ => {...defaultNotifyPlan},
};

bool planEnabled(Data data, NotifyKind kind) {
  final plan = data['notifyPlan'] as Map?;
  if (plan == null) return false; // existing users: no surprise pings
  return plan[kind.name] == true;
}

/// Which prayers get a pre-prayer nudge. Default: Fajr only (-10 min
/// wake-prep). Stored as `prePrayerFor: [names]`, minutes in
/// `prePrayerMinutes` (clamped 5..30).
List<String> prePrayerFor(Data data) =>
    ((data['prePrayerFor'] as List?)?.cast<String>()) ?? const ['Fajr'];

int clampOffset(int minutes) => minutes.clamp(-30, 30);

/// Per-prayer masjid offset (minutes, -30..+30) applied to timetable
/// times so calculated times can match the user's local masjid.
int prayerOffset(Data data, String name) {
  final v = (data['prayerOffsets'] as Map?)?[name];
  return v is int ? clampOffset(v) : 0;
}

/// Excused / period mode: `excusedUntil` is an ISO date (inclusive).
/// While excused, prayer alerts and streak rescue pause and the streak
/// is preserved, never broken. Adhkar/Qur'an pings the user enabled may
/// continue; nothing is framed as missed.
bool excusedOn(Data data, DateTime day) {
  final until = data['excusedUntil'] as String?;
  if (until == null) return false;
  final start = data['excusedFrom'] as String? ?? until;
  final key = iso(civil(day));
  return key.compareTo(start) >= 0 && key.compareTo(until) <= 0;
}

/// Quiet-hours test for a wall-clock minute-of-day. Handles windows
/// wrapping midnight (22:30-07:00). Start inclusive, end exclusive.
bool inQuietHours(int minuteOfDay, int start, int end) {
  if (start == end) return false;
  return start < end
      ? minuteOfDay >= start && minuteOfDay < end
      : minuteOfDay >= start || minuteOfDay < end;
}

class PlannedNotification {
  final NotifyKind kind;
  final DateTime time;
  final String? prayer;
  const PlannedNotification(this.kind, this.time, [this.prayer]);
  bool get countsTowardCap => !isPrayerClass(kind);
  @override
  String toString() => '${kind.name}@${time.toIso8601String()}';
}

/// Priority when kinds compete for the daily budget (lower wins).
/// Friday/Ramadan bundles first, then the post-prayer adhkar bundle,
/// then Qur'an micro-dose, bedtime Fajr prep (boosted for Fajr
/// strugglers), separate adhkar, and streak rescue last (mercy: it is
/// the first thing dropped, never an extra nag).
int _priority(NotifyKind k, {required String? struggle}) => switch (k) {
  NotifyKind.jumuah => 0,
  NotifyKind.postPrayerAdhkar => 1,
  NotifyKind.quran => struggle == 'quran' ? 0 : 2,
  NotifyKind.bedtimeFajrPrep => struggle == 'fajr' ? 0 : 3,
  NotifyKind.morningAdhkar || NotifyKind.eveningAdhkar => 4,
  NotifyKind.streakRescue => 5,
  _ => 0,
};

/// Build the habit notification plan for [days] (civil dates) given
/// prayer times per day (`times[day]['Fajr']` etc., already offset).
/// [minuteOfDay] converts an instant to local wall minutes for quiet
/// hours; defaults to the instant's own fields (tests use UTC).
/// [log] is the prayer log (ISO date -> 5-bit mask) for rescue/bedtime
/// eligibility. Only future instants after [now] are returned.
List<PlannedNotification> planNotifications({
  required Data data,
  required DateTime now,
  required List<DateTime> days,
  required Map<DateTime, Map<String, DateTime?>> times,
  int Function(DateTime)? minuteOfDay,
  DateTime Function(DateTime day, int minutes)? wallTime,
  int dailyCap = 2,
  int weeklyCap = 7,
}) {
  if (data['notifyPlan'] == null) return const [];
  final wall = minuteOfDay ?? (t) => t.hour * 60 + t.minute;
  final atWall = wallTime ?? (day, m) => day.add(Duration(minutes: m));
  final quiet = data['quiet'] as Map?;
  final log = Map<String, dynamic>.from((data['prayerLog'] as Map?) ?? {});
  final ramadan = data['ramadan'] == true;
  final fajrStruggle = data['struggle'] == 'fajr';
  final bedtime = (data['bedtimeMinutes'] as int?) ?? 22 * 60 + 30;
  final preMinutes = ((data['prePrayerMinutes'] as int?) ?? 10).clamp(5, 30);
  final alerts = ((data['alerts'] as List?) ?? const []).cast<String>();

  final prayerWindows = <(DateTime, DateTime)>[];
  for (final day in days) {
    for (final p in prayers) {
      final t = times[day]?[p];
      if (t != null) prayerWindows.add((t, t.add(const Duration(minutes: 15))));
    }
  }
  bool inPrayerWindow(DateTime t) =>
      prayerWindows.any((w) => !t.isBefore(w.$1) && t.isBefore(w.$2));

  final candidates = <PlannedNotification>[];
  void add(NotifyKind kind, DateTime? t, [String? prayer]) {
    if (t == null || !planEnabled(data, kind)) return;
    if (!t.isAfter(now)) return;
    if (!isPrayerClass(kind)) {
      if (inPrayerWindow(t)) return;
      if (quiet != null &&
          inQuietHours(wall(t), quiet['start'] as int, quiet['end'] as int)) {
        return;
      }
    }
    candidates.add(PlannedNotification(kind, t, prayer));
  }

  for (final day in days) {
    final t = times[day] ?? const <String, DateTime?>{};
    final excused = excusedOn(data, day);
    final friday = day.weekday == DateTime.friday;
    DateTime? at(String name, int offsetMin) =>
        t[name]?.add(Duration(minutes: offsetMin));

    if (!excused) {
      for (final p in prayers) {
        if (alerts.contains(p)) add(NotifyKind.adhan, t[p], p);
        if (prePrayerFor(data).contains(p)) {
          add(NotifyKind.prePrayer, at(p, -preMinutes), p);
        }
      }
      // Post-prayer adhkar bundle: after Fajr and Maghrib only, so the
      // bundle is two anchored moments, not five separate pings. On
      // Friday the Jumu'ah bundle replaces the Fajr bundle; in Ramadan
      // sehri/iftar replace both.
      if (!ramadan) {
        if (!friday) add(NotifyKind.postPrayerAdhkar, at('Fajr', 20), 'Fajr');
        add(NotifyKind.morningAdhkar, at('Fajr', 45), 'Fajr');
        add(NotifyKind.eveningAdhkar, at('Maghrib', 20), 'Maghrib');
      }
    } else if (!ramadan) {
      // Excused: no prayer-anchored pressure; a single optional adhkar
      // moment may remain if the user enabled separate adhkar.
      add(NotifyKind.morningAdhkar, at('Fajr', 45), 'Fajr');
    }

    if (friday && !ramadan) {
      // One Jumu'ah bundle (Al-Kahf + sunnahs), anchored to the morning;
      // replaces that day's Qur'an ping below.
      add(NotifyKind.jumuah, at('Fajr', 90) ?? atWall(day, 9 * 60));
    }
    if (ramadan) {
      add(
        NotifyKind.ramadanSehri,
        t['Suhoor']?.add(const Duration(minutes: -30)) ?? at('Fajr', -30),
        'Suhoor',
      );
      add(
        NotifyKind.ramadanIftar,
        t['Iftar']?.add(const Duration(minutes: -15)) ?? at('Maghrib', -15),
        'Iftar',
      );
    } else if (!friday) {
      // Daily Qur'an micro-dose at the user's anchor prayer +30, or a
      // fixed evening fallback when no timetable is loaded.
      final anchor = (data['quranAnchor'] as String?) ?? 'Fajr';
      add(NotifyKind.quran, at(anchor, 30) ?? atWall(day, 20 * 60), anchor);
    }

    // Bedtime Fajr-prep: only when it can help — Fajr struggle chosen,
    // or Fajr missed on >=2 of the last 7 logged days. One per night.
    final fajrMissed = [
      for (var i = 1; i <= 7; i++)
        if (((log[iso(day.subtract(Duration(days: i)))] as int?) ?? 0) & 1 == 0)
          i,
    ].length;
    final logged = log.keys
        .where(
          (k) =>
              k.compareTo(iso(day.subtract(const Duration(days: 7)))) >= 0 &&
              k.compareTo(iso(day)) < 0,
        )
        .length;
    if (!excused && (fajrStruggle || (logged >= 3 && fajrMissed >= 2))) {
      final isha = t['Isha'];
      var when = atWall(day, bedtime);
      // Never before Isha+30: prep follows the night prayer.
      if (isha != null &&
          when.isBefore(isha.add(const Duration(minutes: 30)))) {
        when = isha.add(const Duration(minutes: 30));
      }
      add(NotifyKind.bedtimeFajrPrep, when, 'Fajr');
    }

    // Gentle streak rescue: at most one, only if yesterday was
    // incomplete, today is still untouched, and not excused. Anchored
    // before Isha so it reads as an invitation, not a midnight guilt
    // ping. Tone never changes the count, only the copy shown in-app.
    if (!excused && !ramadan) {
      final yesterday =
          (log[iso(day.subtract(const Duration(days: 1)))] as int?) ?? 0;
      final todayMask = (log[iso(day)] as int?) ?? 0;
      if (yesterday & 31 != 31 && yesterday != 0 && todayMask == 0) {
        add(NotifyKind.streakRescue, at('Isha', -30) ?? atWall(day, 20 * 60));
      }
    }
  }

  // Dedupe identical instants (keep the higher-priority kind), then
  // enforce caps on non-prayer kinds by priority, then time.
  candidates.sort((a, b) {
    final p = _priority(
      a.kind,
      struggle: data['struggle'] as String?,
    ).compareTo(_priority(b.kind, struggle: data['struggle'] as String?));
    return p != 0 ? p : a.time.compareTo(b.time);
  });
  final seen = <int>{};
  final accepted = <PlannedNotification>[];
  final perDay = <String, int>{};
  final perWeek = <String, int>{};
  String weekKey(DateTime t) {
    final d = civil(t);
    return iso(d.subtract(Duration(days: d.weekday - 1)));
  }

  // Fair rounds: first give every day its single best capped ping,
  // then spend any remaining weekly budget on second pings. With a
  // 7/week budget this is ~1 habit ping a day, which is the point:
  // restraint is the feature, and the struggle-chosen kind wins.
  for (var round = 0; round < dailyCap; round++) {
    for (final c in candidates) {
      if (accepted.contains(c)) continue;
      if (seen.contains(c.time.millisecondsSinceEpoch)) continue;
      if (c.countsTowardCap) {
        final dk = iso(civil(c.time));
        final wk = weekKey(c.time);
        if ((perDay[dk] ?? 0) > round ||
            (perDay[dk] ?? 0) >= dailyCap ||
            (perWeek[wk] ?? 0) >= weeklyCap) {
          continue;
        }
        perDay[dk] = (perDay[dk] ?? 0) + 1;
        perWeek[wk] = (perWeek[wk] ?? 0) + 1;
      } else if (round > 0) {
        continue;
      }
      seen.add(c.time.millisecondsSinceEpoch);
      accepted.add(c);
    }
  }
  accepted.sort((a, b) => a.time.compareTo(b.time));
  return accepted;
}

/// Shame-free streak with grace: consecutive full days ending today (or
/// yesterday), where excused days never break the streak and up to
/// [graceDays] incomplete days inside the run are forgiven instead of
/// resetting to zero. Grace is automatic — never sold back.
int prayerStreakWithGrace(
  Map<String, dynamic> log,
  DateTime today, {
  Data? data,
  int graceDays = 2,
}) {
  bool full(DateTime d) => ((log[iso(d)] as int?) ?? 0) & 31 == 31;
  var day = civil(today);
  if (!full(day) && !(data != null && excusedOn(data, day))) {
    day = day.subtract(const Duration(days: 1));
  }
  var streak = 0;
  var graceLeft = graceDays;
  // Bound the walk so an all-excused history cannot loop forever.
  for (var i = 0; i < 400; i++) {
    if (data != null && excusedOn(data, day)) {
      day = day.subtract(const Duration(days: 1));
      continue;
    }
    if (full(day)) {
      streak++;
    } else if (streak > 0 && graceLeft > 0) {
      graceLeft--;
    } else {
      break;
    }
    day = day.subtract(const Duration(days: 1));
  }
  return streak;
}

/// Weekly reflection numbers (mercy-framed: presence and best effort,
/// never a shame score). Last 7 days including today.
({int prayers, int fajr, int daysPresent, int bestDay}) weeklyReflection(
  Map<String, dynamic> log,
  DateTime today,
) {
  var prayers = 0, fajr = 0, present = 0, best = 0;
  for (var i = 0; i < 7; i++) {
    final mask =
        (log[iso(civil(today).subtract(Duration(days: i)))] as int?) ?? 0;
    final count = [0, 1, 2, 3, 4].where((b) => mask & (1 << b) != 0).length;
    prayers += count;
    if (mask & 1 != 0) fajr++;
    if (count > 0) present++;
    if (count > best) best = count;
  }
  return (prayers: prayers, fajr: fajr, daysPresent: present, bestDay: best);
}

/// Habit level: 0 beginner, 1 regular, 2 advanced. Adjusts home dose
/// (how many next steps / cards compete for attention), never access:
/// every feature stays reachable at every level.
int habitLevel(Data data) => ((data['habitLevel'] as int?) ?? 1).clamp(0, 2);

int homeStepDose(Data data) => switch (habitLevel(data)) {
  0 => 1,
  2 => 5,
  _ => 3,
};

/// Time-of-day phase for the dynamic home, from prayer times when a
/// timetable exists, else from the wall hour. Friday and Ramadan win
/// over the ordinary phases.
String homePhase({
  required DateTime now,
  required Map<String, DateTime?> todayTimes,
  bool ramadan = false,
}) {
  if (ramadan) return 'ramadan';
  if (now.weekday == DateTime.friday) return 'friday';
  final fajr = todayTimes['Fajr'];
  final maghrib = todayTimes['Maghrib'];
  final isha = todayTimes['Isha'];
  if (fajr != null && now.isBefore(fajr)) return 'preFajr';
  if (isha != null && now.isAfter(isha)) return 'night';
  if (maghrib != null && now.isAfter(maghrib)) return 'evening';
  if (fajr != null && now.isBefore(fajr.add(const Duration(hours: 3)))) {
    return 'morning';
  }
  if (fajr == null) {
    return switch (now.hour) {
      < 5 => 'preFajr',
      < 11 => 'morning',
      >= 21 => 'night',
      >= 17 => 'evening',
      _ => 'workday',
    };
  }
  return 'workday';
}

/// Which dynamic card leads the home, by struggle + phase. Returns a
/// stable key the UI maps to existing screens/strings.
String homeLeadCard(Data data, String phase) {
  final struggle = data['struggle'] as String?;
  return switch (phase) {
    'friday' => 'jumuah',
    'ramadan' => 'ramadan',
    'night' || 'preFajr' when struggle == 'fajr' => 'fajrPrep',
    'morning' when struggle == 'quran' => 'quran',
    _ when struggle == 'focus' => 'focus',
    _ when struggle == 'tasbih' => 'tasbih',
    _ => 'prayer',
  };
}

/// Computes bedtime-from-Fajr using elapsed UTC durations so spring/fall DST
/// transitions and midnight crossovers never shift sleep duration.
({DateTime wakeGoal, DateTime bedtime, DateTime windDown})
computeBedtimeFromFajr({
  required DateTime fajr,
  required int sleepHours,
  int wakeBeforeFajrMinutes = 0,
  bool weekendExtraHour = false,
  int windDownMinutes = 30,
}) {
  final clampedHours = (sleepHours + (weekendExtraHour ? 1 : 0)).clamp(1, 14);
  final wake = fajr.subtract(
    Duration(minutes: wakeBeforeFajrMinutes.clamp(0, 120)),
  );
  final bed = wake.subtract(Duration(hours: clampedHours));
  final wind = bed.subtract(Duration(minutes: windDownMinutes.clamp(5, 90)));
  return (wakeGoal: wake, bedtime: bed, windDown: wind);
}

int planMinutesFromFajr({
  required DateTime fajr,
  required int sleepHours,
  int wakeBefore = 0,
  bool weekendExtra = false,
}) {
  final plan = computeBedtimeFromFajr(
    fajr: fajr,
    sleepHours: sleepHours,
    wakeBeforeFajrMinutes: wakeBefore,
    weekendExtraHour: weekendExtra,
  );
  return plan.bedtime.hour * 60 + plan.bedtime.minute;
}

/// Returns true when the user has prior logged history that is >7 days stale
/// (without displaying any missed-day counts or red guilt copy).
bool shouldShowStartAgain(Data data, DateTime today) {
  final todayCivil = civil(today);
  final todayIso = iso(todayCivil);
  if (excusedOn(data, todayCivil)) return false;
  if (data['startAgainDismissedAt'] == todayIso) return false;

  DateTime? latest;
  final log = data['prayerLog'] as Map?;
  if (log != null) {
    for (final entry in log.entries) {
      if ((entry.value as int? ?? 0) == 0) continue;
      final parsed = DateTime.tryParse('${entry.key}T00:00:00Z');
      if (parsed != null && (latest == null || parsed.isAfter(latest))) {
        latest = parsed;
      }
    }
  }
  final activeRaw = data['lastActiveDay'] as String?;
  if (activeRaw != null) {
    final parsed = DateTime.tryParse('${activeRaw}T00:00:00Z');
    if (parsed != null && (latest == null || parsed.isAfter(latest))) {
      latest = parsed;
    }
  }
  if (latest == null) return false;
  return todayCivil.difference(latest).inDays > 7;
}

/// Adaptive moment summary for Today (§5.2) across dawn/morning/midday/
/// evening-night/Friday/Ramadan/Excused states.
({String title, String subtitle, String actionLabel, String route})
adaptiveMomentInfo(
  Data data,
  String phase,
  DateTime today, {
  bool paused = false,
}) {
  if (excusedOn(data, today) || paused) {
    return (
      title: 'Rest & essentials',
      subtitle:
          'Only dhikr, dua, and quiet study today — no productivity pressure.',
      actionLabel: 'Adhkar & Duas',
      route: '/tools/adhkar',
    );
  }
  return switch (phase) {
    'ramadan' => (
      title: 'Ramadan rhythm',
      subtitle:
          'Track sehri, iftar, and flexible Qur’an reading without catching-up guilt.',
      actionLabel: 'Ramadan companion',
      route: '/tools/ramadan',
    ),
    'friday' => (
      title: 'Jumu’ah & Surah Al-Kahf',
      subtitle:
          'Check your masjid Jumu’ah leave-by time and read Al-Kahf offline.',
      actionLabel: 'Surah Al-Kahf',
      route: '/tools/quran/18',
    ),
    'preFajr' => (
      title: 'Dawn before Fajr',
      subtitle:
          'Quiet window for Fajr prep, dua, or checking remaining sleep before dawn.',
      actionLabel: 'Prayer times',
      route: '/tools/prayer',
    ),
    'morning' => (
      title: 'Morning anchor',
      subtitle:
          'Start gently with 3-minute morning adhkar and your top two steps.',
      actionLabel: 'Morning Adhkar',
      route: '/tools/adhkar/27',
    ),
    'evening' || 'night' => (
      title: 'Evening & night wind-down',
      subtitle:
          'Finish evening essentials, unwind gently, and plan sleep before tomorrow’s Fajr.',
      actionLabel: 'Evening Adhkar',
      route: '/tools/adhkar/28',
    ),
    _ => (
      title: 'Midday pause',
      subtitle: 'Take a calm Dhuhr or Asr break between focus blocks.',
      actionLabel: 'Focus timer',
      route: '/plan/focus',
    ),
  };
}
