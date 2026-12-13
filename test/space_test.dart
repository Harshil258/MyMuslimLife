import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:life/core/store.dart';
import 'package:life/main.dart';
import 'package:material_ui/material_ui.dart';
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
    'W01-W04 My space check-in, encrypted journal CRUD/search, and quiet timer',
    (t) async {
      t.view.physicalSize = const Size(320, 760);
      t.view.devicePixelRatio = 1;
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
      await _tap(t, 'My space');

      // W01: Private check-in & 7-day history
      await _tap(t, 'Calm');
      expect(life.data['checkin']?['mood'], 0);
      expect((life.data['checkins'] as Map).length, 1);

      // W02 + W03: Private journal
      await _tap(t, 'Private journal');
      expect(find.text('No entries yet'), findsOneWidget);

      await _tap(t, 'Add activity');
      await t.enterText(find.byType(TextField).at(0), 'Evening reflection');
      await t.enterText(
        find.byType(TextField).at(1),
        'Grateful for a quiet day.',
      );
      await t.pumpAndSettle();
      await _tap(t, 'Save');

      expect((life.data['journal'] as List).length, 1);
      expect(find.text('Evening reflection'), findsOneWidget);

      // Search filter
      await t.enterText(find.byType(TextField).first, 'nonexistent');
      await t.pumpAndSettle();
      expect(find.text('No entries yet'), findsOneWidget);
      await t.enterText(find.byType(TextField).first, 'reflection');
      await t.pumpAndSettle();
      await t.scrollUntilVisible(
        find.text('Evening reflection'),
        200,
        scrollable: find.byType(Scrollable).last,
      );
      expect(find.text('Evening reflection'), findsOneWidget);

      // Delete entry
      await t.tap(find.byIcon(Icons.delete_outline).first);
      await t.pumpAndSettle();
      await _tap(t, 'Continue');
      expect((life.data['journal'] as List).length, 0);

      // Back to /space -> W04 Quiet timer
      await t.pageBack();
      await t.pumpAndSettle();
      await _tap(t, 'Quiet timer');
      expect(find.text('03:00'), findsOneWidget);
      await _tap(t, '1 Minutes');
      expect(find.text('01:00'), findsOneWidget);
      expect(find.text('Vibration feedback'), findsOneWidget);
      await t.ensureVisible(find.text('Start').last);
      await t.tap(find.text('Start').last);
      await t.pump(const Duration(seconds: 2));
      expect(find.text('00:58'), findsOneWidget);
      await _tap(t, 'Stop');
      expect(find.text('01:00'), findsOneWidget);
    },
  );
}
