import 'package:flutter_test/flutter_test.dart';
import 'package:life/core/domain.dart';
import 'package:life/core/solar_prayer.dart';
import 'package:life/core/store.dart';
import 'package:timezone/data/latest_all.dart';

import 'ui_test.dart' show mount, tap;

void main() {
  initializeTimeZones();

  test('P1-13 neutral defaults exclude tradition-varying dates', () {
    final start = DateTime.utc(2026, 7, 1);
    final def = upcomingIslamicDays(start, count: 9);
    expect(def.map((e) => e.$1), hasLength(5));
    expect(def.any((e) => e.$1.contains('Ashura')), false);
    expect(def.any((e) => e.$1.contains('Rabi')), false);

    final optIn = upcomingIslamicDays(
      start,
      count: 9,
      includeTraditionDates: true,
    );
    expect(optIn.length, 9);
    expect(optIn.any((e) => e.$1 == '10 Muharram (Ashura)'), true);
  });

  test('P1-13 region-aware Hijri offset defaults', () {
    expect(defaultHijriOffsetForCity('Ahmedabad'), -1);
    expect(defaultHijriOffsetForCity('Karachi'), -1);
    expect(defaultHijriOffsetForCity('Makkah'), 0);
    expect(defaultHijriOffsetForCity(null), 0);
  });

  testWidgets('P1-13 Hijri calendar opt-in and local adjust persist', (
    t,
  ) async {
    final table = buildEstimatedTable(
      city: 'Ahmedabad',
      startDay: DateTime.utc(2026, 12, 26),
      methodId: 'karachi',
      hanafi: true,
      daysCount: 5,
    );
    final life = Life(
      initial()..addAll({
        'stage': 8,
        'age': 'adult',
        'city': 'Ahmedabad',
        'lang': 'en',
        'table': table,
      }),
    )..clock = () => DateTime.utc(2026, 12, 27, 4, 0);

    await mount(t, life);
    await tap(t, 'Tools');
    await tap(t, 'Hijri calendar');

    expect(find.textContaining('Civil estimate'), findsWidgets);
    expect(find.textContaining('Ashura'), findsNothing);

    await tap(t, 'Apply regional sighting default (-1 d)');
    expect(life.data['adjust'], -1);

    await tap(t, 'Community & tradition observances');
    expect(life.data['hijriTraditionDates'], true);
    expect(find.text('10 Muharram (Ashura)'), findsOneWidget);
  });
}
