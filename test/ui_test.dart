import 'package:flutter/services.dart' show SystemChannels;
import 'package:intl/date_symbol_data_local.dart' show initializeDateFormatting;
import 'dart:io';
import 'package:life/core/lookup.dart';
import 'dart:typed_data';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/widgets.dart';
import 'package:life/design/components.dart';
import 'package:life/design/icons.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:life/core/store.dart';
import 'package:life/main.dart';
import 'package:timezone/data/latest_all.dart';

Future<void> mount(WidgetTester t, Life life, {double scale = 1}) async {
  await initializeDateFormatting();
  if (t.binding is! LiveTestWidgetsFlutterBinding) {
    t.view.physicalSize = const Size(320, 760);
    t.view.devicePixelRatio = 1;
  }
  t.platformDispatcher.textScaleFactorTestValue = scale;
  addTearDown(() {
    t.view.reset();
    t.platformDispatcher.clearTextScaleFactorTestValue();
  });
  await t.pumpWidget(
    ProviderScope(
      overrides: [provider.overrideWith((_) => life)],
      child: const App(),
    ),
  );
  await t.pumpAndSettle();
}

Future<void> tap(WidgetTester t, String label) async {
  final f = find.text(label).last;
  await t.ensureVisible(f);
  await t.pumpAndSettle();
  await t.ensureVisible(f);
  await t.pumpAndSettle();
  await t.tap(f);
  await t.pumpAndSettle();
}

