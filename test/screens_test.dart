import 'package:flutter/semantics.dart' show SemanticsNode;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:life/core/store.dart';
import 'package:life/main.dart';
import 'package:flutter/widgets.dart';
import 'package:life/design/components.dart';
import 'package:life/design/icons.dart';
import 'package:timezone/data/latest_all.dart';

import 'ui_test.dart' show mount;

// On a device the safe area can offset the scroll viewport from the display
// edge. Flutter then measures a clipped top fragment as a whole button.
// Accept a fragment only after measuring the same target at full size.
class _ScrollTargets extends MinimumTapTargetGuideline {
  _ScrollTargets()
    : super(
        size: (androidTapTargetGuideline as MinimumTapTargetGuideline).size,
        link: (androidTapTargetGuideline as MinimumTapTargetGuideline).link,
      );
  final measured = <(int, String)>{};
  int fragments = 0;

  @override
  bool shouldSkipNode(SemanticsNode node) {
    if (super.shouldSkipNode(node)) return true;
    final rect = node.rect;
    final key = (node.id, node.label.isEmpty ? node.tooltip : node.label);
    if (rect.width >= size.width - 1e-9 && rect.height >= size.height - 1e-9) {
      measured.add(key);
    } else if (rect.top > 0 &&
        rect.height < size.height &&
        measured.contains(key)) {
      fragments++;
      return true;
    }
    return false;
  }
}

void main() {
  initializeTimeZones();
  for (final lang in ['en', 'ar', 'ur', 'bn', 'hi']) {
    testWidgets('Every page renders and scrolls in $lang', (t) async {
      final targets = _ScrollTargets();
      var viewports = 0;
      final failures = <String>{};
      Future<void> audit(String page) async {
        viewports++;
        for (final rule in [targets, labeledTapTargetGuideline]) {
          final result = await rule.evaluate(t);
          if (!result.passed)
            failures.add('$page ${rule.runtimeType} ${result.reason}');
        }
      }

      final life = Life(
        initial()..addAll({
          'lang': lang,
          'dark': lang == 'ar' || lang == 'bn',
          'motion': lang != 'en',
          'contrast': lang == 'ur',
          'zone': 'Asia/Kolkata',
          'age': 'adult',
          'city': 'Delhi',
          'kids': [
            {
              'name': 'Sam',
              'items': [
                {'title': 'Read', 'done': false},
              ],
            },
          ],
          'circles': [
            {
              'id': 'a',
              'name': 'Family',
              'purpose': 'Meals',
              'members': [
                {'id': 'local-owner', 'name': 'Adult', 'role': 'owner'},
              ],
              'items': [
                {'id': 'c', 'title': 'Tea', 'done': false, 'version': 1},
              ],
              'invites': [],
              'events': [
                {
                  'id': 'b',
                  'date': '2026-12-15',
                  'zone': 'Asia/Kolkata',
                  'title': 'Dinner',
                  'status': 'accepted',
                  'version': 1,
                },
              ],
            },
          ],
        }),
      );
      await mount(t, life, scale: lang == "en" ? 1 : 2);
      final page = find.byType(PageViewLife);
      final router = GoRouter.of(t.element(page));
      Future<void> check(String path) async {
        await t.pumpAndSettle();
        targets.measured.clear();
        expect(router.routeInformationProvider.value.uri.path, path);
        expect(page, findsOneWidget);
        expect(find.byType(ErrorWidget), findsNothing);
        final scroll = find
            .descendant(of: page, matching: find.byType(Scrollable))
            .first;
        final position = t.state<ScrollableState>(scroll).position;
        expect(position.viewportDimension, greaterThan(0));
        final title = find.byWidgetPredicate(
          (w) =>
              w is Semantics && w.properties.header == true && w.child is Text,
        );
        expect(title, findsWidgets, reason: path);
        final node = t.getSemantics(title.first);
        expect(node.flagsCollection.isHeader, isTrue, reason: path);
        expect(node.label, isNotEmpty, reason: path);
        await audit('$path stage ${life.data["stage"]}');
        if (position.maxScrollExtent > 0) {
          await t.drag(scroll, const Offset(0, -240));
          await t.pumpAndSettle();
          expect(position.pixels, greaterThan(0), reason: path);
          position.jumpTo(0);
          await t.pumpAndSettle();
          await audit(path);
          for (
            double y = position.viewportDimension * .65;
            y < position.maxScrollExtent;
            y += position.viewportDimension * .65
          ) {
            position.jumpTo(y);
            await t.pumpAndSettle();
            await audit(path);
          }
          position.jumpTo(position.maxScrollExtent);
          await t.pumpAndSettle();
          await audit(path);
          position.jumpTo(0);
          await t.pumpAndSettle();
        }
        expect(t.takeException(), isNull, reason: path);
        if (path == '/tools/prayer') {
          final guide = find
              .byWidgetPredicate(
                (w) => w is LifeIcon && w.id == LifeIconId.menuBook,
              )
              .first;
          await t.ensureVisible(guide);
          await t.pumpAndSettle();
          await t.tap(guide);
          await t.pumpAndSettle();
          expect(find.byType(LifeDialog), findsOneWidget);
          targets.measured.clear();
          await audit('prayer guide');
          final popup = find.byType(LifeDialog);
          final contents = find
              .descendant(of: popup, matching: find.byType(Scrollable))
              .first;
          final pos = t.state<ScrollableState>(contents).position;
          pos.jumpTo(pos.maxScrollExtent);
          await t.pumpAndSettle();
          await t.tap(
            find.descendant(of: popup, matching: find.byType(LifeButton)),
          );
          await t.pumpAndSettle();
          expect(popup, findsNothing);
        }
        debugPrint('Checked $lang $path stage ${life.data["stage"]}');
      }

      for (var i = 0; i < 8; i++) {
        await life.commit((x) => x['stage'] = i);
        await check('/welcome');
      }
      await life.commit((x) => x['stage'] = 8);
      await t.pumpAndSettle();
      for (final path in [
        ...routes.where((r) => r != '/welcome' && r != '/child/today'),
        '/space/journal/edit/new',
        '/circle/a/calendar',
        '/circle/a/lists',
        '/circle/a/members',
        '/circle/a/item/b',
      ]) {
        router.go(path);
        await check(path);
      }
      await life.commit((x) => x['kid'] = 0);
      await check('/child/today');
      debugPrint(
        'Audited $lang $viewports viewports, ${targets.fragments} clipped repeats',
      );
      expect(failures, isEmpty);
    });
  }
}
