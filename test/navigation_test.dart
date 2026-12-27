import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:life/core/store.dart';
import 'package:life/main.dart';
import 'package:flutter/widgets.dart';
import 'package:life/design/components.dart';
import 'package:life/design/icons.dart';
import 'package:timezone/data/latest_all.dart';

import 'ui_test.dart' show mount, tap;

void main() {
  initializeTimeZones();
  testWidgets('O05 city list scroll does not hide O06 style controls', (
    t,
  ) async {
    final life = Life(
      initial()..addAll({'stage': 2, 'age': 'adult', 'lang': 'en'}),
    );
    await mount(t, life);
    await tap(t, 'Continue');
    expect(life.data['stage'], 3);
    expect(find.text('Make it yours').hitTestable(), findsOneWidget);
    expect(
      t.state<ScrollableState>(find.byType(Scrollable).first).position.pixels,
      0,
    );
    await tap(t, '200%');
    await tap(t, 'Continue');
    expect(life.data['stage'], 4);
    expect(
      t.state<ScrollableState>(find.byType(Scrollable).first).position.pixels,
      0,
    );
  });
  for (final lang in languages.keys) {
    testWidgets('Visible 200% navigation in $lang', (t) async {
      final life = Life(
        initial()
          ..addAll({'stage': 8, 'age': 'adult', 'lang': lang, 'size': 3}),
      );
      await mount(t, life);
      final router = GoRouter.of(t.element(find.byType(PageViewLife)));
      for (final i in [1, 3, 2, 0]) {
        final bar = t
            .widget<LifePage>(find.byType(LifePage).first)
            .bottomNavigationBar!;
        final buttons = find.descendant(
          of: find.byWidget(bar),
          matching: find.byType(LifePressable),
        );
        expect(buttons.hitTestable(), findsNWidgets(4));
        final target = buttons.at(i);
        expect(
          find
              .descendant(of: target, matching: find.byType(Text))
              .hitTestable(),
          findsOneWidget,
        );
        expect(t.getSize(target).height, greaterThanOrEqualTo(48));
        await t.tap(target);
        await t.pumpAndSettle();
        expect(router.routeInformationProvider.value.uri.path, paths[i]);
      }
    });
  }
  testWidgets('C05 edit, cancel assignment and save without a member', (
    t,
  ) async {
    final life = Life(
      initial()..addAll({
        'stage': 8,
        'age': 'adult',
        'lang': 'en',
        'circles': [
          {
            'id': 'qa',
            'name': 'Family',
            'members': [
              {'id': 'local-owner', 'name': 'Adult', 'role': 'owner'},
            ],
            'items': [
              {'id': 'milk', 'title': 'Milk', 'done': false, 'version': 1},
            ],
          },
        ],
      }),
    );
    await mount(t, life);
    GoRouter.of(t.element(find.byType(PageViewLife))).go('/circle/qa/lists');
    await t.pumpAndSettle();
    dynamic item() => life.data['circles'][0]['items'][0];
    for (final action in ['Cancel', 'Save', 'Adult']) {
      await tap(t, 'Edit');
      await t.enterText(
        find.byType(LifeField).last,
        action == 'Adult' ? 'Bread' : 'Tea',
      );
      await t.pumpAndSettle();
      await tap(t, 'Save');
      await tap(t, action);
      expect(item()['done'], false);
      expect(
        item()['title'],
        action == 'Cancel'
            ? 'Milk'
            : action == 'Save'
            ? 'Tea'
            : 'Bread',
      );
      expect(
        item()['version'],
        action == 'Cancel'
            ? 1
            : action == 'Save'
            ? 2
            : 3,
      );
      expect(item()['assignee'], action == 'Adult' ? 'Adult' : null);
    }
    expect(life.data['outbox'], hasLength(2));
  });

  testWidgets('P1-01 IA ordering, single Settings entry and stack unwind', (
    t,
  ) async {
    final life = Life(
      initial()..addAll({'stage': 8, 'age': 'adult', 'lang': 'en'}),
    );
    await mount(t, life);
    final router = GoRouter.of(t.element(find.byType(PageViewLife)));

    String currentPath() =>
        router.routerDelegate.currentConfiguration.matches.last.matchedLocation;

    // Tools tab is 1 tap from Today, ordered Worship -> Qur'an & Study -> Daily tools.
    await tap(t, 'Tools');
    expect(currentPath(), '/tools');
    final worshipY = t.getTopLeft(find.text('Prayer times')).dy;
    final studyY = t.getTopLeft(find.text("Qur'an (Offline)")).dy;
    final dailyY = t.getTopLeft(find.text('Qibla')).dy;
    expect(worshipY, lessThan(studyY));
    expect(studyY, lessThan(dailyY));

    // Only one Settings entry in Tools view (the header gear), not a duplicate row in Daily tools.
    final settingsLabels = find.text('Settings');
    expect(settingsLabels, findsNothing);

    // Settings -> Account -> Export data (targets /settings) unwinds stack cleanly instead of pushing duplicate /settings.
    final settingsBtn = find
        .byWidgetPredicate((w) => w is LifeIcon && w.id == LifeIconId.settings)
        .hitTestable()
        .first;
    await t.tap(settingsBtn);
    await t.pumpAndSettle();
    expect(currentPath(), '/settings');
    await tap(t, 'Account');
    expect(currentPath(), '/account');
    await tap(t, 'Export a readable JSON file');
    expect(currentPath(), '/settings');
    final back = find.byType(LifeBackButton).first;
    await t.ensureVisible(back);
    await t.pumpAndSettle();
    await t.tap(back);
    await t.pumpAndSettle();
    expect(currentPath(), '/tools');
  });

  testWidgets('P1-01 teen mode shows honest local copy on household screen', (
    t,
  ) async {
    final life = Life(
      initial()..addAll({'stage': 8, 'age': 'teen', 'lang': 'en'}),
    );
    await mount(t, life);
    GoRouter.of(t.element(find.byType(PageViewLife))).go('/circle');
    await t.pumpAndSettle();
    expect(
      find.textContaining(
        'Guardian child profiles and household invites are adult-only controls',
      ),
      findsOneWidget,
    );
  });
}
