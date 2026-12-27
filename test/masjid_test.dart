import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:life/core/domain.dart';
import 'package:life/core/masjid.dart';
import 'package:life/core/solar_prayer.dart';
import 'package:life/core/store.dart';
import 'package:life/design/components.dart';
import 'package:timezone/data/latest_all.dart';

import 'ui_test.dart' show mount, tap;

void main() {
  initializeTimeZones();

  test(
    'My Masjid resolves jamaat, multiple Friday congregations, leave-by and DST transitions',
    () {
      final table = buildEstimatedTable(
        city: 'London',
        startDay: DateTime.utc(2027, 3, 25),
        methodId: 'mwl',
        hanafi: false,
        daysCount: 10,
      );
      final state = <String, dynamic>{
        'city': 'London',
        'zone': 'Europe/London',
        'table': table,
        'masjid': MasjidConfig(
          name: 'East London Masjid',
          jamaatMinutes: const {'Fajr': 330, 'Dhuhr': 780, 'Isha': 1230},
          jumuahMinutes: const [795, 840], // 13:15 and 14:00
          selectedJumuahIndex: 1,
          commuteMinutes: 15,
          prepMinutes: 10,
          updatedAtIso: '2027-03-26',
        ).toMap(),
      };
      final agenda = Agenda(state);

      // Friday (2027-03-26) uses selected Jumu'ah congregation 14:00 -> leave by 13:45 -> prep 13:35
      final friPlan = computeLeaveByForPrayer(
        agenda,
        state,
        'Dhuhr',
        DateTime.utc(2027, 3, 26),
      )!;
      expect(friPlan.isUserMasjid, true);
      expect(friPlan.jamaat.hour, 14);
      expect(friPlan.jamaat.minute, 0);
      expect(friPlan.leaveBy.hour, 13);
      expect(friPlan.leaveBy.minute, 45);
      expect(friPlan.prepStart.hour, 13);
      expect(friPlan.prepStart.minute, 35);

      // Saturday -> Sunday London spring-forward DST (2027-03-28, clocks jump 01:00 -> 02:00)
      final dstFajr = computeLeaveByForPrayer(
        agenda,
        state,
        'Fajr',
        DateTime.utc(2027, 3, 28),
      )!;
      expect(dstFajr.jamaat.timeZoneOffset.inHours, 1);
      expect(dstFajr.jamaat.hour, 5);
      expect(dstFajr.jamaat.minute, 30);
      expect(dstFajr.leaveBy.hour, 5);
      expect(dstFajr.leaveBy.minute, 15);
    },
  );

  test('extractJamaatDraft parses timetable text without touching storage', () {
    final draft = extractJamaatDraft(
      'Al-Noor Masjid Timetable\nFajr 05:45\nZuhr 13:15\nAsr 16:45\nMaghrib 18:12\nIsha 19:50',
    );
    expect(draft['Fajr'], 5 * 60 + 45);
    expect(draft['Dhuhr'], 13 * 60 + 15);
    expect(draft['Asr'], 16 * 60 + 45);
    expect(draft['Maghrib'], 18 * 60 + 12);
    expect(draft['Isha'], 19 * 60 + 50);
    expect(extractJamaatDraft('No times here'), isEmpty);
  });

  testWidgets(
    'P1-03 import never saves unconfirmed times and confirmed times show Your masjid + Leave by',
    (t) async {
      final life = Life(
        initial()..addAll({
          'stage': 8,
          'age': 'adult',
          'city': 'Ahmedabad',
          'lang': 'en',
          'calcMethod': 'karachi',
          'table': buildEstimatedTable(
            city: 'Ahmedabad',
            startDay: DateTime.utc(2026, 12, 26),
            methodId: 'karachi',
            hanafi: true,
            daysCount: 7,
          ),
        }),
      )..clock = () => DateTime.utc(2026, 12, 27, 6);

      await mount(t, life);
      await tap(t, 'Tools');
      await tap(t, 'Prayer times');

      Future<void> openImport() async {
        final target = find.text('Import jamaat text (review first)');
        await t.scrollUntilVisible(
          target,
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await t.pumpAndSettle();
        await t.tap(target);
        await t.pumpAndSettle();
      }

      // Cancel confirmation -> must NOT save anything into life.data['masjid'].
      await openImport();
      await t.enterText(
        find.byType(LifeField).last,
        'Fajr 06:00 Dhuhr 13:30 Asr 17:00',
      );
      await t.pumpAndSettle();
      await tap(t, 'Preview');
      expect(find.textContaining('Confirm Your masjid times'), findsOneWidget);
      await tap(t, 'Cancel');
      expect(life.data['masjid'], isNull);

      // Confirm -> saves offline and renders "Your masjid" + "Leave by".
      await openImport();
      await t.enterText(find.byType(LifeField).last, 'Fajr 06:00 Dhuhr 13:30');
      await t.pumpAndSettle();
      await tap(t, 'Preview');
      await tap(t, 'Save');
      expect(life.data['masjid'], isNotNull);
      expect(find.textContaining('Your masjid'), findsWidgets);
      expect(find.textContaining('Leave by'), findsWidgets);
    },
  );
}
