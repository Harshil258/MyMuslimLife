import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:life/core/store.dart';
import 'package:life/design/components.dart';
import 'package:life/design/icons.dart';
import 'package:timezone/data/latest_all.dart';

import '../test/ui_test.dart' show mount, tap;

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  initializeTimeZones();

  Life guest() => Life(
    initial()
      ..addAll({'stage': 8, 'age': 'adult', 'city': 'London', 'lang': 'en'}),
  );

  testWidgets('Private pause durations and cancel', (t) async {
    final life = guest();
    await mount(t, life);
    await tap(t, 'Adjust your day');
    for (final duration in ['1 Hour', '4 Hours', '12 Hours', '24 Hours']) {
      await tap(t, duration);
      await tap(t, 'Cancel');
      expect(life.data['pause'], isNull);
      await tap(t, duration);
      await tap(t, 'Continue');
      expect(life.data['pause'], isNotNull);
      await tap(t, 'Restore');
      expect(life.data['pause'], isNull);
    }
  });

  testWidgets('Focus presets, pause and cancel reset', (t) async {
    final life = guest();
    await mount(t, life);
    await tap(t, 'Focus');
    for (final minutes in [5, 15, 45, 25]) {
      await tap(t, '$minutes Minutes');
      expect(life.data['total'], minutes * 60);
    }
    await tap(t, 'Start');
    await tap(t, 'Pause');
    await tap(t, 'Reset');
    await tap(t, 'Cancel');
    expect(life.data['left'], greaterThan(0));
  });

  testWidgets('Qibla live sensor, help and city dialog', (t) async {
    final life = guest();
    await mount(t, life);
    await tap(t, 'Tools');
    await tap(t, 'Qibla');
    await tap(t, 'Live compass');
    await tap(t, 'Stop');
    await tap(t, 'Help and privacy');
    expect(find.byType(LifeDialog), findsOneWidget);
    await tap(t, 'Cancel');
    await tap(t, 'Choose a city');
    await tap(t, 'Cancel');
    expect(life.data['city'], 'London');
  });

  testWidgets('Settings appearance, channels, help and cancellation', (
    t,
  ) async {
    final life = guest();
    await mount(t, life);
    await t.tap(
      find.byWidgetPredicate(
        (w) => w is LifeIcon && w.id == LifeIconId.settings,
      ),
    );
    await t.pumpAndSettle();
    await tap(t, 'Help and privacy');
    await tap(t, 'Cancel');
    for (final name in ['High contrast', 'Reduce motion', 'Dark theme']) {
      await tap(t, name);
      await tap(t, name);
    }
    for (final (index, name) in ['Simple', 'Standard', 'Expressive'].indexed) {
      await tap(t, name);
      expect(life.data['style'], index);
    }
    for (final (index, name) in ['Sound', 'Vibrate', 'Silent'].indexed) {
      await tap(t, name);
      expect(life.data['channel'], index);
    }
    await tap(t, 'Quiet hours');
    expect(find.byType(LifeDialog), findsOneWidget);
    await tap(t, 'Cancel');
    expect(life.data['quiet'], isNull);
    await tap(t, 'Erase all local data?');
    await tap(t, 'Cancel');
    expect(life.data['stage'], 8);
  });

  testWidgets('Hijri offsets, previous and next day', (t) async {
    final life = guest();
    await mount(t, life);
    await tap(t, 'Tools');
    await tap(t, 'Hijri calendar');
    for (final icon in [LifeIconId.chevronLeft, LifeIconId.chevronRight]) {
      await t.tap(
        find.byWidgetPredicate((w) => w is LifeIcon && w.id == icon).first,
      );
      await t.pumpAndSettle();
    }
    for (final (index, label) in ['−2', '−1', '0', '+1', '+2'].indexed) {
      await tap(t, label);
      await tap(t, 'Continue');
      expect(life.data['adjust'], index - 2);
    }
  });
}
