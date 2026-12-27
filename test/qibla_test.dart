import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:life/core/domain.dart';
import 'package:life/core/store.dart';
import 'package:timezone/data/latest_all.dart';

import 'ui_test.dart' show mount, tap;

void main() {
  initializeTimeZones();

  test('bearing calculates offline Qibla direction from saved cities', () {
    final amd = cities['Ahmedabad']!;
    final lon = cities['London']!;
    expect(bearing(amd.$2, amd.$3), inInclusiveRange(265.0, 285.0));
    expect(bearing(lon.$2, lon.$3), inInclusiveRange(115.0, 125.0));
  });

  testWidgets('P1-05 Qibla no-city state explains and offers city selection', (
    t,
  ) async {
    final life = Life(
      initial()..addAll({'stage': 8, 'age': 'adult', 'lang': 'en'}),
    );
    await mount(t, life);
    await tap(t, 'Tools');
    await tap(t, 'Qibla');
    expect(
      find.textContaining(
        'Choose a city below so My Muslim Life can calculate',
      ),
      findsOneWidget,
    );
    await tap(t, 'London');
    expect(life.data['city'], 'London');
    expect(find.textContaining('Manual city fallback'), findsOneWidget);
  });

  testWidgets('P1-05 Qibla surfaces low-confidence and calibration guidance', (
    t,
  ) async {
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockStreamHandler(
      const EventChannel('life/heading'),
      MockStreamHandler.inline(
        onListen: (args, events) {
          // Simulate magnetic interference / uncalibrated sensor (null event).
          events.success(null);
        },
      ),
    );
    addTearDown(
      () => messenger.setMockStreamHandler(
        const EventChannel('life/heading'),
        null,
      ),
    );

    final life = Life(
      initial()..addAll({
        'stage': 8,
        'age': 'adult',
        'city': 'Ahmedabad',
        'lang': 'en',
      }),
    );
    await mount(t, life);
    await tap(t, 'Tools');
    await tap(t, 'Qibla');
    expect(find.textContaining('Manual city fallback'), findsOneWidget);

    await tap(t, 'Live compass');
    expect(find.textContaining('Low confidence'), findsOneWidget);
    expect(find.textContaining('figure-8'), findsOneWidget);
  });
}
