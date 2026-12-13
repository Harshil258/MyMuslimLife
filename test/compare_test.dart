import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:life/core/domain.dart';
import 'package:timezone/data/latest.dart';
import '../tool/compare_year.dart';

void main() {
  setUpAll(initializeTimeZones);
  String fixture(String id, {int shift = 0, int count = 366}) => jsonEncode({
    'city': 'Delhi',
    'zone': 'Asia/Kolkata',
    'source': id,
    'version': 'synthetic',
    'days': {
      for (var i = 0; i < count; i++)
        iso(DateTime.utc(2024, 1, 1 + i)): {
          for (final (j, name) in prayers.indexed) name: 100 * (j + 1) + shift,
        },
    },
  });
  test('Full leap year comparison cannot authorize import', () {
    final input = fixture('A');
    expect(
      compareYear(input, fixture('B', shift: 1), 'Delhi', 2024, 1),
      contains('1830 values'),
    );
    expect(() => reviewed(input, 'Delhi'), throwsFormatException);
  });
  test('Partial, identical source and excess deviation fail', () {
    for (final ref in [
      fixture('B', count: 365),
      fixture('A'),
      fixture('B', shift: 2),
    ]) {
      expect(
        () => compareYear(fixture('A'), ref, 'Delhi', 2024, 1),
        throwsFormatException,
      );
    }
  });
}
