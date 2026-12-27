import 'package:flutter/widgets.dart';
import 'package:life/core/solar_prayer.dart';
import 'package:life/design/components.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:life/core/store.dart';
import 'package:life/main.dart';
import 'package:timezone/data/latest_all.dart';

Future<void> _tap(WidgetTester t, String label) async {
  final f = find.text(label).last;
  await t.ensureVisible(f);
  await t.pumpAndSettle();
  await t.tap(f);
  await t.pumpAndSettle();
}

void main() {
  initializeTimeZones();

  testWidgets(
    'T09 remembrance counter increments, undoes, switches target, and resets',
    (t) async {
      if (t.binding is! LiveTestWidgetsFlutterBinding) {
        t.view.physicalSize = const Size(320, 760);
        t.view.devicePixelRatio = 1;
      }
      addTearDown(t.view.reset);

      final life = Life(
        initial()
          ..['stage'] = 8
          ..['city'] = 'London'
          ..['zone'] = 'Europe/London',
      );
      await t.pumpWidget(
        ProviderScope(
          overrides: [provider.overrideWith((_) => life)],
          child: const App(),
        ),
      );
      await t.pumpAndSettle();

      await _tap(t, 'Tools');
      await _tap(t, 'Remembrance counter');

      expect(find.text('0 / 33'), findsOneWidget);

      await _tap(t, 'Tap to count');
      await _tap(t, 'Tap to count');
      expect(find.text('2 / 33'), findsOneWidget);
      expect(life.data['tasbih']['count'], 2);

      await _tap(t, 'Undo');
      expect(find.text('1 / 33'), findsOneWidget);
      expect(life.data['tasbih']['count'], 1);

      await _tap(t, '99');
      expect(find.text('1 / 99'), findsOneWidget);

      await _tap(t, 'Custom target');
      await t.enterText(find.byType(LifeField).last, '12');
      await t.pumpAndSettle();
      await _tap(t, 'Save');
      expect(find.text('1 / 12'), findsOneWidget);

      await _tap(t, 'SubhanAllah');
      expect(life.data['tasbih']['phrase'], 'SubhanAllah');

      await _tap(t, 'Reset');
      expect(find.text('Reset counter to zero?'), findsOneWidget);
      await _tap(t, 'Reset');

      expect(find.text('0 / 12'), findsOneWidget);
      expect(life.data['tasbih']['count'], 0);

      // P1-11: Saved session & discreet mode & persisted undo across navigation.
      await _tap(t, 'Tap to count');
      await _tap(t, 'Save session (1)');
      expect((life.data['tasbih']['sessions'] as List), hasLength(1));
      await _tap(t, 'Discreet screen');
      expect(life.data['tasbih']['discreet'], true);
      expect(find.text('· 1 ·'), findsOneWidget);

      final back = find.byType(LifeBackButton).first;
      await t.ensureVisible(back);
      await t.pumpAndSettle();
      await t.tap(back);
      await t.pumpAndSettle();
      await _tap(t, 'Remembrance counter');
      await _tap(t, 'Undo');
      expect(life.data['tasbih']['count'], 0);
    },
  );

  testWidgets(
    'P1-11 Focus warns when session crosses upcoming prayer break and fits inside window',
    (t) async {
      if (t.binding is! LiveTestWidgetsFlutterBinding) {
        t.view.physicalSize = const Size(320, 760);
        t.view.devicePixelRatio = 1;
      }
      addTearDown(t.view.reset);

      // Next prayer ~12m away -> 25m focus triggers prayer-window guard.
      final now = DateTime.utc(
        2026,
        12,
        27,
        6,
        48,
      ); // 12:18 IST, Dhuhr ~12:36 IST
      final life = Life(
        initial()..addAll({
          'stage': 8,
          'age': 'adult',
          'city': 'Ahmedabad',
          'lang': 'en',
          'table': buildEstimatedTable(
            city: 'Ahmedabad',
            startDay: now.subtract(const Duration(days: 1)),
            methodId: 'karachi',
            hanafi: true,
            daysCount: 5,
          ),
        }),
      )..clock = () => now;

      await t.pumpWidget(
        ProviderScope(
          overrides: [provider.overrideWith((_) => life)],
          child: const App(),
        ),
      );
      await t.pumpAndSettle();

      await _tap(t, 'Tools');
      await _tap(t, 'Focus');

      expect(find.textContaining('crosses this prayer window'), findsOneWidget);
      await _tap(t, 'Start');
      // Must not start silently — asks confirmation first.
      expect(find.textContaining('Cross '), findsOneWidget);
      expect(life.data['end'], isNull);
      await _tap(t, 'Cancel');

      // Suggested fit button adjusts session cleanly inside prayer window.
      final fit = find.textContaining('Fit ').last;
      await t.ensureVisible(fit);
      await t.pumpAndSettle();
      await t.tap(fit);
      await t.pumpAndSettle();
      expect(find.textContaining('crosses this prayer window'), findsNothing);
      await _tap(t, 'Start');
      expect(life.data['end'], isNotNull);
    },
  );
}
