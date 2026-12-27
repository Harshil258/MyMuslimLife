import 'package:flutter_test/flutter_test.dart';
import 'package:life/core/domain.dart';
import 'package:life/core/rating_gate.dart';
import 'package:life/core/share_cards.dart';
import 'package:life/core/solar_prayer.dart';
import 'package:life/core/store.dart';
import 'package:timezone/data/latest_all.dart';

void main() {
  initializeTimeZones();

  test('P1-15 share cards refuse wrong-city table and stamp method/source', () {
    final table = buildEstimatedTable(
      city: 'Ahmedabad',
      startDay: DateTime.utc(2027, 2, 18),
      methodId: 'karachi',
      hanafi: true,
      daysCount: 8,
    );
    final day = DateTime.utc(2027, 2, 18);
    final state = <String, dynamic>{
      'city': 'Mumbai', // mismatched city!
      'zone': 'Asia/Kolkata',
      'table': table,
      'ramadan': true,
    };
    expect(tableMatchesSelectedCity(state), false);
    expect(
      buildSehriIftarCard(
        Agenda(state),
        state,
        day,
        suhoorLabel: 'Suhoor',
        iftarLabel: 'Iftar',
      ),
      isNull,
    );
    expect(buildRamadanTimetableCard(Agenda(state), state, day), isNull);

    // Matching city produces stamped offline cards.
    state['city'] = 'Ahmedabad';
    state['masjid'] = {
      'name': 'Masjid Al-Noor',
      'jamaat': {'Dhuhr': 810},
      'commute': 12,
      'prep': 10,
    };
    final agenda = Agenda(state);
    final daily = buildSehriIftarCard(
      agenda,
      state,
      day,
      suhoorLabel: 'Suhoor',
      iftarLabel: 'Iftar',
    );
    expect(daily, isNotNull);
    final dailyText = daily!.toShareText();
    expect(dailyText, contains('Ahmedabad'));
    expect(dailyText, contains('karachi'));

    final week = buildRamadanTimetableCard(agenda, state, day, days: 7);
    expect(week, isNotNull);
    expect(week!.lines.length, 7);

    final leaveCard = buildLeaveByCard(
      agenda,
      state,
      DateTime.utc(2027, 2, 18, 1, 0),
    );
    expect(leaveCard, isNotNull);
    expect(leaveCard!.toShareText(), contains('Leave-by'));

    final duaCard = buildSourcedDuaCard(
      title: 'Morning',
      arabic: 'أَصْبَحْنَا وَأَصْبَحَ الْمُلْكُ لِلَّهِ',
      translation:
          'We have reached the morning and the dominion belongs to Allah',
      reference: 'Hisn al-Muslim 27 (Muslim)',
    );
    expect(duaCard.toShareText(), contains('Source: Hisn al-Muslim 27'));
  });

  test(
    'P1-16 post-success rating prompt obeys cooldown & error/excused guards',
    () {
      final now = DateTime.utc(2026, 12, 27, 12, 0);
      final state = initial()..addAll({'age': 'adult'});

      // Day 1 / no win -> never prompts
      expect(
        shouldShowRatingPrompt(
          state,
          now,
          justSucceeded: true,
          hadErrorInSession: false,
        ),
        false,
      );

      // 3 prayer days logged -> allowed after positive success without errors
      state['prayerLog'] = {
        '2026-12-25': 31,
        '2026-12-26': 31,
        '2026-12-27': 31,
      };
      expect(
        shouldShowRatingPrompt(
          state,
          now,
          justSucceeded: true,
          hadErrorInSession: true,
        ),
        false,
      );
      expect(
        shouldShowRatingPrompt(
          state,
          now,
          justSucceeded: true,
          hadErrorInSession: false,
        ),
        true,
      );

      // Cooldown respected after showing once
      markRatingPromptShown(state, now);
      expect(
        shouldShowRatingPrompt(
          state,
          now.add(const Duration(days: 30)),
          justSucceeded: true,
          hadErrorInSession: false,
        ),
        false,
      );
      final d100 = now.add(const Duration(days: 100));
      (state['prayerLog'] as Map)['2027-04-04'] = 31;
      (state['prayerLog'] as Map)['2027-04-05'] = 31;
      (state['prayerLog'] as Map)['2027-04-06'] = 31;
      expect(
        shouldShowRatingPrompt(
          state,
          d100,
          justSucceeded: true,
          hadErrorInSession: false,
        ),
        true,
      );
    },
  );
}