void main() {
  initializeTimeZones();
  test('Q17 schema v1, foreign keys and snapshot reopen', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final dir = Directory.systemTemp.createTempSync();
    final file = File('${dir.path}/local.db');
    var db = Vault(NativeDatabase(file));
    await db.put(Uint8List.fromList([1, 2, 3]));
    expect(
      (await db.customSelect('PRAGMA foreign_keys').getSingle())
          .data
          .values
          .single,
      1,
    );
    await db.close();
    db = Vault(NativeDatabase(file));
    expect(await db.read(), [1, 2, 3]);
    await db.close();
    dir.deleteSync(recursive: true);
  });
  testWidgets(
    'O01 all languages visible on Realme and selection follows locale',
    (t) async {
      final life = Life(initial());
      await mount(t, life);
      if (t.binding is! LiveTestWidgetsFlutterBinding) {
        t.view.physicalSize = const Size(360, 800);
        t.view.padding = FakeViewPadding(top: 36, bottom: 48);
        await t.pumpAndSettle();
      }
      final selected = find.byWidgetPredicate(
        (w) => w is LifeRow && w.selected,
      );
      expect(selected, findsOneWidget);
      for (final name in languages.values) {
        expect(find.text(name).hitTestable(), findsOneWidget);
        expect(
          t.getBottomLeft(find.text(name)).dy,
          lessThan(t.getTopLeft(find.byType(LifeButton)).dy),
        );
      }
      for (final entry in languages.entries) {
        await tap(t, entry.value);
        expect(life.data['lang'], entry.key);
        expect(
          Localizations.localeOf(t.element(selected)).languageCode,
          entry.key,
        );
        expect(
          find.descendant(of: selected, matching: find.text(entry.value)),
          findsOneWidget,
        );
      }
      await tap(t, 'English');
      await tap(t, 'Use device language');
      expect(life.data.containsKey('lang'), isFalse);
      expect(
        find.descendant(
          of: selected,
          matching: find.text('Use device language'),
        ),
        findsOneWidget,
      );
    },
  );

  testWidgets('Q30 onboard and create at 200%', (t) async {
    final life = Life(initial());
    await mount(t, life, scale: 2);
    // Habit funnel: <=4 questions, then first win (Add activity).
    for (final s in [
      'Continue',
      'Adult',
      'Continue',
      'Continue',
      'Continue',
      'Add activity',
    ]) {
      await tap(t, s);
    }
    await t.enterText(find.byType(LifeField).first, 'Study');
    FocusManager.instance.primaryFocus?.unfocus();
    await t.pumpAndSettle();
    await tap(t, 'Preview');
    await tap(t, 'Save');
    expect(life.data['tasks'].single['title'], 'Study');
    expect(find.text('Today'), findsWidgets);
  });
  for (final code in languages.keys) {
    testWidgets('Q32 $code compact layout and tools', (t) async {
      final life = Life(
        initial()..addAll({
          'lang': code,
          'stage': 8,
          'age': 'adult',
          'city': 'London',
          'style': 0,
        }),
      );
      await mount(t, life, scale: 2);
      for (final icon in [
        LifeIconId.calendarMonth,
        LifeIconId.menuBook,
        LifeIconId.widgets,
      ]) {
        await t.tap(
          find.byWidgetPredicate((w) => w is LifeIcon && w.id == icon).last,
        );
        await t.pumpAndSettle();
      }
      await t.ensureVisible(
        find.byWidgetPredicate(
          (w) => w is LifeIcon && w.id == LifeIconId.explore,
        ),
      );
      await t.pumpAndSettle();
      await t.tap(
        find.byWidgetPredicate(
          (w) => w is LifeIcon && w.id == LifeIconId.explore,
        ),
      );
      await t.pumpAndSettle();
      expect(find.textContaining('°'), findsOneWidget);
    });
  }
  testWidgets('Q28 restricted shell', (t) async {
    final life = Life(
      initial()..addAll({
        'stage': 8,
        'kid': 0,
        'kids': [
          {
            'name': 'A',
            'items': [
              {'title': 'Books', 'done': false},
            ],
          },
        ],
      }),
    );
    await mount(t, life);
    expect(
      find.byWidgetPredicate(
        (w) => w is LifeIcon && w.id == LifeIconId.settings,
      ),
      findsNothing,
    );
    await tap(t, 'Books');
    expect(find.text('All done for now'), findsOneWidget);
    await tap(t, 'Task');
    await tap(t, 'Undo');
    expect(life.data['kids'][0]['items'][0]['done'], false);
    await tap(t, 'Task');
    await tap(t, 'Mark as done');
    expect(life.data['kids'][0]['items'][0]['done'], true);
    expect(life.data['kid'], 0);
  });
  Life guest() => Life(
    initial()
      ..addAll({'stage': 8, 'age': 'adult', 'city': 'London', 'lang': 'en'}),
  );
  Future<void> enter(WidgetTester t, String value) async {
    await t.enterText(find.byType(LifeField).first, value);
    FocusManager.instance.primaryFocus?.unfocus();
    await t.pumpAndSettle();
  }

  testWidgets('Lists add, check and undo', (t) async {
    final life = guest();
    await mount(t, life);
    await tap(t, 'Lists');
    await tap(t, 'Add activity');
    await enter(t, 'Groceries');
    await tap(t, 'Save');
    await tap(t, 'Add activity');
    await enter(t, 'Milk');
    await tap(t, 'Save');
    await t.tap(find.byType(LifeCheck).first);
    await t.pumpAndSettle();
    expect(life.data['lists'].single['items'].single['done'], true);
    await tap(t, 'Undo');
    expect(life.data['lists'].single['items'].single['done'], false);
  });
  testWidgets('P10 list counts and reversible item movement', (t) async {
    final life = guest();
    life.data['lists'] = [
      {
        'name': 'Food',
        'items': [
          {'title': 'Tea', 'done': true},
          {'title': 'Oil', 'done': false},
        ],
      },
    ];
    await mount(t, life);
    await tap(t, 'Lists');
    expect(find.text('1 / 2'), findsOneWidget);
    for (final icon in [LifeIconId.arrowDownward, LifeIconId.arrowUpward]) {
      final target = find
          .byWidgetPredicate((w) => w is LifeIcon && w.id == icon)
          .first;
      await t.ensureVisible(target);
      await t.pumpAndSettle();
      await t.tap(target);
      await t.pumpAndSettle();
      expect(
        life.data['lists'][0]['items'][0]['title'],
        icon == LifeIconId.arrowDownward ? 'Oil' : 'Tea',
      );
    }
  });
  testWidgets('S02 device locale and S09 redacted diagnostics', (t) async {
    final life = guest();
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    String report = '';
    messenger.setMockMethodCallHandler(native, (call) async => true);
    messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') report = call.arguments['text'];
      return null;
    });
    addTearDown(() {
      messenger.setMockMethodCallHandler(native, null);
      messenger.setMockMethodCallHandler(SystemChannels.platform, null);
    });
    await mount(t, life);
    await t.tap(
      find.byWidgetPredicate(
        (w) => w is LifeIcon && w.id == LifeIconId.settings,
      ),
    );
    await t.pumpAndSettle();
    await tap(t, 'Use device language');
    expect(life.data['lang'], isNull);
    await tap(t, 'Reminder diagnostics');
    await tap(t, 'Copy anonymous diagnostics');
    expect(report, contains('Mode: inexact'));
    expect(report, isNot(contains('London')));
  });
  testWidgets('Q37 focus start pause reset', (t) async {
    final life = guest();
    await mount(t, life);
    await tap(t, 'Focus');
    await tap(t, '5 Minutes');
    await tap(t, 'Start');
    expect(life.data['end'], isNotNull);
    await tap(t, 'Pause');
    expect(life.data['end'], isNull);
    await tap(t, 'Reset');
    await tap(t, 'Reset');
    expect(find.text('25:00'), findsOneWidget);
  });
  testWidgets('Q22 pause and restore', (t) async {
    final life = guest();
    await mount(t, life);
    await tap(t, 'Adjust your day');
    await tap(t, '4 Hours');
    await tap(t, 'Private pause');
    expect(life.data['pause'], isNotNull);
    await tap(t, 'Restore');
    expect(life.data['pause'], isNull);
  });
  testWidgets('Prayer month respects missing days and opens daily details', (
    t,
  ) async {
    final life = guest();
    await mount(t, life, scale: 2);
    await tap(t, 'Prayer times');
    await tap(t, 'Monthly');
    final first = find.byWidgetPredicate(
      (w) =>
          w.key is ValueKey<String> &&
          (w.key as ValueKey<String>).value.startsWith('prayer-'),
    );
    expect(find.text('Unavailable'), findsWidgets);
    final target = first.first;
    await t.ensureVisible(target);
    await t.pumpAndSettle();
    await t.tap(target);
    await t.pumpAndSettle();
    expect(find.text('Fajr'), findsOneWidget);
    expect(t.takeException(), isNull);
  });
  testWidgets(
    'Adult reference lookup needs consent and cancel keeps planner offline',
    (t) async {
      final life = guest();
      await mount(t, life);
      await tap(t, 'Prayer times');
      await tap(t, 'Check online times');
      await tap(t, 'Hanafi');
      await tap(t, 'Cancel');
      expect(life.data['table'], isNull);
      expect(find.text('Check online times'), findsOneWidget);
    },
  );
  testWidgets(
    'Reference success shows five prayers and sunrise without changing approved data',
    (t) async {
      final life = guest();
      await t.pumpWidget(
        ProviderScope(
          overrides: [
            provider.overrideWith((_) => life),
            referenceLookup.overrideWithValue(
              (city, date, hanafi) async => ReferenceDay(
                'Synthetic test',
                List.generate(6, (i) => date.add(Duration(hours: 2 + i * 3))),
              ),
            ),
          ],
          child: const App(),
        ),
      );
      await t.pumpAndSettle();
      await tap(t, 'Prayer times');
      await tap(t, 'Check online times');
      await tap(t, 'Continue');
      expect(find.text('AlAdhan API v1 · Synthetic test'), findsOneWidget);
      expect(find.text('Sunrise'), findsOneWidget);
      expect(find.text('Isha'), findsWidgets);
      await tap(t, 'Cancel');
      expect(life.data['table'], isNull);
      expect(life.data['raw'], isNull);
    },
  );
  testWidgets(
    'T04 source removal reports affected tasks and preserves entries',
    (t) async {
      final life = guest()..clock = () => DateTime.utc(2026, 1, 2, 1);
      life.data['table'] = {
        'source': 'Synthetic',
        'version': 'test',
        'days': {
          '2026-01-02': {'Fajr': 300},
        },
      };
      life.data['alerts'] = ['Fajr'];
      life.data['tasks'] = [
        {
          'id': 'one',
          'title': 'Test item',
          'date': '2026-01-02',
          'mode': 2,
          'anchor': 'Fajr',
          'offset': 5,
          'repeat': 0,
          'interval': 1,
          'length': 30,
          'done': [],
          'skip': [],
          'alert': false,
        },
      ];
      await mount(t, life);
      await tap(t, 'Next prayer · Fajr');
      await tap(t, 'Remove timetable');
      expect(find.textContaining('Test item (1)'), findsOneWidget);
      await tap(t, 'Cancel');
      expect(life.data['table'], isNotNull);
      await tap(t, 'Remove timetable');
      await tap(t, 'Remove timetable');
      expect(life.data['table'], isNull);
      expect(life.data['alerts'], isEmpty);
      expect(life.data['tasks'], hasLength(1));
    },
  );
  testWidgets('Q02 rejects pasted data and lists five prayers', (t) async {
    final life = guest();
    await mount(t, life);
    await tap(t, 'Prayer times');
    for (final name in ['Fajr', 'Dhuhr', 'Asr', 'Maghrib', 'Isha']) {
      expect(find.text(name), findsOneWidget);
    }
    await tap(t, 'Import reviewed timetable');
    await enter(t, '{}');
    await tap(t, 'Preview');
    expect(life.data['table'], isNull);
    expect(find.text('Invalid or unapproved timetable'), findsOneWidget);
  });
  testWidgets('Q49 explicit meal opt-in, local calendar adjustment', (t) async {
    final life = guest();
    await mount(t, life);
    await tap(t, 'Tools');
    await tap(t, 'Ramadan');
    await tap(t, 'Ramadan');
    expect(life.data['ramadan'], true);
    expect(find.text('Iftar'), findsWidgets);
    await tap(t, '+1');
    await tap(t, 'Save');
    expect(life.data['adjust'], 1);
  });
  testWidgets('Q04 unresolved, complete, undo and delete', (t) async {
    final life = guest();
    await mount(t, life);
    await t.tap(find.byType(LifeFab));
    await t.pumpAndSettle();
    await enter(t, 'Walk');
    await tap(t, 'Relative to prayer or meal');
    await tap(t, 'Preview');
    expect(find.textContaining('Unavailable'), findsWidgets);
    await tap(t, 'Save');
    await t.ensureVisible(find.byType(LifeCheck));
    await t.tap(find.byType(LifeCheck));
    await t.pumpAndSettle();
    expect(life.data['tasks'].single['done'], hasLength(1));
    await tap(t, 'Undo');
    await tap(t, 'Walk');
    await tap(t, 'Delete');
    await tap(t, 'Delete');
    expect(life.data['tasks'].single['skip'], hasLength(1));
  });
  testWidgets('Q28 guardian setup, enter, incorrect PIN and delayed exit', (
    t,
  ) async {
    final life = guest();
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(
      native,
      (call) async => call.method == 'pinDigest' ? call.arguments['pin'] : null,
    );
    addTearDown(() => messenger.setMockMethodCallHandler(native, null));
    var dt = DateTime.utc(2026, 5, 8);
    life.clock = () => dt;
    await mount(t, life);
    await tap(t, 'Tools');
    await tap(t, 'Circle');
    await tap(t, 'Local child profile');
    for (final s in ['123456', '123456', 'A', 'Tidy']) {
      await enter(t, s);
      await tap(t, 'Save');
    }
    await tap(t, 'Child with guardian');
    await enter(t, '123456');
    await tap(t, 'Save');
    expect(life.data['kid'], 0);
    await tap(t, 'Exit');
    await enter(t, '123457');
    await tap(t, 'Save');
    expect(life.data['failed'], 1);
    expect(life.data['kid'], 0);
    dt = dt.add(const Duration(minutes: 1));
    await tap(t, 'Exit');
    await enter(t, '123456');
    await tap(t, 'Save');
    expect(life.data['kid'], isNull);
  });
  testWidgets('Q27 theme, city change, reset local data', (t) async {
    final life = guest();
    await mount(t, life);
    await t.tap(
      find.byWidgetPredicate(
        (w) => w is LifeIcon && w.id == LifeIconId.settings,
      ),
    );
    await t.pumpAndSettle();
    await tap(t, 'Dark theme');
    expect(life.data['dark'], true);
    await tap(t, 'Dhaka');
    await tap(t, 'Continue');
    expect(life.data['city'], 'Dhaka');
    await tap(t, 'Erase all local data?');
    await tap(t, 'Delete');
    expect(life.data['stage'], 0);
    expect(life.data['city'], isNull);
  });
  testWidgets('T01 pin and unpin Qibla shortcut', (t) async {
    final life = guest();
    await mount(t, life);
    await tap(t, 'Tools');
    await tap(t, 'Pin tools to Today');
    await tap(t, 'Qibla');
    expect(life.data['pins'], [0]);
    await tap(t, 'Qibla');
    expect(life.data['pins'], isEmpty);
  });
  testWidgets('S03 speed reset and S07 filtered city selection', (t) async {
    final life = guest();
    await mount(t, life);
    await t.tap(
      find.byWidgetPredicate(
        (w) => w is LifeIcon && w.id == LifeIconId.settings,
      ),
    );
    await t.pumpAndSettle();
    await tap(t, '1.5×');
    expect(life.data['speed'], 3);
    await tap(t, 'Reset');
    await tap(t, 'Reset');
    expect(life.data['speed'], isNull);
    await t.ensureVisible(
      find
          .byWidgetPredicate((w) => w is LifeIcon && w.id == LifeIconId.search)
          .last,
    );
    await t.pumpAndSettle();
    await t.tap(
      find
          .byWidgetPredicate((w) => w is LifeIcon && w.id == LifeIconId.search)
          .last,
    );
    await t.pumpAndSettle();
    await t.enterText(find.byType(LifeField).last, 'xyz');
    await t.pumpAndSettle();
    expect(find.text('No matching city'), findsOneWidget);
    await t.enterText(find.byType(LifeField).last, 'DEL');
    await t.pumpAndSettle();
    await tap(t, 'Delhi');
    await tap(t, 'Continue');
    expect(life.data['city'], 'Delhi');
  });
  testWidgets('H02 dashboard moves both ways', (t) async {
    final life = guest();
    await mount(t, life);
    await tap(t, 'Edit');
    await t.tap(
      find
          .byWidgetPredicate(
            (w) => w is LifeIcon && w.id == LifeIconId.arrowDownward,
          )
          .first,
    );
    await t.pumpAndSettle();
    expect(life.data['cards'], [1, 0, 2, 3]);
    await t.tap(
      find
          .byWidgetPredicate(
            (w) => w is LifeIcon && w.id == LifeIconId.arrowUpward,
          )
          .first,
    );
    await t.pumpAndSettle();
    expect(life.data['cards'], [0, 1, 2, 3]);
  });
  testWidgets('Today cards hidden and restored', (t) async {
    final life = guest();
    await mount(t, life);
    await tap(t, 'Edit');
    await tap(t, 'Prayer times');
    expect(life.data['hidden'], [0]);
    await tap(t, 'Reset');
    expect(life.data['hidden'], isEmpty);
  });
  testWidgets('Q15 import a UTC event twice and keep one read-only copy', (
    t,
  ) async {
    final life = guest();
    await mount(t, life);
    await tap(t, 'Plan');
    for (int i = 0; i < 2; i++) {
      await tap(t, 'Import calendar event');
      await enter(
        t,
        'BEGIN:VCALENDAR\nBEGIN:VEVENT\nSUMMARY:Meet\nUID:meeting-1\nDTSTART:20261201T163000Z\nDTEND:20261201T170000Z\nEND:VEVENT\nEND:VCALENDAR',
      );
      await tap(t, 'Preview');
      if (i == 0) await tap(t, 'Save');
    }
    expect(life.data['tasks'], hasLength(1));
    expect(find.text('Already imported'), findsOneWidget);
    expect(find.byType(LifeCheck), findsNothing);
  });
  testWidgets('Weekly count, category and weekday chips persist', (t) async {
    final life = guest();
    await mount(t, life);
    await t.tap(find.byType(LifeFab));
    await t.pumpAndSettle();
    await enter(t, 'Writing');
    await tap(t, 'Work');
    await tap(t, 'Weekly');
    await tap(t, 'Number of occurrences');
    await tap(t, 'Preview');
    await tap(t, 'Save');
    expect(life.data['tasks'].single['count'], 3);
    expect(life.data['tasks'].single['category'], 2);
  });
  testWidgets('Discard prompt protects edits and cancels cleanly', (t) async {
    final life = guest();
    await mount(t, life);
    await t.tap(find.byType(LifeFab));
    await t.pumpAndSettle();
    await enter(t, 'Typing');
    await tap(t, 'Cancel');
    expect(find.text('Discard changes?'), findsOneWidget);
    await tap(t, 'Discard changes');
    expect(life.data['tasks'], isEmpty);
  });
  testWidgets(
    'S08 date preview saves style without pinning or sending planner data',
    (t) async {
      final life = guest();
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      final writes = <dynamic>[];
      messenger.setMockMethodCallHandler(native, (call) async {
        if (call.method == 'widgetDate') return false;
        if (call.method == 'setWidgetDate' || call.method == 'pin')
          writes.add(call.arguments);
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
      await tap(t, 'Pin a private clock widget');
      await tap(t, 'Clock and date');
      await tap(t, 'Save');
      expect(writes, [true]);
    },
  );
  testWidgets('T08 explicit defaults do not schedule unavailable meals', (
    t,
  ) async {
    final life = guest();
    await mount(t, life);
    await tap(t, 'Tools');
    await tap(t, 'Ramadan');
    await tap(t, 'Ramadan');
    await tap(t, 'Meal planning settings');
    await tap(t, '15');
    await tap(t, 'Preview');
    await tap(t, 'Save');
    expect(life.data['mealLead']['Iftar'], 15);
    expect(life.desiredAlarms(), isEmpty);
    expect(find.text('Share meal times'), findsNothing);
  });
  testWidgets('P04 quick add creates a private list without a task', (t) async {
    final life = guest();
    await mount(t, life);
    await t.tap(find.byType(LifeFab));
    await t.pumpAndSettle();
    await enter(t, 'Errands');
    await tap(t, 'Lists');
    await tap(t, 'Save');
    await tap(t, 'Save');
    expect(life.data['lists'].single['name'], 'Errands');
    expect(life.data['tasks'], isEmpty);
    expect(find.text('Errands'), findsOneWidget);
  });
  testWidgets('P12 review carries selected items only and supports undo', (
    t,
  ) async {
    final life = guest();
    await mount(t, life);
    await t.tap(find.byType(LifeFab));
    await t.pumpAndSettle();
    await enter(t, 'Tea');
    await tap(t, 'Preview');
    await tap(t, 'Save');
    await tap(t, 'Plan');
    await tap(t, 'Unfinished tasks');
    await tap(t, 'Move to tomorrow');
    await tap(t, 'Tea');
    await tap(t, 'Preview');
    await tap(t, 'Move to tomorrow');
    expect(life.data['tasks'].length, 2);
    await tap(t, 'Undo');
    expect(life.data['tasks'].length, 1);
    expect(life.data['tasks'].single['skip'], isEmpty);
  });
  testWidgets('Busy day can restore an explicitly hidden task', (t) async {
    final life = guest();
    await mount(t, life);
    await t.tap(find.byType(LifeFab));
    await t.pumpAndSettle();
    await enter(t, 'Coffee');
    await tap(t, 'Preview');
    await tap(t, 'Save');
    await tap(t, 'Adjust your day');
    await tap(t, 'Busy day');
    await tap(t, 'Coffee');
    await tap(t, 'Preview');
    await tap(t, 'Continue');
    expect(life.data['busy']['ids'], hasLength(1));
    await tap(t, 'Restore');
    expect(life.data['busy'], isNull);
    expect(life.data['tasks'], hasLength(1));
  });
  testWidgets('Calendar month, agenda and non-destructive night shift', (
    t,
  ) async {
    final life = guest();
    await mount(t, life);
    await tap(t, 'Plan');
    await tap(t, 'Monthly');
    expect(find.byType(LifeRow), findsWidgets);
    await tap(t, 'Agenda');
    await tap(t, 'Today');
    await tap(t, 'Adjust your day');
    await tap(t, 'Night shift');
    await tap(t, 'Preview');
    await tap(t, 'Save');
    expect(life.data['shift']['from'], 1320);
    expect(life.data['tasks'], isEmpty);
  });
  testWidgets('Q25 cold launch shield and denied device authentication', (
    t,
  ) async {
    final life = guest()..data['appLock'] = true;
    var allow = false;
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(native, (call) async => allow);
    addTearDown(() => messenger.setMockMethodCallHandler(native, null));
    await mount(t, life);
    expect(find.text('Today'), findsNothing);
    await tap(t, 'Unlock');
    expect(find.text('Unavailable'), findsOneWidget);
    expect(find.text('Erase all local data?'), findsOneWidget);
    allow = true;
    await tap(t, 'Unlock');
    expect(find.text('Today'), findsWidgets);
    // Android stops delivering frames while paused. Resume before pumping.
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await t.pumpAndSettle();
    expect(find.text('Unlock'), findsOneWidget);
  });
  testWidgets('City lookup never persists raw location, explicit acceptance', (
    t,
  ) async {
    final life = guest();
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(
      native,
      (call) async => [23.8123, 90.4256],
    );
    addTearDown(() => messenger.setMockMethodCallHandler(native, null));
    await mount(t, life);
    await t.tap(
      find.byWidgetPredicate(
        (w) => w is LifeIcon && w.id == LifeIconId.settings,
      ),
    );
    await t.pumpAndSettle();
    await tap(t, 'Find a nearby city once');
    await tap(t, 'Find a nearby city once');
    expect(life.data['city'], 'London');
    await tap(t, 'Continue');
    expect(life.data['city'], 'Dhaka');
    expect(life.data.toString(), isNot(contains('23.8123')));
  });
  testWidgets(
    'Q19 exact access is optional and denied access retains fallback',
    (t) async {
      final life = guest();
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      var requests = 0;
      messenger.setMockMethodCallHandler(native, (call) async {
        if (call.method == 'requestAlarmAccess') {
          requests++;
          return null;
        }
        return false;
      });
      addTearDown(() => messenger.setMockMethodCallHandler(native, null));
      await mount(t, life);
      await t.tap(
        find.byWidgetPredicate(
          (w) => w is LifeIcon && w.id == LifeIconId.settings,
        ),
      );
      await t.pumpAndSettle();
      await tap(t, 'Time-sensitive alerts');
      expect(requests, 0);
      await tap(t, 'Cancel');
      expect(requests, 0);
      await tap(t, 'Time-sensitive alerts');
      await tap(t, 'Continue');
      expect(requests, 1);
      expect(find.text('Inexact delivery'), findsOneWidget);
      await tap(t, 'Time-sensitive alerts');
      expect(life.data['precise'], isNull);
    },
  );
  testWidgets('O04 goal question sets struggle and advances', (t) async {
    final life = guest();
    life.data['stage'] = 1;
    await mount(t, life);
    await tap(t, 'Fajr');
    expect(life.data['struggle'], 'fajr');
    await tap(t, 'Continue');
    expect(life.data['stage'], 2);
  });
  testWidgets('Q07 local month revision is previewed, scoped and removable', (
    t,
  ) async {
    final life = guest()..clock = () => DateTime.utc(2026, 3, 5, 12);
    await mount(t, life);
    await tap(t, 'Tools');
    await tap(t, 'Hijri calendar');
    await tap(t, 'Local calendar revision');
    await enter(t, 'Local source');
    await tap(t, '+1');
    await tap(t, 'Preview');
    expect(life.data['dateRevisions'], isNull);
    await tap(t, 'Save');
    expect(life.data['dateRevisions']['London|2026-03']['offset'], 1);
    expect(life.data['table'], isNull);
    await t.pump(const Duration(seconds: 5));
    await t.pumpAndSettle();
    final sourceTile = find.widgetWithText(LifeRow, 'Local calendar revision');
    await t.ensureVisible(sourceTile);
    await t.pumpAndSettle();
    await t.tap(sourceTile);
    await t.pumpAndSettle();
    await tap(t, 'Delete');
    await tap(t, 'Delete');
    expect(life.data['dateRevisions'], isEmpty);
  });
  testWidgets('P03 optional lunar dates in large text agenda', (t) async {
    final life = guest();
    await mount(t, life, scale: 2);
    await tap(t, 'Plan');
    await tap(t, 'Monthly');
    await tap(t, 'Show estimated Hijri dates');
    expect(find.textContaining('Hijri calendar ≈'), findsWidgets);
    expect(find.byType(LifeFab), findsNothing);
    final add = find.bySemanticsLabel('Add activity').first;
    await t.ensureVisible(add);
    await t.pumpAndSettle();
    await t.tap(add);
    await t.pumpAndSettle();
    expect(find.byType(LifeField), findsWidgets);
    expect(t.takeException(), isNull);
  });
  testWidgets('S05 clear delivered alerts requires confirmation', (t) async {
    final life = guest();
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    int cleared = 0;
    messenger.setMockMethodCallHandler(native, (call) async {
      if (call.method == 'clearAlerts') cleared++;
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
    await tap(t, 'Clear delivered notifications');
    expect(cleared, 0);
    await tap(t, 'Clear delivered notifications');
    expect(cleared, 1);
  });
  testWidgets('Q26 export needs a second confirmation and defaults to titles', (
    t,
  ) async {
    final life = guest();
    life.data['tasks'] = [
      {
        'id': 'a',
        'date': '2026-01-02',
        'repeat': 0,
        'interval': 1,
        'mode': 0,
        'length': 30,
        'skip': [],
        'done': [],
        'title': 'Study',
        'note': 'hidden content',
      },
    ];
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    final writes = <String>[];
    messenger.setMockMethodCallHandler(native, (call) async {
      if (call.method == 'export') writes.add(call.arguments as String);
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
    await tap(t, 'Export a readable JSON file');
    await tap(t, 'Task');
    await tap(t, 'Export a readable JSON file');
    expect(writes, isEmpty);
    await tap(t, 'Export a readable JSON file');
    expect(writes.single, contains('Study'));
    expect(writes.single, isNot(contains('hidden content')));
  });
  testWidgets('H03 confirm travel and return early from Today', (t) async {
    final life = guest();
    await mount(t, life);
    await tap(t, 'Adjust your day');
    await tap(t, 'Temporary trip');
    await tap(t, 'Delhi');
    await tap(t, 'Preview');
    expect(life.data['city'], 'London');
    await tap(t, 'Temporary trip');
    expect(life.data['city'], 'Delhi');
    await t.ensureVisible(find.byType(LifeBackButton).first);
    await t.pumpAndSettle();
    await t.tap(find.byType(LifeBackButton).first);
    await t.pumpAndSettle();
    expect(find.text('Today'), findsWidgets);
    await tap(t, 'Return home');
    await tap(t, 'Return home');
    expect(life.data['city'], 'London');
    expect(life.data['trip'], isNull);
  });
  testWidgets('Q18 denied alerts and Q02 unavailable detail', (t) async {
    final life = guest();
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(native, (call) async => false);
    addTearDown(() => messenger.setMockMethodCallHandler(native, null));
    await mount(t, life);
    await tap(t, 'Prayer times');
    await tap(t, 'Fajr');
    expect(find.textContaining('Congregation'), findsOneWidget);
    await tap(t, 'Cancel');
    await tap(t, 'Task');
    expect(life.data['notify'], isNot(true));
    expect(find.textContaining('Alerts unavailable'), findsOneWidget);
  });

  testWidgets(
    'P1-02 onboarding city skip warning, live prayer preview and Fajr context',
    (t) async {
      final life = Life(initial())..clock = () => DateTime.utc(2026, 12, 27, 6);
      await mount(t, life);
      // Q1 -> Q2 -> Q3
      await tap(t, 'Continue');
      await tap(t, 'Adult');
      await tap(t, 'Continue');
      expect(
        find.textContaining('Skipping city hides prayer times'),
        findsOneWidget,
      );
      expect(find.textContaining('Just Muslim / not sure?'), findsOneWidget);
      await tap(t, 'Ahmedabad');
      expect(life.data['table'], isNotNull);
      expect(find.textContaining('Local estimate · Karachi'), findsOneWidget);
      await tap(t, 'Continue');
      expect(find.textContaining('Tomorrow’s Fajr'), findsOneWidget);
      await tap(t, 'Continue');
      await tap(t, 'Start');
      expect(life.data['stage'], 8);
      expect(find.text('Today'), findsWidgets);
    },
  );
}
