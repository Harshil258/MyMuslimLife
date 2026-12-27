import 'domain.dart';

/// Entitlement statuses aligned with Build Prompt v3 §9.6.
enum EntitlementStatus { free, trial, rewarded, paid, lifetime, grace }

/// Supported Google Play product SKUs (§9.2, §9.10).
enum PlanSku {
  weekly39(
    id: 'premium_weekly_39',
    label: 'Weekly pass',
    priceDisplay: '₹39 / week',
    equivalentMonthly: 'Flexible 7-day pass (no auto-renew surprises)',
    isRecurring: false,
    periodDays: 7,
  ),
  monthly59(
    id: 'premium_monthly_59',
    label: 'Monthly',
    priceDisplay: '₹59 / month',
    equivalentMonthly: '₹59 / mo · Cancel anytime in Google Play',
    isRecurring: true,
    periodDays: 30,
  ),
  yearly159(
    id: 'premium_yearly_159',
    label: 'Yearly · Best value',
    priceDisplay: '₹159 / year',
    equivalentMonthly: '₹13.25 / mo equivalent · Auto-renews yearly',
    isRecurring: true,
    periodDays: 365,
  ),
  lifetime259(
    id: 'premium_lifetime_259',
    label: 'Founding Lifetime',
    priceDisplay: '₹259 once',
    equivalentMonthly: 'One-time founding unlock · No renewal',
    isRecurring: false,
    periodDays: 36500,
  );

  const PlanSku({
    required this.id,
    required this.label,
    required this.priceDisplay,
    required this.equivalentMonthly,
    required this.isRecurring,
    required this.periodDays,
  });

  final String id;
  final String label;
  final String priceDisplay;
  final String equivalentMonthly;
  final bool isRecurring;
  final int periodDays;

  static PlanSku? byId(String? id) {
    for (final v in PlanSku.values) {
      if (v.id == id) return v;
    }
    return null;
  }
}

/// Deterministic snapshot produced by [EntitlementEngine.resolve].
class EntitlementSnapshot {
  const EntitlementSnapshot({
    required this.status,
    required this.adsRemoved,
    required this.trialEligible,
    required this.bankedRewardHours,
    required this.weeklyRewardClaimsUsed,
    required this.rewardCanClaimToday,
    this.activeSku,
    this.expiresAtUtc,
    this.clockTamperDetected = false,
  });

  final EntitlementStatus status;
  final bool adsRemoved;
  final bool trialEligible;
  final int bankedRewardHours;
  final int weeklyRewardClaimsUsed;
  final bool rewardCanClaimToday;
  final PlanSku? activeSku;
  final DateTime? expiresAtUtc;
  final bool clockTamperDetected;

  int get weeklyRewardClaimsRemaining =>
      (EntitlementEngine.maxRewardClaimsPerWeek - weeklyRewardClaimsUsed).clamp(
        0,
        EntitlementEngine.maxRewardClaimsPerWeek,
      );
}

/// Offline-first entitlement state machine covering free basics, 4-day no-card
/// trial, rewarded-ad day (1/day, <=2d bank, <=3/wk), paid SKUs, grace, and
/// monotonic clock-tamper defense (§9.6).
abstract final class EntitlementEngine {
  static const int trialDays = 4;
  static const int rewardedHoursPerClaim = 24;
  static const int maxRewardBankHours = 48;
  static const int maxRewardClaimsPerWeek = 3;
  static const int offlineGraceHours = 72;

  static Map<String, dynamic> _ensure(Data x) {
    final raw = x['entitlement'];
    final map = raw is Map
        ? Map<String, dynamic>.from(raw)
        : <String, dynamic>{};
    x['entitlement'] = map;
    return map;
  }

  /// Advances the monotonic high-water timestamp to detect clock rollbacks.
  static bool _checkTamper(Map<String, dynamic> m, DateTime nowUtc) {
    final nowMs = nowUtc.millisecondsSinceEpoch;
    final lastSeen = (m['lastSeenMs'] as int?) ?? 0;
    if (nowMs + 60000 < lastSeen) {
      m['clockTamper'] = true;
      return true;
    }
    if (nowMs > lastSeen) m['lastSeenMs'] = nowMs;
    m['clockTamper'] = false;
    return false;
  }

