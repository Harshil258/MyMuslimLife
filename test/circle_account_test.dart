import 'package:flutter_riverpod/flutter_riverpod.dart';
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

  testWidgets('C02-C08 circle outbox flows and A01-A03 account hub', (t) async {
    if (t.binding is! LiveTestWidgetsFlutterBinding) {
      t.view.physicalSize = const Size(320, 760);
      t.view.devicePixelRatio = 1;
    }
    addTearDown(t.view.reset);

    final life = Life(
      initial()
        ..['stage'] = 8
        ..['age'] = 'adult'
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

    // Navigate to Tools -> Circle -> Create circle (C02)
    await _tap(t, 'Tools');
    await _tap(t, 'Circle');
    await _tap(t, 'Create circle');
    await t.enterText(find.byType(LifeField).at(0), 'Family');
    await t.enterText(find.byType(LifeField).at(1), 'Weekly planning');
    await t.pumpAndSettle();
    await _tap(t, 'Save');

    expect((life.data['circles'] as List).length, 1);
    expect((life.data['outbox'] as List).length, 1);
    // Landed on C06 Members — add member and verify
    expect(find.text('Adult'), findsOneWidget);
    await _tap(t, 'Add activity');
    await t.enterText(find.byType(LifeField).last, 'Zaid');
    await t.pumpAndSettle();
    await _tap(t, 'Save');
    expect((life.data['circles'][0]['members'] as List).length, 2);

    // Back to Circle -> Invite (C03) (pop members -> createCircle -> Circle)
    await t.tap(find.byType(LifeBackButton).first);
    await t.pumpAndSettle();
    await t.tap(find.byType(LifeBackButton).first);
    await t.pumpAndSettle();
    await _tap(t, 'Invitation');
    await _tap(t, 'Invitation · Family');
    final token = life.data['circles'][0]['invites'][0]['token'] as String;
    expect((life.data['circles'][0]['invites'] as List).length, 1);

    // Redeem invite code locally (C03)
    await _tap(t, 'Accept · Invitation');
    await t.enterText(find.byType(LifeField).last, token);
    await t.pumpAndSettle();
    await _tap(t, 'Save');
    await _tap(t, 'Continue');
    expect(life.data['circles'][0]['invites'][0]['used'], true);

    // Back to Circle -> Shared calendar (C04) & Item (C07)
    await t.tap(find.byType(LifeBackButton).first);
    await t.pumpAndSettle();
    await t.ensureVisible(
      find
          .byWidgetPredicate(
            (w) => w is LifeIcon && w.id == LifeIconId.calendarToday,
          )
          .last,
    );
    await t.pumpAndSettle();
    await t.tap(
      find
          .byWidgetPredicate(
            (w) => w is LifeIcon && w.id == LifeIconId.calendarToday,
          )
          .last,
    );
    await t.pumpAndSettle();
    await _tap(t, 'Add activity');
    await t.enterText(find.byType(LifeField).last, 'Dinner');
    await t.pumpAndSettle();
    await _tap(t, 'Save');
    await _tap(t, 'Dinner');
    await _tap(t, 'Accept');
    expect(life.data['circles'][0]['events'][0]['status'], 'accepted');
    await _tap(t, 'Edit');
    await t.enterText(find.byType(LifeField).last, 'Iftar Dinner');
    await t.pumpAndSettle();
    await _tap(t, 'Save');
    expect(life.data['circles'][0]['events'][0]['title'], 'Iftar Dinner');

    // Back to Circle -> Shared lists (C05)
    await t.tap(find.byType(LifeBackButton).first);
    await t.pumpAndSettle();
    await t.tap(find.byType(LifeBackButton).first);
    await t.pumpAndSettle();
    await _tap(t, 'Lists');
    await _tap(t, 'Add activity');
    await t.enterText(find.byType(LifeField).last, 'Groceries');
    await t.pumpAndSettle();
    await _tap(t, 'Save');
    await t.tap(find.byType(LifeCheckboxRow).first);
    await t.pumpAndSettle();
    expect(life.data['circles'][0]['items'][0]['done'], true);

    // Back to Circle -> Report (C08)
    await t.tap(find.byType(LifeBackButton).first);
    await t.pumpAndSettle();
    await _tap(t, 'Safety controls');
    await _tap(t, 'Safety controls');
    await t.enterText(find.byType(LifeField).last, 'Spam invite');
    await t.pumpAndSettle();
    await _tap(t, 'Save');
    expect((life.data['reports'] as List).length, 1);

    // Back to Tools -> Settings -> Account (A02, A01, A03)
    await t.tap(find.byType(LifeBackButton).first);
    await t.pumpAndSettle();
    final circleBack = find.byType(LifeBackButton).first;
    await t.ensureVisible(circleBack);
    await t.pumpAndSettle();
    await t.tap(circleBack);
    await t.pumpAndSettle();
    final settingsBtn = find
        .byWidgetPredicate((w) => w is LifeIcon && w.id == LifeIconId.settings)
        .last;
    await t.ensureVisible(settingsBtn);
    await t.pumpAndSettle();
    await t.tap(settingsBtn);
    await t.pumpAndSettle();
    await _tap(t, 'Account');
    await _tap(t, 'Sign in');
    expect(find.text('No account required'), findsOneWidget);
    await t.tap(find.byType(LifeBackButton).first);
    await t.pumpAndSettle();
    await _tap(t, 'Membership');
    expect(find.text('Remove ads · Support the project'), findsOneWidget);
  });
}
