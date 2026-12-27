import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:life/core/domain.dart';
import 'package:life/core/solar_prayer.dart';
import 'package:life/core/widgets_bridge.dart';
import 'package:timezone/data/latest_all.dart';

void main() {
  initializeTimeZones();

  test('P1-14 widget snapshot updates across prayers, rollover & DST zone', () {
    final table = buildEstimatedTable(
      city: 'Ahmedabad',
      startDay: DateTime.utc(2026, 12, 26),
      methodId: 'karachi',
      hanafi: true,
      daysCount: 5,
    );
    final state = <String, dynamic>{
      'city': 'Ahmedabad',
      'zone': 'Asia/Kolkata',
      'table': table,
      'widgetDate': true,
      'quranLastRead': {'surah': 18, 'ayah': 10, 'name': 'Al-Kahf'},
    };
    final agenda = Agenda(state);

    // 04:00 IST -> UTC 22:30 prev day -> before Fajr
    final morningSnap = buildWidgetSnapshot(
      agenda,
      state,
      DateTime.utc(2026, 12, 26, 22, 30),
    );
    expect(morningSnap.nextPrayerName, 'Fajr');
    expect(morningSnap.adhkarRoute, '/tools/adhkar/0');
    expect(morningSnap.quranRoute, '/tools/quran/18?ayah=10');
    expect(morningSnap.showDate, true);

    // Late night 23:30 IST -> 18:00 UTC -> rolls to tomorrow's Fajr
    final lateSnap = buildWidgetSnapshot(
      agenda,
      state,
      DateTime.utc(2026, 12, 27, 18, 0),
    );
    expect(lateSnap.nextPrayerName, 'Fajr');
    expect(lateSnap.adhkarRoute, '/tools/adhkar/1');
    expect(lateSnap.countdown, startsWith('in '));
  });

  test('P1-14 deep link validation & notification actions', () async {
    expect(allowedWidgetDeepLink('/tools/prayer'), '/tools/prayer');
    expect(
      allowedWidgetDeepLink('/tools/quran/18?ayah=5'),
      '/tools/quran/18?ayah=5',
    );
    expect(allowedWidgetDeepLink('/tools/quran/999'), isNull);
    expect(allowedWidgetDeepLink('https://evil.com'), isNull);

    final table = buildEstimatedTable(
      city: 'London',
      startDay: DateTime.utc(2026, 3, 28),
      methodId: 'mwl',
      hanafi: false,
      daysCount: 5,
    );
    final state = <String, dynamic>{
      'city': 'London',
      'zone': 'Europe/London',
      'table': table,
    };
    final agenda = Agenda(state);
    final changed = applyNotificationAction(
      state,
      'mark_done:123',
      agenda: agenda,
      nowUtc: DateTime.utc(2026, 3, 29, 13, 0),
    );
    expect(changed, true);
    expect((state['prayerLog'] as Map)['2026-03-29'], isNonZero);

    // Verify MethodChannel bridge contract with mock handler.
    TestWidgetsFlutterBinding.ensureInitialized();
    const ch = MethodChannel('life/device_test');
    final recorded = <String, Object?>{};
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(ch, (call) async {
          recorded[call.method] = call.arguments;
          if (call.method == 'syncWidget') return true;
          if (call.method == 'consumePending') {
            return {
              'route': '/tools/adhkar/0',
              'actions': ['mark_done:1'],
            };
          }
          return null;
        });

    expect(
      await syncHomeWidget(
        agenda,
        state,
        DateTime.utc(2026, 3, 29, 13, 0),
        channel: ch,
      ),
      true,
    );
    expect((recorded['syncWidget'] as Map)['cityLabel'], 'London');

    final pending = await consumeNativePending(channel: ch);
    expect(pending.route, '/tools/adhkar/0');
    expect(pending.actions, ['mark_done:1']);
  });
}
