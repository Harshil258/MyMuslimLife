import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:life/core/engagement.dart';
import 'package:life/core/solar_prayer.dart';
import 'package:life/core/store.dart';
import 'package:life/main.dart';
import 'package:timezone/data/latest_all.dart';

import 'ui_test.dart' show mount;

void main() {
  initializeTimeZones();

  group('dailyAyahFor', () {
    test('is deterministic for a day and cycles cleanly with offset', () {
      final d = DateTime.utc(2026, 12, 27);
      final a = dailyAyahFor(d);
      final b = dailyAyahFor(d);
      expect(a, b);
      final next = dailyAyahFor(d, offset: 1);
      expect(next, isNot(a));
      final wrapped = dailyAyahFor(d, offset: curatedDailyAyahs.length);
      expect(wrapped, a);
      final neg = dailyAyahFor(d, offset: -1);
      expect(neg.$1, greaterThanOrEqualTo(1));
      expect(neg.$2, greaterThanOrEqualTo(1));
    });
  });

  group('EngagementEngine unit logic', () {
    final now = DateTime.utc(2026, 12, 27, 9, 30);

    test(
      'records events and updates preferred hour, affinity, and ayah count',
      () {
        final x = initial();
        EngagementEngine.recordEvent(
          x,
          type: FunnelEventType.opened,
          topic: LearningTopic.quranAyah,
          at: DateTime.utc(2026, 12, 27, 19, 15),
        );
        EngagementEngine.recordEvent(
          x,
          type: FunnelEventType.completed,
          topic: LearningTopic.quranAyah,
          at: DateTime.utc(2026, 12, 27, 19, 20),
        );
        expect(EngagementEngine.preferredHour(x), 19);
        expect(EngagementEngine.totalAyahsRead(x), 1);
        expect(EngagementEngine.activeDaysLast7(x, now), 1);
        expect(EngagementEngine.consecutiveIgnores(x), 0);
        expect(EngagementEngine.funnelStage(x, now), FunnelStage.building);
      },
    );

    test('caps event log at maxEventsKept', () {
      final x = initial();
      for (var i = 0; i < 150; i++) {
        EngagementEngine.recordEvent(
          x,
          type: FunnelEventType.opened,
          topic: LearningTopic.quranAyah,
          at: now.add(Duration(minutes: i)),
        );
      }
      final events = (x['engagement'] as Map)['events'] as List;
      expect(events.length, EngagementEngine.maxEventsKept);
    });

    test('transitions across funnel stages without shaming', () {
      final x = initial();
      expect(EngagementEngine.funnelStage(x, now), FunnelStage.newUser);

      // 5 active days in last 7 => consistent
      for (var i = 0; i < 5; i++) {
        EngagementEngine.recordEvent(
          x,
          type: FunnelEventType.completed,
          topic: LearningTopic.quranAyah,
          at: now.subtract(Duration(days: i)),
        );
      }
      expect(EngagementEngine.funnelStage(x, now), FunnelStage.consistent);

      // 2-day gap with history => returningAfterPause
      final x2 = initial();
      EngagementEngine.recordEvent(
        x2,
        type: FunnelEventType.completed,
        topic: LearningTopic.quranAyah,
        at: now.subtract(const Duration(days: 6)),
      );
      EngagementEngine.recordEvent(
        x2,
        type: FunnelEventType.completed,
        topic: LearningTopic.quranAyah,
        at: now.subtract(const Duration(days: 2)),
      );
      expect(
        EngagementEngine.funnelStage(x2, now),
        FunnelStage.returningAfterPause,
      );

      // 4+ day gap => slipping
      final x3 = initial();
      EngagementEngine.recordEvent(
        x3,
        type: FunnelEventType.completed,
        topic: LearningTopic.quranAyah,
        at: now.subtract(const Duration(days: 5)),
      );
      expect(EngagementEngine.funnelStage(x3, now), FunnelStage.slipping);

      // excusedUntil => pausedOrExcused
      x3['excusedUntil'] = '2026-12-30';
      expect(
        EngagementEngine.funnelStage(x3, now),
        FunnelStage.pausedOrExcused,
      );
    });

    test('respects weekly push cap, fatigue guard, and excused mode', () {
      final x = initial();
      for (var i = 0; i < 3; i++) {
        EngagementEngine.recordEvent(
          x,
          type: FunnelEventType.delivered,
          topic: LearningTopic.quranAyah,
          at: now.subtract(Duration(days: i)),
        );
      }
      final capped = EngagementEngine.decideNext(x, now);
      expect(capped.shouldSend, isFalse);
      expect(capped.reason, contains('Weekly cap'));

      final x2 = initial();
      for (var i = 0; i < 3; i++) {
        EngagementEngine.recordEvent(
          x2,
          type: FunnelEventType.ignored,
          topic: LearningTopic.quranAyah,
          at: now.subtract(Duration(days: i)),
        );
      }
      final fatigued = EngagementEngine.decideNext(x2, now);
      expect(fatigued.shouldSend, isFalse);
      expect(fatigued.reason, contains('Fatigue guard'));

      // One open resets consecutiveIgnores.
      EngagementEngine.recordEvent(
        x2,
        type: FunnelEventType.opened,
        topic: LearningTopic.quranAyah,
        at: now,
      );
      expect(EngagementEngine.decideNext(x2, now).shouldSend, isTrue);

      final x3 = initial()..['excusedUntil'] = '2026-12-28';
      expect(EngagementEngine.decideNext(x3, now).shouldSend, isFalse);
    });

    test('boosts Friday Jumuah and respects muted topics', () {
      final friday = DateTime.utc(2026, 12, 25, 9, 0); // Friday
      final x = initial();
      final d1 = EngagementEngine.decideNext(x, friday);
      expect(d1.topic, LearningTopic.jumuahKahf);
      expect(d1.deepLink, '/tools/quran/18');

      EngagementEngine.recordEvent(
        x,
        type: FunnelEventType.mutedTopic,
        topic: LearningTopic.jumuahKahf,
        at: friday,
      );
      final d2 = EngagementEngine.decideNext(x, friday);
      expect(d2.topic, isNot(LearningTopic.jumuahKahf));
    });

    test('exportCloudSnapshot is opt-in and excludes sensitive fields', () {
      final x = initial()
        ..['journal'] = [
          {'text': 'private diary'},
        ]
        ..['prayerLog'] = {'2026-12-27': 31}
        ..['excusedUntil'] = '2026-12-29'
        ..['city'] = 'Ahmedabad';
      expect(EngagementEngine.exportCloudSnapshot(x, now), {'optIn': false});

      x['cloudPersonalize'] = true;
      x['anonId'] = 'anon-1234';
      final snap = EngagementEngine.exportCloudSnapshot(x, now);
      expect(snap['optIn'], isTrue);
      expect(snap['anonId'], 'anon-1234');
      expect(snap.containsKey('journal'), isFalse);
      expect(snap.containsKey('prayerLog'), isFalse);
      expect(snap.containsKey('excusedUntil'), isFalse);
      expect(snap.containsKey('city'), isFalse);
      expect(snap['pausedOrExcused'], isTrue);

      EngagementEngine.resetPersonalization(x);
      expect(x.containsKey('engagement'), isFalse);
      expect(x.containsKey('cloudPersonalize'), isFalse);
    });

    test(
      'P1-18 simulated week respects 3/wk cap, prayer silence & hides slipping',
      () {
        final table = buildEstimatedTable(
          city: 'Ahmedabad',
          startDay: DateTime.utc(2026, 12, 26),
          methodId: 'karachi',
          hanafi: true,
          daysCount: 8,
        );
        final x = initial()
          ..['city'] = 'Ahmedabad'
          ..['zone'] = 'Asia/Kolkata'
          ..['table'] = table;

        // Seed 5+ day gap so internal stage == slipping, verify zero 'slipping' copy leaks.
        EngagementEngine.recordEvent(
          x,
          type: FunnelEventType.completed,
          topic: LearningTopic.quranAyah,
          at: DateTime.utc(2026, 12, 20, 8, 0),
        );

        final dhuhrMin = ((table['days'] as Map)['2026-12-27']['Dhuhr'] as int);
        // Inside Dhuhr prayer window -> held back!
        final duringDhuhr = DateTime.utc(2026, 12, 27, 0, 0).add(
          Duration(minutes: dhuhrMin - 330 + 3), // UTC = IST - 5:30
        );
        final dhuhrDecision = EngagementEngine.decideNext(x, duringDhuhr);
        expect(dhuhrDecision.shouldSend, isFalse);
        expect(dhuhrDecision.reason.toLowerCase(), isNot(contains('slipping')));

        // Simulated 7-day hourly dispatch respects <= 3 pushes/week & silence.
        var deliveredCount = 0;
        for (var d = 0; d < 7; d++) {
          for (var h = 0; h < 24; h++) {
            final probe = DateTime.utc(2026, 12, 27 + d, h, 5);
            final decision = EngagementEngine.decideNext(x, probe);
            expect(decision.reason.toLowerCase(), isNot(contains('slipping')));
            expect(decision.title.toLowerCase(), isNot(contains('slipping')));
            if (decision.shouldSend) {
              expect(EngagementEngine.inPrayerOrQuietWindow(x, probe), isFalse);
              EngagementEngine.recordEvent(
                x,
                type: FunnelEventType.delivered,
                topic: decision.topic,
                at: probe,
              );
              deliveredCount++;
            }
          }
        }
        expect(deliveredCount, lessThanOrEqualTo(3));
        expect(deliveredCount, 3);

        // User global opt-out suppresses all sends even when cap resets.
        x['nudgesOptOut'] = true;
        expect(
          EngagementEngine.decideNext(
            x,
            DateTime.utc(2027, 1, 10, 9, 0),
          ).shouldSend,
          isFalse,
        );
      },
    );
  });

  group('Engagement widgets', () {
    testWidgets('Daily Ayah marks read and advances on Today', (t) async {
      final table = buildEstimatedTable(
        city: 'Ahmedabad',
        startDay: DateTime.utc(2026, 12, 26),
        methodId: 'karachi',
        hanafi: true,
        daysCount: 10,
      );
      final life = Life(
        initial()..addAll({
          'stage': 8,
          'age': 'adult',
          'city': 'Ahmedabad',
          'lang': 'en',
          'table': table,
        }),
      )..clock = () => DateTime.utc(2026, 12, 27, 8, 0);
      await mount(t, life);
      await t.pumpAndSettle();

      final markBtn = find.text('Mark read');
      await t.ensureVisible(markBtn);
      await t.pumpAndSettle();
      await t.tap(markBtn);
      await t.pumpAndSettle();

      expect(find.text('Read today'), findsOneWidget);
      expect(EngagementEngine.totalAyahsRead(life.data), 1);

      final nextBtn = find.bySemanticsLabel('Next ayah');
      await t.ensureVisible(nextBtn);
      await t.tap(nextBtn);
      await t.pumpAndSettle();
      expect(life.data['dailyAyahOffset'], 1);
      expect(find.text('Mark read'), findsOneWidget);
    });

    testWidgets('Personalized learning screen toggles topic and cloud opt-in', (
      t,
    ) async {
      final life = Life(
        initial()..addAll({
          'stage': 8,
          'age': 'adult',
          'city': 'Ahmedabad',
          'lang': 'en',
        }),
      )..clock = () => DateTime.utc(2026, 12, 27, 8, 0);
      await mount(t, life);
      final router = GoRouter.of(t.element(find.byType(PageViewLife)));
      router.go('/settings/insights');
      await t.pumpAndSettle();

      expect(find.text('Active days (7d)'), findsOneWidget);
      expect(find.text('NEXT SMART REMINDER'), findsOneWidget);

      final topicSwitch = find.text('Calm Tasbih');
      await t.ensureVisible(topicSwitch);
      await t.tap(topicSwitch);
      await t.pumpAndSettle();
      final muted = ((life.data['engagement'] as Map)['muted'] as List);
      expect(muted, contains('tasbihMoment'));

      // Re-enable safely without mutating unmodifiable lists.
      await t.tap(topicSwitch);
      await t.pumpAndSettle();
      final mutedAfter = ((life.data['engagement'] as Map)['muted'] as List);
      expect(mutedAfter, isNot(contains('tasbihMoment')));

      final optIn = find.text('Opt in to anonymous cloud personalization');
      await t.ensureVisible(optIn);
      await t.tap(optIn);
      await t.pumpAndSettle();
      expect(life.data['cloudPersonalize'], isTrue);
      expect(life.data['anonId'], isNotEmpty);
    });
  });
}
