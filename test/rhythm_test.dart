import 'package:life/design/components.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:life/design/icons.dart';
import 'package:life/core/store.dart';
import 'package:timezone/data/latest_all.dart';
import 'ui_test.dart' show mount, tap;

Life evening() => Life(
  initial()..addAll({
    'stage': 8,
    'age': 'adult',
    'city': 'London',
    'lang': 'en',
    'struggle': 'fajr',
    'table': {
      'source': 'Synthetic',
      'version': 'test',
      'days': {
        '2026-03-28': {'Fajr': 300, 'Isha': 1140},
        '2026-03-29': {'Fajr': 300},
      },
    },
  }),
)..clock = () => DateTime.utc(2026, 3, 28, 20, 15);

void main() {
  initializeTimeZones();
  testWidgets('Illustrated check-ins remain reversible and independent', (
    t,
  ) async {
    final life = evening();
    await mount(t, life);
    final checks = find.byType(PrayerChecks);
    for (final (name, expected) in [('Fajr', 1), ('Isha', 17), ('Fajr', 16)]) {
      final control = find.descendant(of: checks, matching: find.text(name));
      await t.ensureVisible(control);
      await t.pumpAndSettle();
      await t.tap(control);
      await t.pumpAndSettle();
      expect(t.widget<PrayerChecks>(checks).mask, expected);
      expect(life.data['prayerLog']['2026-03-28'], expected);
    }
  });

  testWidgets('Tomorrow opens the right day and sleep accounts for DST', (
    t,
  ) async {
    final life = evening();
    await mount(t, life);
    await tap(t, 'Next prayer · Fajr');
    await tap(t, 'Plan sleep before Fajr');
    // 05:00 BST minus eight elapsed hours is 20:00 GMT.
    expect(find.text('8:00 PM'), findsOneWidget);
    expect(find.textContaining('This bedtime has passed'), findsOneWidget);
    await t.tap(find.bySemanticsLabel('Hours of sleep −1'));
    await t.pumpAndSettle();
    expect(find.text('9:00 PM'), findsOneWidget);
    expect(find.textContaining('This bedtime has passed'), findsNothing);
    expect(find.textContaining('No alarm will be set'), findsOneWidget);
    expect(life.desiredAlarms(), isEmpty);
  });
  testWidgets('No guessed bedtime without a reviewed source', (t) async {
    final life = evening()..data.remove('table');
    await mount(t, life, scale: 2);
    expect(find.text('No upcoming times'), findsOneWidget);
    expect(find.text('Plan sleep before Fajr'), findsNothing);
    await tap(t, 'Prayer times');
    expect(find.text('Import reviewed timetable'), findsOneWidget);
  });
  testWidgets('Diagnostics checks the planned prayer channel separately', (
    t,
  ) async {
    final life = evening();
    life.data['alerts'] = ['Fajr'];
    life.data['channels'] = {'Fajr': 1};
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    final checked = <int>[];
    messenger.setMockMethodCallHandler(native, (call) async {
      if (call.method == 'diagnose') {
        checked.add(call.arguments as int);
        return call.arguments == 0;
      }
      return true;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(native, null));
    await mount(t, life);
    await t.tap(
      find.byWidgetPredicate(
        (w) => w is LifeIcon && w.id == LifeIconId.settings,
      ),
    );
    await t.pumpAndSettle();
    await tap(t, 'Reminder diagnostics');
    expect(checked, [0, 1]);
    expect(find.text('Reminders blocked'), findsOneWidget);
    expect(find.textContaining('Planned reminders · 1'), findsOneWidget);
  });

  testWidgets(
    'Private pause hides check-ins and invitations omit prayer history',
    (t) async {
      final life = evening();
      life.data.addAll({
        'excusedFrom': '2026-03-28',
        'excusedUntil': '2026-03-30',
        'prayerLog': {'2026-03-28': 3},
      });
      await mount(t, life);
      expect(find.byType(PrayerChecks), findsNothing);
      expect(find.text('Plan sleep before Fajr'), findsNothing);
      expect(find.text('Private pause'), findsOneWidget);
      await tap(t, 'Invitation');
      expect(find.text('My Muslim Life'), findsOneWidget);
      expect(find.textContaining('/35'), findsNothing);
      expect(find.textContaining('/7'), findsNothing);
      // Excused mode still preserves the weekly rhythm reveal card without prayer check-ins.
      expect(find.textContaining('Weekly'), findsWidgets);
    },
  );

  testWidgets(
    'P1-07 weekly rhythm supports Quran/Dhikr, pace, never-miss-twice, and hide toggle',
    (t) async {
      final life = evening();
      life.data['prayerLog'] = {'2026-03-20': 1};
      await mount(t, life);

      await tap(t, 'Weekly · Private check-in');
      expect(find.textContaining('Never miss twice'), findsOneWidget);
      expect(find.textContaining('streak'), findsNothing);
      expect(find.textContaining('score'), findsNothing);

      await tap(t, 'Adhkar');
      expect(life.data['practiceLog']?['2026-03-28']?['dhikr'], true);

      await tap(t, 'Later');
      expect(life.data['practiceLog']?['2026-03-28']?['pace'], 'late');

      await tap(t, 'Hide rhythm');
      expect(life.data['hideRhythm'], true);
      expect(find.text('Hide rhythm'), findsNothing);
    },
  );
}
