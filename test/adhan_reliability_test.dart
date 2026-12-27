import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:life/core/adhan_reliability.dart';
import 'package:life/core/solar_prayer.dart';
import 'package:life/core/store.dart';
import 'package:life/main.dart';
import 'package:timezone/data/latest_all.dart';

import 'ui_test.dart' show mount, tap;

void main() {
  initializeTimeZones();

  test(
    'oemBatteryGuidanceFor returns tailored steps for major Android OEMs',
    () {
      expect(oemBatteryGuidanceFor('realme').oemLabel, contains('Realme'));
      expect(oemBatteryGuidanceFor('OPPO').oemLabel, contains('Realme'));
      expect(oemBatteryGuidanceFor('Xiaomi').oemLabel, contains('Xiaomi'));
      expect(oemBatteryGuidanceFor('samsung').oemLabel, contains('Samsung'));
      expect(oemBatteryGuidanceFor('vivo').oemLabel, contains('Vivo'));
      expect(oemBatteryGuidanceFor('OnePlus').oemLabel, contains('OnePlus'));
      expect(oemBatteryGuidanceFor(null).oemLabel, 'Android');
    },
  );

  test('AdhanHealthSnapshot and ScheduledAlarmRegistry track health state', () {
    const registry = ScheduledAlarmRegistry(
      entries: [
        ScheduledAlarmEntry(
          epochMs: 1700000000000,
          channelMode: 0,
          exactRequested: true,
        ),
      ],
      nativeCount: 1,
    );
    expect(registry.hasUpcoming, true);
    expect(registry.plannedCount, 1);

    final healthy = AdhanHealthSnapshot(
      notificationsAllowed: true,
      exactAlarmAllowed: true,
      ignoringBatteryOptimizations: true,
      oemGuide: oemBatteryGuidanceFor('realme'),
      registry: registry,
    );
    expect(healthy.allCoreHealthy, true);

    final degraded = AdhanHealthSnapshot(
      notificationsAllowed: true,
      exactAlarmAllowed: false,
      ignoringBatteryOptimizations: false,
      oemGuide: oemBatteryGuidanceFor('realme'),
      registry: registry,
    );
    expect(degraded.allCoreHealthy, false);
  });

  test(
    'P1-04 buildHealthChecks attaches fix labels to every unhealthy state',
    () {
      final checks = buildHealthChecks(
        notificationsAllowed: false,
        exactAlarmAllowed: false,
        ignoringBattery: false,
        hasCity: false,
        hasPrayerTable: false,
        hasUpcomingAlert: false,
        oemGuide: oemBatteryGuidanceFor('realme'),
      );
      expect(checks, hasLength(6));
      expect(checks.every((c) => !c.healthy && c.fixLabel != null), true);

      final allGood = buildHealthChecks(
        notificationsAllowed: true,
        exactAlarmAllowed: true,
        ignoringBattery: true,
        hasCity: true,
        hasPrayerTable: true,
        hasUpcomingAlert: true,
        oemGuide: oemBatteryGuidanceFor('realme'),
      );
      expect(allGood.every((c) => c.healthy && c.fixLabel == null), true);
    },
  );

  testWidgets(
    'P1-04 Reliability Centre renders fixes, honesty note, and records test alert',
    (t) async {
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(native, (call) async {
        if (call.method == 'diagnose') return false;
        if (call.method == 'alarmAccess') return false;
        if (call.method == 'batteryStatus') {
          return {
            'manufacturer': 'realme',
            'ignoringBatteryOptimizations': false,
            'scheduledCount': 0,
            'deliveredCount': 1,
          };
        }
        if (call.method == 'test') return true;
        return true;
      });
      addTearDown(() => messenger.setMockMethodCallHandler(native, null));

      final life = Life(
        initial()..addAll({
          'stage': 8,
          'age': 'adult',
          'city': 'Ahmedabad',
          'lang': 'en',
          'table': buildEstimatedTable(
            city: 'Ahmedabad',
            startDay: DateTime.utc(2026, 12, 26),
            methodId: 'karachi',
            hanafi: true,
            daysCount: 5,
          ),
        }),
      )..clock = () => DateTime.utc(2026, 12, 27, 6);

      await mount(t, life);
      await tap(t, 'Tools');
      await tap(t, 'Adhan health check');
      expect(
        GoRouter.of(
          t.element(find.byType(PageViewLife)),
        ).routerDelegate.currentConfiguration.matches.last.matchedLocation,
        '/tools/reliability',
      );
      expect(
        find.textContaining('Delivery is never guaranteed'),
        findsOneWidget,
      );
      expect(find.text('Open notification settings'), findsOneWidget);
      expect(find.text('Allow exact alarms'), findsOneWidget);
      expect(find.text('Fix battery setting'), findsOneWidget);

      await t.scrollUntilVisible(
        find.text('Run test reminder'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await t.pumpAndSettle();
      await tap(t, 'Run test reminder');
      expect(life.data['adhanTest']?['ok'], true);
      expect(
        find.textContaining('Last test reminder: Triggered'),
        findsOneWidget,
      );
    },
  );
}
