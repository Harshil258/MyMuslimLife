import 'package:material_ui/material_ui.dart';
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
      await t.enterText(find.byType(TextField).last, '12');
      await t.pumpAndSettle();
      await _tap(t, 'Save');
      expect(find.text('1 / 12'), findsOneWidget);

      await _tap(t, 'SubhanAllah');
      expect(life.data['tasbih']['phrase'], 'SubhanAllah');

      await _tap(t, 'Reset');
      expect(find.text('Reset counter to zero?'), findsOneWidget);
      await _tap(t, 'Continue');

      expect(find.text('0 / 12'), findsOneWidget);
      expect(life.data['tasbih']['count'], 0);
    },
  );
}
