import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:life/core/store.dart';
import 'package:life/main.dart';
import 'package:material_ui/material_ui.dart';
import 'package:timezone/data/latest_all.dart';

import 'ui_test.dart' show mount;

void main() {
  initializeTimeZones();
  for (final lang in ['en', 'ar', 'ur', 'bn', 'hi']) {
    testWidgets('Every page renders and scrolls in $lang', (t) async {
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
        expect(router.routeInformationProvider.value.uri.path, path);
        expect(page, findsOneWidget);
        expect(find.byType(ErrorWidget), findsNothing);
        final scroll = find
            .descendant(of: page, matching: find.byType(Scrollable))
            .first;
        final position = t.state<ScrollableState>(scroll).position;
        expect(position.viewportDimension, greaterThan(0));
        if (position.maxScrollExtent > 0) {
          await t.drag(scroll, const Offset(0, -240));
          await t.pumpAndSettle();
          expect(position.pixels, greaterThan(0), reason: path);
          position.jumpTo(position.maxScrollExtent);
          await t.pumpAndSettle();
          position.jumpTo(0);
          await t.pumpAndSettle();
        }
        expect(t.takeException(), isNull, reason: path);
        if (path == '/tools/prayer') {
          final guide = find.byIcon(Icons.menu_book_outlined).first;
          await t.ensureVisible(guide);
          await t.pumpAndSettle();
          await t.tap(guide);
          await t.pumpAndSettle();
          expect(find.byType(AlertDialog), findsOneWidget);
          final popup = find.byType(AlertDialog);
          final contents = find
              .descendant(of: popup, matching: find.byType(Scrollable))
              .first;
          final pos = t.state<ScrollableState>(contents).position;
          pos.jumpTo(pos.maxScrollExtent);
          await t.pumpAndSettle();
          await t.tap(
            find.descendant(of: popup, matching: find.byType(TextButton)),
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
    });
  }
}