  static List<int> _recentClaims(Map<String, dynamic> m, DateTime nowUtc) {
    final cutoff = nowUtc
        .subtract(const Duration(days: 7))
        .millisecondsSinceEpoch;
    return ((m['rewardClaims'] as List?) ?? const [])
        .whereType<int>()
        .where((ms) => ms >= cutoff && ms <= nowUtc.millisecondsSinceEpoch)
        .toList();
  }

  /// Evaluates current entitlement state against [nowUtc].
  static EntitlementSnapshot resolve(Data x, DateTime nowUtc) {
    final m = (x['entitlement'] as Map?)?.cast<String, dynamic>() ?? const {};
    final nowMs = nowUtc.millisecondsSinceEpoch;
    final lastSeen = (m['lastSeenMs'] as int?) ?? 0;
    final tampered =
        m['clockTamper'] == true || (lastSeen > 0 && nowMs + 60000 < lastSeen);

    final lifetime = m['lifetime'] == true;
    final sku = PlanSku.byId(m['sku'] as String?);
    if (lifetime) {
      return EntitlementSnapshot(
        status: EntitlementStatus.lifetime,
        adsRemoved: true,
        trialEligible: false,
        bankedRewardHours: 0,
        weeklyRewardClaimsUsed: 0,
        rewardCanClaimToday: false,
        activeSku: PlanSku.lifetime259,
        clockTamperDetected: tampered,
      );
    }

    final paidUntilMs = m['paidUntilMs'] as int?;
    final inGraceFlag = m['grace'] == true;
    if (paidUntilMs != null && !tampered) {
      if (nowMs < paidUntilMs) {
        return EntitlementSnapshot(
          status: EntitlementStatus.paid,
          adsRemoved: true,
          trialEligible: false,
          bankedRewardHours: 0,
          weeklyRewardClaimsUsed: 0,
          rewardCanClaimToday: false,
          activeSku: sku,
          expiresAtUtc: DateTime.fromMillisecondsSinceEpoch(
            paidUntilMs,
            isUtc: true,
          ),
        );
      }
      final graceEndMs = paidUntilMs + offlineGraceHours * 3600 * 1000;
      if (inGraceFlag && nowMs < graceEndMs) {
        return EntitlementSnapshot(
          status: EntitlementStatus.grace,
          adsRemoved: true,
          trialEligible: false,
          bankedRewardHours: 0,
          weeklyRewardClaimsUsed: 0,
          rewardCanClaimToday: false,
          activeSku: sku,
          expiresAtUtc: DateTime.fromMillisecondsSinceEpoch(
            graceEndMs,
            isUtc: true,
          ),
        );
      }
    }

    final trialUsed = m['trialUsed'] == true;
    final trialEndMs = m['trialEndMs'] as int?;
    if (trialEndMs != null && !tampered && nowMs < trialEndMs) {
      return EntitlementSnapshot(
        status: EntitlementStatus.trial,
        adsRemoved: true,
        trialEligible: false,
        bankedRewardHours: 0,
        weeklyRewardClaimsUsed: _recentClaims(m, nowUtc).length,
        rewardCanClaimToday: false,
        expiresAtUtc: DateTime.fromMillisecondsSinceEpoch(
          trialEndMs,
          isUtc: true,
        ),
      );
    }

    final rewardUntilMs = m['rewardUntilMs'] as int?;
    final recentClaims = _recentClaims(m, nowUtc);
    final bankedHours =
        (!tampered && rewardUntilMs != null && rewardUntilMs > nowMs)
        ? ((rewardUntilMs - nowMs) / 3600000).ceil().clamp(
            0,
            maxRewardBankHours,
          )
        : 0;
    final lastClaimIso = m['lastRewardIso'] as String?;
    final canClaimToday =
        !tampered &&
        lastClaimIso != iso(nowUtc) &&
        recentClaims.length < maxRewardClaimsPerWeek &&
        bankedHours + rewardedHoursPerClaim <= maxRewardBankHours;

    if (bankedHours > 0) {
      return EntitlementSnapshot(
        status: EntitlementStatus.rewarded,
        adsRemoved: true,
        trialEligible: !trialUsed && !tampered,
        bankedRewardHours: bankedHours,
        weeklyRewardClaimsUsed: recentClaims.length,
        rewardCanClaimToday: canClaimToday,
        expiresAtUtc: DateTime.fromMillisecondsSinceEpoch(
          rewardUntilMs!,
          isUtc: true,
        ),
      );
    }

    return EntitlementSnapshot(
      status: EntitlementStatus.free,
      adsRemoved: false,
      trialEligible: !trialUsed && !tampered,
      bankedRewardHours: 0,
      weeklyRewardClaimsUsed: recentClaims.length,
      rewardCanClaimToday: canClaimToday,
      clockTamperDetected: tampered,
    );
  }

