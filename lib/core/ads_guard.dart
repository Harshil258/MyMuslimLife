import 'package:timezone/timezone.dart' as tz;

import 'domain.dart';
import 'entitlement.dart';

/// EEA/UK UMP & non-personalized ad consent status (§9.5).
enum AdConsentStatus {
  unknown,
  personalizedAllowed,
  nonPersonalizedOnly,
  notRequired,
  childZeroCalls,
}

/// Sensitive / haram ad categories strictly blocked in AdMob blocking controls.
const blockedAdMobCategories = <String>[
  'gambling_and_betting',
  'alcohol_and_bars',
  'dating_and_adult',
  'high_interest_loans_riba',
  'astrology_and_occult',
  'political_and_election',
];

/// Formats used at launch (interstitials strictly OFF at launch per §9.4 / D18).
enum AdFormat { banner, native, rewarded }

/// Abstract SDK interface isolating Google Mobile Ads + UMP from UI/domain,
/// allowing 100% deterministic child-mode zero-call tests without live SDK keys.
abstract class AdSdkAdapter {
  Future<void> initialize({required bool childDirected});
  Future<bool> loadBanner(String route, {required bool nonPersonalized});
  Future<bool> showRewarded({required bool nonPersonalized});
}

class NoopAdSdkAdapter implements AdSdkAdapter {
  final List<String> callLog = [];

  @override
  Future<void> initialize({required bool childDirected}) async {
    callLog.add('init:$childDirected');
  }

  @override
  Future<bool> loadBanner(String route, {required bool nonPersonalized}) async {
    callLog.add('banner:$route:$nonPersonalized');
    return true;
  }

  @override
  Future<bool> showRewarded({required bool nonPersonalized}) async {
    callLog.add('rewarded:$nonPersonalized');
    return true;
  }
}

/// Strict zero-in-worship, zero-in-child-mode, zero-during-prayer-window guard
/// governing all ad initialization and rendering decisions (Build Prompt v3 §9.4).
abstract final class AdPlacementGuard {
  /// Hard launch lock (§9.4, D18): interstitials disabled at launch.
  static const bool interstitialAllowedAtLaunch = false;

  /// Explicit non-worship utility surfaces permitted for light banner/native ads.
  static const Set<String> allowedNonWorshipRoutes = <String>{
    '/plan/day',
    '/plan/lists',
    '/tools',
    '/tools/zakat',
    '/settings',
    '/account/plus',
  };

  /// Returns `true` if [route] is a worship, sacred reading, onboarding, or
  /// child route where ads are unconditionally forbidden.
  static bool isWorshipOrProtectedRoute(String route) {
    final clean = Uri.tryParse(route)?.path ?? route;
    if (clean.startsWith('/child')) return true;
    if (clean.startsWith('/welcome')) return true;
    if (clean.startsWith('/tools/prayer') ||
        clean.startsWith('/tools/qibla') ||
        clean.startsWith('/tools/quran') ||
        clean.startsWith('/tools/adhkar') ||
        clean.startsWith('/tools/tasbih') ||
        clean.startsWith('/tools/hifz') ||
        clean.startsWith('/tools/ramadan') ||
        clean.startsWith('/tools/reliability') ||
        clean.startsWith('/tools/hijri') ||
        clean == '/today' ||
        clean.startsWith('/today/')) {
      return true;
    }
    return !allowedNonWorshipRoutes.contains(clean);
  }

  /// Resolves current UMP consent state, forcing `childZeroCalls` in Child Mode.
  static AdConsentStatus consentStatus(Data state) {
    if (state['age'] == 'child') return AdConsentStatus.childZeroCalls;
    final raw = state['adConsent'] as String?;
    for (final v in AdConsentStatus.values) {
      if (v.name == raw) return v;
    }
    return AdConsentStatus.unknown;
  }

  /// Checks whether [nowUtc] sits inside `[prayer, prayer + 15m]` or Ramadan
  /// `[Suhoor ± 30m] / [Iftar ± 30m]`.
  static bool isSacredTimeWindow(Agenda agenda, Data state, DateTime nowUtc) {
    final local = tz.TZDateTime.fromMillisecondsSinceEpoch(
      agenda.zone,
      nowUtc.millisecondsSinceEpoch,
    );
    final day = civil(local);
    for (final p in prayers) {
      final start = agenda.prayer(p, day);
      if (start == null) continue;
      if (!local.isBefore(start) &&
          local.isBefore(start.add(const Duration(minutes: 15)))) {
        return true;
      }
    }
    if (state['ramadan'] == true) {
      for (final meal in const ['Suhoor', 'Iftar']) {
        final t = agenda.prayer(meal, day);
        if (t == null) continue;
        if (local.difference(t).inMinutes.abs() <= 30) {
          return true;
        }
      }
    }
    return false;
  }

  /// Evaluates whether a banner/native ad slot may render on [route] right now.
  static bool canShowBannerOrNative({
    required String route,
    required Data state,
    required Agenda agenda,
    required DateTime nowUtc,
    AdFormat format = AdFormat.banner,
  }) {
    // Hard interstitial lock at launch (§9.4, D18).
    if (format != AdFormat.banner && format != AdFormat.native) return false;
    // Child Mode: zero ad SDK calls ever (§9.4 / Privacy Shield).
    if (state['age'] == 'child') return false;
    // Remote/local kill switch.
    if (state['adsKillSwitch'] == true) return false;
    // Rewarded, trial, paid, lifetime, or grace removes all ads cleanly.
    if (EntitlementEngine.resolve(state, nowUtc).adsRemoved) return false;
    // Excused mode pauses ads across sacred / rest days.
    final excusedUntil = state['excusedUntil'] as String?;
    if (state['pause'] != null ||
        (excusedUntil != null && iso(nowUtc).compareTo(excusedUntil) <= 0)) {
      return false;
    }
    // Utility banners blocked on worship / protected / Today routes.
    if (isWorshipOrProtectedRoute(route)) return false;
    // Utility banners blocked inside prayer or Ramadan meal windows.
    if (isSacredTimeWindow(agenda, state, nowUtc)) return false;
    return true;
  }

  /// Evaluates whether the optional user-initiated rewarded ad pass can run.
  static bool canOfferRewardedAd({
    required Data state,
    required DateTime nowUtc,
  }) {
    if (state['age'] == 'child') return false;
    if (state['adsKillSwitch'] == true) return false;
    final snap = EntitlementEngine.resolve(state, nowUtc);
    if (snap.status == EntitlementStatus.paid ||
        snap.status == EntitlementStatus.lifetime ||
        snap.status == EntitlementStatus.trial) {
      return false;
    }
    return snap.rewardCanClaimToday;
  }

  /// Safe SDK dispatch: guarantees ZERO calls reach [adapter] when blocked or
  /// in Child Mode.
  static Future<bool> requestBannerIfAllowed({
    required AdSdkAdapter adapter,
    required String route,
    required Data state,
    required Agenda agenda,
    required DateTime nowUtc,
  }) async {
    if (!canShowBannerOrNative(
      route: route,
      state: state,
      agenda: agenda,
      nowUtc: nowUtc,
    )) {
      return false;
    }
    final consent = consentStatus(state);
    await adapter.initialize(childDirected: false);
    return adapter.loadBanner(
      route,
      nonPersonalized: consent != AdConsentStatus.personalizedAllowed,
    );
  }
}
