import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:integration_test/integration_test.dart';
import 'package:life/core/store.dart';
import 'package:life/main.dart';
import 'package:material_ui/material_ui.dart';
import 'package:timezone/data/latest_all.dart';

import '../test/ui_test.dart' show mount;

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  initializeTimeZones();
  testWidgets('Every page renders and scrolls on the device', (t) async {
    final life = Life(
      initial()..addAll({
        'lang': 'en',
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
    await mount(t, life);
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
      debugPrint('Checked $path stage ${life.data["stage"]}');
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
