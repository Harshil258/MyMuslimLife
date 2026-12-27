part of '../../main.dart';

extension LearningInsightsUi on Home {
  List<Widget> learningInsights() {
    final decision = EngagementEngine.decideNext(d, now);
    final active7 = EngagementEngine.activeDaysLast7(d, now);
    final totalAyahs = EngagementEngine.totalAyahsRead(d);
    final weeklySent = EngagementEngine.weeklyPushCount(d, now);
    final ignores = EngagementEngine.consecutiveIgnores(d);
    final muted = (((d['engagement'] as Map?)?['muted'] as List?) ?? const [])
        .cast<String>()
        .toSet();
    final cloudOptIn = d['cloudPersonalize'] == true;
    final topicLabels = <LearningTopic, String>{
      LearningTopic.quranAyah: "Daily Qur'an Ayah",
      LearningTopic.adhkarMorning: 'Morning Adhkar',
      LearningTopic.adhkarEvening: 'Evening Adhkar',
      LearningTopic.jumuahKahf: "Jumu'ah · Al-Kahf",
      LearningTopic.fajrPrep: 'Fajr sleep prep',
      LearningTopic.hifzReview: 'Hifz revision',
      LearningTopic.ramadanKhatm: 'Ramadan Juz check-in',
      LearningTopic.tasbihMoment: 'Calm Tasbih',
    };
    final stageLabel = switch (decision.stage) {
      FunnelStage.newUser => 'Getting started',
      FunnelStage.building => 'Building rhythm',
      FunnelStage.consistent => 'Consistent',
      FunnelStage.slipping => 'Gentle comeback',
      FunnelStage.returningAfterPause => 'Returning',
      FunnelStage.pausedOrExcused => 'Paused / Excused',
    };

    return [
      // Summary hero (calm, zero guilt/shame)
      ReadingPanel(
        tone: tone(0),
        child: stack([
          heading('Your rhythm'),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '$active7 / 7',
                      style: const TextStyle(
                        fontSize: AppType.headline,
                        fontWeight: FontWeight.w800,
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),
                    Text(
                      'Active days (7d)',
                      style: LifeTheme.of(context).text.bodySmall,
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '$totalAyahs',
                      style: const TextStyle(
                        fontSize: AppType.headline,
                        fontWeight: FontWeight.w800,
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),
                    Text(
                      'Ayahs marked read',
                      style: LifeTheme.of(context).text.bodySmall,
                    ),
                  ],
                ),
              ),
            ],
          ),
          Text(
            '$stageLabel · Preferred time: ${formatLifeTime(context, decision.recommendedHour, 0)}',
            style: LifeTheme.of(context).text.bodySmall,
          ),
        ], gap: AppSpace.sm),
      ),

      // Next smart notification preview — keyline inset (zero card-in-card!)
      const SizedBox(height: AppSpace.xs),
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SectionLabel('Next smart reminder'),
          ReadingPanel(
            child: stack([
              Row(
                children: [
                  LifeIcon(
                    decision.shouldSend
                        ? LifeIconId.checkCircleFilled
                        : LifeIconId.notificationsPaused,
                    size: 18,
                    color: decision.shouldSend
                        ? colors.primary
                        : colors.secondary,
                  ),
                  const SizedBox(width: AppSpace.sm),
                  Expanded(
                    child: Text(
                      decision.shouldSend
                          ? 'Eligible to send'
                          : 'Held back · ${decision.reason}',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: decision.shouldSend
                            ? colors.primary
                            : colors.secondary,
                      ),
                    ),
                  ),
                ],
              ),
              DecoratedBox(
                decoration: BoxDecoration(
                  color: colors.primaryContainer.withValues(alpha: 0.45),
                  borderRadius: const BorderRadiusDirectional.only(
                    topEnd: Radius.circular(AppRadius.xs),
                    bottomEnd: Radius.circular(AppRadius.xs),
                  ),
                  border: BorderDirectional(
                    start: BorderSide(color: colors.primary, width: 3),
                  ),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(AppSpace.md),
                  child: stack([
                    Text(
                      decision.title,
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                    Text(
                      decision.body,
                      style: LifeTheme.of(context).text.bodySmall,
                    ),
                    Text(
                      'Opens: ${topicLabels[decision.topic] ?? "Qur'an"} · Sent this week: $weeklySent/${EngagementEngine.maxWeeklyAppNudges} · Skips: $ignores/${EngagementEngine.maxConsecutiveIgnores}',
                      style: LifeTheme.of(context).text.bodySmall,
                    ),
                  ], gap: AppSpace.xs),
                ),
              ),
              Text(
                'App-initiated reminders stay capped at 3/week and pause automatically during prayer windows, quiet hours, or after 3 ignores.',
                style: LifeTheme.of(context).text.bodySmall,
              ),
            ], gap: AppSpace.sm),
          ),
        ],
      ),

      // Topic controls
      const SizedBox(height: AppSpace.xs),
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SectionLabel('Learning topics'),
          ReadingPanel(
            child: stack([
              toggle(
                'Pause all learning nudges',
                d['nudgesOptOut'] == true,
                (v) => save((x) => x['nudgesOptOut'] = v, null, false),
              ),
              const LifeDivider(),
              for (final entry in topicLabels.entries)
                LifeSwitchRow(
                  contentPadding: EdgeInsets.zero,
                  title: Text(entry.value),
                  value: !muted.contains(entry.key.name),
                  onChanged: (enabled) => save(
                    (x) {
                      if (!enabled) {
                        EngagementEngine.recordEvent(
                          x,
                          type: FunnelEventType.mutedTopic,
                          topic: entry.key,
                          at: now,
                        );
                      } else {
                        final state = Map<String, dynamic>.from(
                          (x['engagement'] as Map?) ?? {},
                        );
                        final mutedList = List<dynamic>.from(
                          (state['muted'] as List?) ?? const [],
                        )..remove(entry.key.name);
                        state['muted'] = mutedList;
                        final aff = Map<String, dynamic>.from(
                          (state['affinity'] as Map?) ?? {},
                        );
                        aff[entry.key.name] = 1.0;
                        state['affinity'] = aff;
                        x['engagement'] = state;
                      }
                    },
                    null,
                    false,
                  ),
                ),
            ], gap: AppSpace.xs),
          ),
        ],
      ),

      // Opt-in privacy-first cloud sync for Firebase / Antigravity AI
      const SizedBox(height: AppSpace.xs),
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SectionLabel('Cloud & privacy'),
          ReadingPanel(
            child: stack([
              toggle(
                'Opt in to anonymous cloud personalization',
                cloudOptIn,
                (v) => save(
                  (x) {
                    x['cloudPersonalize'] = v;
                    if (v) x['anonId'] ??= const Uuid().v4();
                  },
                  null,
                  false,
                ),
              ),
              Text(
                'OFF by default (cloud server not connected in this local build). Even if enabled later, only anonymous topic weights, best hour, and stage sync — never your journal, prayer log, GPS, or excused dates.',
                style: LifeTheme.of(context).text.bodySmall,
              ),
              LifeButton(
                label: 'Reset personalization data',
                kind: LifeButtonKind.secondary,
                destructive: true,
                onPressed: () async {
                  if (!await confirm(
                    l.reset,
                    'Clear all local learning signals and topic preferences?',
                  )) {
                    return;
                  }
                  await save(
                    (x) => EngagementEngine.resetPersonalization(x),
                    null,
                    false,
                  );
                },
              ),
            ], gap: AppSpace.sm),
          ),
        ],
      ),
    ];
  }
}