  /// Starts the 4-day no-card trial once per user (§9.1).
  static bool startNoCardTrial(Data x, DateTime nowUtc) {
    final m = _ensure(x);
    if (_checkTamper(m, nowUtc)) return false;
    if (m['trialUsed'] == true) return false;
    m['trialUsed'] = true;
    m['trialEndMs'] = nowUtc
        .add(const Duration(days: trialDays))
        .millisecondsSinceEpoch;
    return true;
  }

  /// Credits 24h unlock without ads from a verified rewarded ad completion (§9.3).
  static bool claimRewardedDay(Data x, DateTime nowUtc) {
    final m = _ensure(x);
    if (_checkTamper(m, nowUtc)) return false;
    final snap = resolve(x, nowUtc);
    if (!snap.rewardCanClaimToday) return false;
    final nowMs = nowUtc.millisecondsSinceEpoch;
    final currentEnd = (m['rewardUntilMs'] as int?) ?? nowMs;
    final base = currentEnd > nowMs ? currentEnd : nowMs;
    final maxEnd = nowMs + maxRewardBankHours * 3600 * 1000;
    final nextEnd = (base + rewardedHoursPerClaim * 3600 * 1000).clamp(
      nowMs,
      maxEnd,
    );
    final claims = _recentClaims(m, nowUtc)..add(nowMs);
    m['rewardUntilMs'] = nextEnd;
    m['lastRewardIso'] = iso(nowUtc);
    m['rewardClaims'] = claims;
    return true;
  }

  /// Activates a Play Billing SKU purchase locally (from verified purchase receipt).
  static void activatePurchase(
    Data x,
    PlanSku sku,
    DateTime nowUtc, {
    bool inGrace = false,
  }) {
    final m = _ensure(x);
    _checkTamper(m, nowUtc);
    m['sku'] = sku.id;
    m['grace'] = inGrace;
    if (sku == PlanSku.lifetime259) {
      m['lifetime'] = true;
      return;
    }
    m['lifetime'] = false;
    m['paidUntilMs'] = nowUtc
        .add(Duration(days: sku.periodDays))
        .millisecondsSinceEpoch;
  }

  /// Restores purchase state cleanly or drops expired subs back to `free`.
  static void reconcileStorePurchase(
    Data x,
    PlanSku? activeSku,
    DateTime? expiryUtc,
    DateTime nowUtc, {
    bool inGrace = false,
  }) {
    final m = _ensure(x);
    _checkTamper(m, nowUtc);
    if (activeSku == PlanSku.lifetime259) {
      m['lifetime'] = true;
      m['sku'] = PlanSku.lifetime259.id;
      return;
    }
    m['lifetime'] = false;
    m['sku'] = activeSku?.id;
    m['paidUntilMs'] = expiryUtc?.millisecondsSinceEpoch;
    m['grace'] = inGrace;
  }

  /// Whether the user has completed at least one real win before paywall nags (§9.5).
  static bool hasFirstWin(Data x) {
    final log = (x['prayerLog'] as Map?) ?? const {};
    final tasks = (x['tasks'] as List?) ?? const [];
    final hasAnyDoneTask = tasks.any(
      (t) => t is Map && ((t['done'] as List?)?.isNotEmpty == true),
    );
    return log.isNotEmpty || hasAnyDoneTask || x['masjid'] != null;
  }
}
