import 'ui_test.dart' show mount;
import 'package:flutter_test/flutter_test.dart';
import 'package:life/core/store.dart';
import 'package:life/main.dart';
import 'package:flutter/widgets.dart';
import 'package:life/design/components.dart';
import 'package:life/design/icons.dart';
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

  testWidgets('Journal protects edits on back and failed saves', (t) async {
    final life = Life(initial()..['stage'] = 8);
    await mount(t, life);
    await _tap(t, 'Tools');
    await _tap(t, 'My space');
    await _tap(t, 'Private journal');
    await _tap(t, 'Add activity');
    await t.enterText(find.byType(LifeField).last, 'Keep this draft');
    FocusManager.instance.primaryFocus?.unfocus();
    await t.pumpAndSettle();
    await t.tap(find.byType(LifeBackButton).first);
    await t.pumpAndSettle();
    expect(find.text('Discard changes?'), findsOneWidget);
    await _tap(t, 'Cancel');
    life.writing = true;
    await _tap(t, 'Save');
    expect(find.text('Keep this draft'), findsOneWidget);
    expect(life.data['journal'], isEmpty);
    life.writing = false;
    await _tap(t, 'Save');
    expect(life.data['journal'].single['body'], 'Keep this draft');
    expect(find.byType(JournalEditor), findsNothing);
  });

  testWidgets(
    'W01-W04 My space check-in, encrypted journal CRUD/search, and quiet timer',
    (t) async {
      final life = Life(
        initial()
          ..['stage'] = 8
          ..['city'] = 'London'
          ..['zone'] = 'Europe/London',
      );
      await mount(t, life);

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
      await t.enterText(find.byType(LifeField).at(0), 'Evening reflection');
      await t.enterText(
        find.byType(LifeField).at(1),
        'Grateful for a quiet day.',
      );
      await t.pumpAndSettle();
      await _tap(t, 'Save');

      expect((life.data['journal'] as List).length, 1);
      expect(find.text('Evening reflection'), findsOneWidget);

      // Search filter
      await t.enterText(find.byType(LifeField).first, 'nonexistent');
      await t.pumpAndSettle();
      expect(find.text('No entries yet'), findsOneWidget);
      await t.enterText(find.byType(LifeField).first, 'reflection');
      await t.pumpAndSettle();
      await t.scrollUntilVisible(
        find.text('Evening reflection'),
        200,
        scrollable: find.byType(Scrollable).last,
      );
      expect(find.text('Evening reflection'), findsOneWidget);

      // Delete entry
      await t.tap(
        find
            .byWidgetPredicate(
              (w) => w is LifeIcon && w.id == LifeIconId.delete,
            )
            .first,
      );
      await t.pumpAndSettle();
      await _tap(t, 'Delete');
      expect((life.data['journal'] as List).length, 0);

      // Back to /space -> W04 Quiet timer
      await t.tap(find.byType(LifeBackButton).first);
      await t.pumpAndSettle();
      await _tap(t, 'Quiet timer');
      expect(find.text('03:00'), findsOneWidget);
      await _tap(t, '1 Minute');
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
