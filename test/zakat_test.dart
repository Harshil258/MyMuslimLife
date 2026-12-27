import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:life/core/store.dart';
import 'package:life/design/components.dart';
import 'package:timezone/data/latest_all.dart';

import 'ui_test.dart' show mount, tap;

void main() {
  initializeTimeZones();

  testWidgets('Zakat calculator computes 2.5% above Nisab and respects reset', (
    t,
  ) async {
    final life = Life(
      initial()
        ..addAll({'stage': 8, 'age': 'adult', 'city': 'London', 'lang': 'en'}),
    );
    await mount(t, life);
    await tap(t, 'Tools');
    await tap(t, 'Zakat calculator');

    final fields = find.byType(LifeField);
    expect(fields, findsNWidgets(6));

    // Cash = 100000, Debts = 20000, Nisab = 50000 -> Net = 80000, Zakat = 2000
    await t.enterText(fields.at(0), '100000');
    await t.enterText(fields.at(4), '20000');
    await t.enterText(fields.at(5), '50000');
    await t.pumpAndSettle();

    expect(find.text('80000'), findsOneWidget);
    expect(find.text('2000'), findsOneWidget);

    // Raise Nisab above net -> Below Nisab threshold
    await t.enterText(fields.at(5), '90000');
    await t.pumpAndSettle();
    expect(find.text('Below Nisab threshold'), findsOneWidget);

    // Reset clears inputs
    await tap(t, 'Reset');
    expect(find.text('Below Nisab threshold'), findsNothing);
    expect(
      t.widget<EditableText>(find.byType(EditableText).first).controller.text,
      isEmpty,
    );
  });
}
