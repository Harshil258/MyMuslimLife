import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:life/core/ads_guard.dart';
import 'package:life/core/domain.dart';
import 'package:life/core/entitlement.dart';
import 'package:life/core/solar_prayer.dart';
import 'package:life/core/store.dart';
import 'package:life/main.dart';
import 'package:timezone/data/latest_all.dart';

import 'ui_test.dart' show mount, tap;

void main() {
  initializeTimeZones();

  group('P1-21 EntitlementEngine state machine', () {
    test(
      'trial -> rewarded (1/day, <=48h bank, <=3/wk) -> paid -> grace -> lifetime -> tamper',
      () {
        var now = DateTime.utc(2026, 12, 27, 8, 0);
        final x = initial();

        // Free initially, trial eligible.
        var snap = EntitlementEngine.resolve(x, now);
        expect(snap.status, EntitlementStatus.free);
        expect(snap.adsRemoved, false);
        expect(snap.trialEligible, true);

        // Start 4-day no-card trial (only once).
        expect(EntitlementEngine.startNoCardTrial(x, now), true);
        expect(EntitlementEngine.startNoCardTrial(x, now), false);
        snap = EntitlementEngine.resolve(x, now);
        expect(snap.status, EntitlementStatus.trial);
        expect(snap.adsRemoved, true);

        // Day +5: trial expired -> back to free, eligible for rewarded pass.
        now = now.add(const Duration(days: 5));
        snap = EntitlementEngine.resolve(x, now);
        expect(snap.status, EntitlementStatus.free);
        expect(snap.trialEligible, false);

        // Rewarded day 1: +24h, cannot claim a second time same UTC date.
        expect(EntitlementEngine.claimRewardedDay(x, now), true);
        expect(EntitlementEngine.claimRewardedDay(x, now), false);
        expect(
          EntitlementEngine.resolve(x, now).status,
          EntitlementStatus.rewarded,
        );

        // Day +6 (next day): claim 2nd rewarded day (bank stays <= 48h).
        now = now.add(const Duration(days: 1));
        expect(EntitlementEngine.claimRewardedDay(x, now), true);
        expect(
          EntitlementEngine.resolve(x, now).bankedRewardHours,
          lessThanOrEqualTo(48),
        );

        // Day +7: claim 3rd -> hits 3/week limit, 4th denied inside rolling 7d.
        now = now.add(const Duration(days: 1));
        expect(EntitlementEngine.claimRewardedDay(x, now), true);
        now = now.add(const Duration(days: 1));
        expect(EntitlementEngine.claimRewardedDay(x, now), false);

        // Paid Monthly -> Grace (72h offline) -> Reconciled expired back to Free.
        EntitlementEngine.activatePurchase(x, PlanSku.monthly59, now);
        expect(
          EntitlementEngine.resolve(x, now).status,
          EntitlementStatus.paid,
        );
        EntitlementEngine.reconcileStorePurchase(
          x,
          PlanSku.monthly59,
          now.subtract(const Duration(hours: 10)),
          now,
          inGrace: true,
        );
        expect(
          EntitlementEngine.resolve(x, now).status,
          EntitlementStatus.grace,
        );
        expect(EntitlementEngine.resolve(x, now).adsRemoved, true);

        EntitlementEngine.reconcileStorePurchase(
          x,
          PlanSku.monthly59,
          now.subtract(const Duration(days: 5)),
          now,
          inGrace: true,
        );
        expect(
          EntitlementEngine.resolve(x, now).status,
          EntitlementStatus.free,
        );

        // Clock rollback tamper defense blocks new freebies.
        EntitlementEngine.startNoCardTrial(
          x,
          now.subtract(const Duration(days: 20)),
        );
        expect(
          EntitlementEngine.resolve(
            x,
            now.subtract(const Duration(days: 20)),
          ).clockTamperDetected,
          true,
        );

        // Founding Lifetime permanently removes ads.
        EntitlementEngine.activatePurchase(x, PlanSku.lifetime259, now);
        expect(
          EntitlementEngine.resolve(x, now).status,
          EntitlementStatus.lifetime,
        );
        expect(EntitlementEngine.resolve(x, now).adsRemoved, true);
      },
    );
  });

  group('P1-20 Zero-in-worship & child zero-SDK-call guardrails', () {
    test(
      'interstitials locked off, worship routes & sacred windows blocked',
      () {
        expect(AdPlacementGuard.interstitialAllowedAtLaunch, false);

        final table = buildEstimatedTable(
          city: 'Ahmedabad',
          startDay: DateTime.utc(2027, 2, 18),
          methodId: 'karachi',
          hanafi: true,
          daysCount: 5,
        );
        final state = initial()
          ..['age'] = 'adult'
          ..['city'] = 'Ahmedabad'
          ..['zone'] = 'Asia/Kolkata'
          ..['table'] = table;
        final agenda = Agenda(state);

        // Pick a clear non-prayer time (10:00 AM IST -> 04:30 UTC).
        final safeTime = DateTime.utc(2027, 2, 18, 4, 30);

        // EVERY worship/protected route MUST have zero ads across all states!
        const worshipRoutes = [
          '/today',
          '/today/edit',
          '/today/adapt',
          '/welcome',
          '/child/today',
          '/tools/prayer',
          '/tools/qibla',
          '/tools/quran',
          '/tools/quran/18?ayah=5',
          '/tools/adhkar',
          '/tools/adhkar/27',
          '/tools/tasbih',
          '/tools/hifz',
          '/tools/ramadan',
          '/tools/reliability',
          '/tools/hijri',
          '/plan/focus',
          '/space',
          '/space/journal',
        ];
        for (final r in worshipRoutes) {
          expect(
            AdPlacementGuard.canShowBannerOrNative(
              route: r,
              state: state,
              agenda: agenda,
              nowUtc: safeTime,
            ),
            false,
            reason: 'Worship/protected route $r must NEVER allow ads',
          );
        }

        // Utility route allowed only outside sacred windows when free adult.
        expect(
          AdPlacementGuard.canShowBannerOrNative(
            route: '/tools',
            state: state,
            agenda: agenda,
            nowUtc: safeTime,
          ),
          true,
        );
        // Interstitial rejected even on utility route!
        expect(
          AdPlacementGuard.canShowBannerOrNative(
            route: '/tools',
            state: state,
            agenda: agenda,
            nowUtc: safeTime,
            format: AdFormat.rewarded,
          ),
          false,
        );

        // Prayer window [Dhuhr, Dhuhr + 15m] blocks utility routes too.
        final dhuhrMin = (table['days'] as Map)['2027-02-18']['Dhuhr'] as int;
        final dhuhrUtc = DateTime.utc(
          2027,
          2,
          18,
          0,
          0,
        ).add(Duration(minutes: dhuhrMin - 330 + 5));
        expect(
          AdPlacementGuard.canShowBannerOrNative(
            route: '/tools',
            state: state,
            agenda: agenda,
            nowUtc: dhuhrUtc,
          ),
          false,
        );

        // Ramadan Suhoor ± 30m blocks utility routes.
        state['ramadan'] = true;
        final suhoorMin = (table['days'] as Map)['2027-02-18']['Suhoor'] as int;
        final suhoorUtc = DateTime.utc(
          2027,
          2,
          18,
          0,
          0,
        ).add(Duration(minutes: suhoorMin - 330 - 10));
        expect(
          AdPlacementGuard.canShowBannerOrNative(
            route: '/tools',
            state: state,
            agenda: agenda,
            nowUtc: suhoorUtc,
          ),
          false,
        );

        // Kill switch stops all ads everywhere.
        state['ramadan'] = false;
        state['adsKillSwitch'] = true;
        expect(
          AdPlacementGuard.canShowBannerOrNative(
            route: '/tools',
            state: state,
            agenda: agenda,
            nowUtc: safeTime,
          ),
          false,
        );
      },
    );

    test('Child Mode makes ZERO SDK calls across all routes', () async {
      final adapter = NoopAdSdkAdapter();
      final table = buildEstimatedTable(
        city: 'Ahmedabad',
        startDay: DateTime.utc(2027, 2, 18),
        methodId: 'karachi',
        hanafi: true,
        daysCount: 3,
      );
      final childState = initial()
        ..['age'] = 'child'
        ..['city'] = 'Ahmedabad'
        ..['zone'] = 'Asia/Kolkata'
        ..['table'] = table;
      final agenda = Agenda(childState);
      final safeTime = DateTime.utc(2027, 2, 18, 4, 30);

      for (final r in ['/tools', '/plan/day', '/settings', '/account/plus']) {
        final shown = await AdPlacementGuard.requestBannerIfAllowed(
          adapter: adapter,
          route: r,
          state: childState,
          agenda: agenda,
          nowUtc: safeTime,
        );
        expect(shown, false);
      }
      expect(adapter.callLog, isEmpty);
      expect(
        AdPlacementGuard.canOfferRewardedAd(
          state: childState,
          nowUtc: safeTime,
        ),
        false,
      );
    });
  });

  group('P1-17 v3 Paywall funnel widget test', () {
    testWidgets(
      'shows ₹39/₹59/₹159/₹259 prices, per-month math, trial & rewarded day',
      (t) async {
        final life = Life(
          initial()..addAll({'stage': 8, 'age': 'adult', 'lang': 'en'}),
        )..clock = () => DateTime.utc(2026, 12, 27, 9, 0);

        await mount(t, life);
        final router = GoRouter.of(t.element(find.byType(PageViewLife)));
        router.go('/account/plus');
        await t.pumpAndSettle();

        expect(find.text('₹39 / week'), findsOneWidget);
        expect(find.text('₹59 / month'), findsOneWidget);
        expect(find.text('₹159 / year'), findsOneWidget);
        expect(find.text('₹259 once'), findsOneWidget);
        expect(find.textContaining('₹13.25 / mo equivalent'), findsOneWidget);
        expect(find.text('Restore purchases'), findsOneWidget);

        await tap(t, 'Start 4-day free trial (No card needed)');
        expect(
          EntitlementEngine.resolve(life.data, life.clock()).status,
          EntitlementStatus.trial,
        );

        router.go('/tools');
        await t.pumpAndSettle();
        expect(find.textContaining('Light utility banner slot'), findsNothing);
        await tap(t, 'Prayer times');
        expect(find.textContaining('Light utility banner slot'), findsNothing);
      },
    );

    testWidgets(
      'non-worship utility banner appears only outside worship/trial for adults',
      (t) async {
        final table = buildEstimatedTable(
          city: 'Ahmedabad',
          startDay: DateTime.utc(2027, 2, 18),
          methodId: 'karachi',
          hanafi: true,
          daysCount: 3,
        );
        final life = Life(
          initial()..addAll({
            'stage': 8,
            'age': 'adult',
            'city': 'Ahmedabad',
            'lang': 'en',
            'table': table,
            'prayerLog': {'2027-02-18': 1},
          }),
        )..clock = () => DateTime.utc(2027, 2, 18, 4, 30);

        await mount(t, life);
        await tap(t, 'Tools');
        expect(
          find.textContaining('Light utility banner slot'),
          findsOneWidget,
        );
        await tap(t, 'Prayer times');
        expect(find.textContaining('Light utility banner slot'), findsNothing);
      },
    );
  });
}
