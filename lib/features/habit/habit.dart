part of '../../main.dart';

/// Habit-first UI: notification plan, personalization, dynamic home
/// lead card, weekly reflection, share/invite and the onboarding
/// first-win. Existing l10n strings only; new concepts use proper
/// nouns already in the app (Adhkar, Jumu'ah, Al-Kahf, Qur'an) plus
/// numbers, never invented religious text.
extension HabitUi on Home {
  List<String> get struggleLabels => [
    l.fajr,
    "Qur'an",
    l.focus,
    l.tasbih,
    l.ramadan,
  ];
  static const struggleKeys = ['fajr', 'quran', 'focus', 'tasbih', 'ramadan'];

  String kindLabel(NotifyKind k) => switch (k) {
    NotifyKind.prePrayer =>
      '${l.upcoming} · -${d['prePrayerMinutes'] ?? 10} ${l.mins}',
    NotifyKind.adhan => l.prayer,
    NotifyKind.postPrayerAdhkar => 'Adhkar · ${l.fajr} / ${l.maghrib}',
    NotifyKind.morningAdhkar => 'Adhkar · ${l.sunrise}',
    NotifyKind.eveningAdhkar => 'Adhkar · ${l.asr}',
    NotifyKind.jumuah => "Jumu'ah · Al-Kahf",
    NotifyKind.ramadanSehri => '${l.ramadan} · ${l.suhoor}',
    NotifyKind.ramadanIftar => '${l.ramadan} · ${l.iftar}',
    NotifyKind.quran => "Qur'an · ${l.daily}",
    NotifyKind.bedtimeFajrPrep => '${l.fajr} · ${l.quietHours}',
    NotifyKind.streakRescue => '${l.review} · 1/${l.daily}',
  };

  /// User-facing notification plan: per-type toggles, tone, quiet
  /// hours (existing), and the hard cap shown as a feature. Enabling
  /// the plan is explicit; existing users get no surprise pings.
  Widget notificationPlanPanel() {
    final active = d['notifyPlan'] != null;
    return panel([
      heading(l.alerts),
      Text('≤2/${l.daily} · ≤7/${l.weekly} · ${l.local}'),
      toggle(l.alerts, active, (b) async {
        if (b && !await permission()) return;
        await save((x) {
          if (b) {
            x['notifyPlan'] = notifyPreset(d['notifyPreset'] ?? 1);
          } else {
            x.remove('notifyPlan');
          }
        });
      }),
      if (active) ...[
        choices(
          [l.simple, l.standard, l.expressive],
          d['notifyPreset'] ?? 1,
          (i) => save(
            (x) => x
              ..['notifyPreset'] = i
              ..['notifyPlan'] = notifyPreset(i),
          ),
        ),
        for (final k in NotifyKind.values)
          toggle(kindLabel(k), planEnabled(d, k), (b) async {
            if (b && !await permission()) return;
            await save((x) {
              final plan = Map<String, dynamic>.from(x['notifyPlan'] as Map);
              plan[k.name] = b;
              x['notifyPlan'] = plan;
            });
          }),
        Text('${l.upcoming} · ${l.fajr}'),
        choices(
          ['5', '10', '15', '30'],
          [5, 10, 15, 30].indexOf(d['prePrayerMinutes'] ?? 10),
          (i) => save((x) => x['prePrayerMinutes'] = [5, 10, 15, 30][i]),
        ),
        Text(l.calm),
        choices(
          [l.calm, l.steady, l.silent],
          d['tone'] ?? 0,
          (i) => save((x) => x['tone'] = i),
        ),
        link(
          l.quietHours,
          LifeIconId.bedtime,
          quietHours,
          d['quiet'] == null
              ? l.off
              : '${clockLabel(d['quiet']['start'])} – ${clockLabel(d['quiet']['end'])}',
        ),
        if (d['quiet'] != null)
          LifeButton(
            label: l.restore,
            kind: LifeButtonKind.text,
            onPressed: () => save((x) => x.remove('quiet')),
          ),
      ],
    ]);
  }

  /// Dynamic personalization: habit level (home dose), struggle,
  /// excused/period mode, Asr method, per-prayer masjid offsets and
  /// large-text respect (existing size choices, surfaced here too).
  Widget personalizationPanel() {
    final excused = excusedOn(d, today);
    return panel([
      heading(l.priority),
      Text(l.steps),
      choices(
        [l.simple, l.standard, l.expressive],
        habitLevel(d),
        (i) => save((x) => x['habitLevel'] = i),
      ),
      Text(l.priority),
      choices(
        struggleLabels,
        struggleKeys.indexOf(d['struggle'] ?? ''),
        (i) => save((x) => x['struggle'] = struggleKeys[i]),
      ),
      toggle(
        'Hide weekly rhythm strip',
        d['hideRhythm'] == true,
        (b) => save((x) {
          if (b) {
            x['hideRhythm'] = true;
          } else {
            x.remove('hideRhythm');
          }
        }),
      ),
      toggle(l.quiet, excused, (b) async {
        if (!b) {
          await save(
            (x) => x
              ..remove('excusedFrom')
              ..remove('excusedUntil'),
          );
          return;
        }
        var days = 5;
        final ok = await dialog<bool>(
          l.quiet,
          (c, set) => stack([
            Text(l.local),
            choices(
              ['1', '3', '5', '7'],
              [1, 3, 5, 7].indexOf(days),
              (i) => set(() => days = [1, 3, 5, 7][i]),
            ),
            Text(l.daily),
            btn(l.save, () => Navigator.pop(c, true)),
          ]),
        );
        if (ok == true) {
          await save(
            (x) => x
              ..['excusedFrom'] = iso(today)
              ..['excusedUntil'] = iso(today.add(Duration(days: days - 1))),
          );
        }
      }),
      if (excused) Text('${l.quiet} · ${d['excusedUntil']}'),
      Text(l.asr),
      choices(
        [l.standardAsr, l.hanafi],
        d['hanafi'] == true ? 1 : 0,
        (i) => save((x) => x['hanafi'] = i == 1),
      ),
      Text('${l.mosque} · ${l.offset}'),
      for (final (i, p) in prayers.indexed)
        row([
          Text(names[i]),
          choices(
            ['-10', '-5', '0', '+5', '+10'],
            [-10, -5, 0, 5, 10].indexOf(prayerOffset(d, p)),
            (v) => save((x) {
              final offsets = Map<String, dynamic>.from(
                (x['prayerOffsets'] as Map?) ?? {},
              );
              offsets[p] = [-10, -5, 0, 5, 10][v];
              x['prayerOffsets'] = offsets;
            }),
          ),
        ]),
      Text(l.textSize),
      choices(
        ['100%', '125%', '150%', '200%'],
        d['size'] ?? 0,
        (i) => save((x) => x['size'] = i),
      ),
    ]);
  }

  /// Dynamic home lead: one card chosen by struggle + time-of-day
  /// phase (Friday/Ramadan/night-Fajr/morning-Qur'an...), linking to
  /// the existing screen for that behaviour.
  Widget? dynamicLeadCard() {
    final phase = homePhase(
      now: now,
      todayTimes: {for (final p in prayers) p: agenda.prayer(p, today)},
      ramadan: d['ramadan'] == true,
    );
    final lead = homeLeadCard(d, phase);
    // Other destinations already have a shortcut or a seasonal row.
    // Never imply that the journal contains a licensed Qur'an reader.
    if (lead == 'fajrPrep' && !excusedOn(d, today) && !paused) {
      return sleepLink();
    }
    if (lead == 'tasbih' && !pinned(5)) {
      return link(l.tasbih, LifeIconId.touchApp, () => go('/tools/tasbih'));
    }
    return null;
  }

  Future<void> openFiveMinutesSheet() => dialog<void>(
    '5-Minute Reset',
    (c, _) => stack([
      Text(
        'Short on time or energy? Pick one calm micro-action right now:',
        style: textStyles.bodySmall,
      ),
      link("Read 1–2 minutes of Qur'an", LifeIconId.menuBook, () {
        Navigator.pop(c);
        go('/tools/quran');
      }),
      link('Short Adhkar chapter', LifeIconId.wbTwilight, () {
        Navigator.pop(c);
        go('/tools/adhkar');
      }),
      link('33-count Tasbih pause', LifeIconId.touchApp, () {
        Navigator.pop(c);
        go('/tools/tasbih');
      }),
    ]),
  );

  /// Shown only when prior activity is >7 days stale: shame-free restart.
  Widget? startAgainCard() {
    if (!shouldShowStartAgain(d, today)) return null;
    return ReadingPanel(
      tone: tone(0),
      child: stack([
        Row(
          children: [
            LifeIcon(LifeIconId.wbTwilight, color: colors.primary),
            const SizedBox(width: AppSpace.sm),
            const Expanded(
              child: Text(
                'Start Again — Fresh beginning today',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
              ),
            ),
          ],
        ),
        Text(
          'Every return counts. Pick one gentle step now with a clean slate.',
          style: textStyles.bodySmall,
        ),
        Wrap(
          spacing: AppSpace.sm,
          runSpacing: AppSpace.sm,
          children: [
            LifeButton(
              label: '5-Minutes session',
              onPressed: openFiveMinutesSheet,
            ),
            LifeButton(
              label: l.prayer,
              kind: LifeButtonKind.secondary,
              onPressed: () => go('/tools/prayer'),
            ),
            LifeButton(
              label: 'Dismiss',
              kind: LifeButtonKind.text,
              onPressed: () => save(
                (x) => x['startAgainDismissedAt'] = iso(today),
                null,
                false,
              ),
            ),
          ],
        ),
      ], gap: AppSpace.sm),
    );
  }

  /// Moment-aware card (§5.2) + direct 5-Minutes & Day Mode entry + Bedtime card at night.
  Widget adaptiveMomentCard() {
    final phase = homePhase(
      now: now,
      todayTimes: {for (final p in prayers) p: agenda.prayer(p, today)},
      ramadan: d['ramadan'] == true,
    );
    final info = adaptiveMomentInfo(d, phase, today, paused: paused);
    final showBedtime =
        (phase == 'night' || phase == 'preFajr' || phase == 'evening') &&
        !excusedOn(d, today) &&
        d['city'] != null &&
        d['table'] != null;
    return ReadingPanel(
      inset: AppSpace.md,
      child: stack([
        Text(
          info.title,
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
        ),
        Text(info.subtitle, style: textStyles.bodySmall),
        Wrap(
          spacing: AppSpace.sm,
          runSpacing: AppSpace.sm,
          children: [
            LifeButton(
              label: info.actionLabel,
              kind: LifeButtonKind.secondary,
              onPressed: () => go(info.route),
            ),
            LifeButton(
              label: '5 Minutes',
              kind: LifeButtonKind.text,
              icon: LifeIconId.schedule,
              onPressed: openFiveMinutesSheet,
            ),
            LifeButton(
              label: 'Day mode',
              kind: LifeButtonKind.text,
              icon: LifeIconId.tune,
              onPressed: () => go('/today/adapt'),
            ),
          ],
        ),
        if (showBedtime) sleepLink(),
      ], gap: AppSpace.xs),
    );
  }

  /// Keep personal history behind a deliberate reveal on shared phones.
  /// Shows a calm 7-day rhythm strip — no score, no fire icon, no shame.
  Widget weeklyReflectionCard() {
    final log = d['prayerLog'] as Map? ?? const {};
    final todayIso = iso(today);
    final yesterdayIso = iso(today.subtract(const Duration(days: 1)));
    final practice = Map<String, dynamic>.from(
      ((d['practiceLog'] as Map?)?[todayIso] as Map?) ?? const {},
    );
    final missedYesterdayOnly =
        !excusedOn(d, today) &&
        !excusedOn(d, today.subtract(const Duration(days: 1))) &&
        ((log[todayIso] as int?) ?? 0) == 0 &&
        ((log[yesterdayIso] as int?) ?? 0) == 0 &&
        log.isNotEmpty;
    final days = [
      for (var i = 6; i >= 0; i--) today.subtract(Duration(days: i)),
    ];
    final colors = LifeTheme.of(context).palette;
    return _WeeklyReveal(
      title: '${l.weekly} · ${l.checkIn}',
      children: [
        if (excusedOn(d, today))
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpace.sm),
            child: Text(
              'Excused pause active · Rhythm preserved gently on this device.',
              style: textStyles.bodySmall,
            ),
          )
        else if (missedYesterdayOnly)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpace.sm),
            child: Text(
              'Never miss twice · One prayer or 1 minute today restarts your week calmly.',
              style: textStyles.bodySmall,
            ),
          ),
        Padding(
          padding: const EdgeInsets.only(bottom: AppSpace.sm),
          child: Row(
            children: [
              for (final (idx, date) in days.indexed) ...[
                if (idx > 0) const SizedBox(width: 6),
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        height: 8,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(4),
                          color: excusedOn(d, date)
                              ? colors.secondaryContainer
                              : ((log[iso(date)] as int? ?? 0) != 0)
                              ? colors.primary
                              : colors.outlineVariant,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        DateFormat.E(
                          lang,
                        ).format(date).characters.take(2).toString(),
                        style: TextStyle(
                          fontSize: AppType.caption,
                          fontWeight: date == today
                              ? FontWeight.w800
                              : FontWeight.w500,
                          color: date == today
                              ? colors.primary
                              : colors.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
        if (!excusedOn(d, today)) ...[
          Wrap(
            spacing: AppSpace.sm,
            runSpacing: AppSpace.xs,
            children: [
              LifeChip(
                label: "Qur'an",
                selected: practice['quran'] == true,
                onTap: () => save(
                  (x) {
                    final map = Map<String, dynamic>.from(
                      (x['practiceLog'] as Map?) ?? const {},
                    );
                    final cur = Map<String, dynamic>.from(
                      (map[todayIso] as Map?) ?? const {},
                    );
                    cur['quran'] = !(cur['quran'] == true);
                    map[todayIso] = cur;
                    x['practiceLog'] = map;
                  },
                  null,
                  false,
                ),
              ),
              LifeChip(
                label: 'Adhkar',
                selected: practice['dhikr'] == true,
                onTap: () => save(
                  (x) {
                    final map = Map<String, dynamic>.from(
                      (x['practiceLog'] as Map?) ?? const {},
                    );
                    final cur = Map<String, dynamic>.from(
                      (map[todayIso] as Map?) ?? const {},
                    );
                    cur['dhikr'] = !(cur['dhikr'] == true);
                    map[todayIso] = cur;
                    x['practiceLog'] = map;
                  },
                  null,
                  false,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpace.xs),
          choices(
            const ['On time', 'Later', 'Skip (neutral)'],
            const [
              'onTime',
              'late',
              'skip',
            ].indexOf((practice['pace'] as String?) ?? 'onTime'),
            (i) => save(
              (x) {
                final map = Map<String, dynamic>.from(
                  (x['practiceLog'] as Map?) ?? const {},
                );
                final cur = Map<String, dynamic>.from(
                  (map[todayIso] as Map?) ?? const {},
                );
                cur['pace'] = const ['onTime', 'late', 'skip'][i];
                map[todayIso] = cur;
                x['practiceLog'] = map;
              },
              null,
              false,
            ),
          ),
        ],
        for (final date in days)
          if ((log[iso(date)] ?? 0) != 0 && !excusedOn(d, date))
            LifeRow(
              title: Text(stamp(date)),
              subtitle: Text(
                [
                  for (final (i, name) in names.take(5).indexed)
                    if ((log[iso(date)] as int) & (1 << i) != 0) name,
                ].join(' · '),
              ),
            ),
        link(
          l.journal,
          LifeIconId.lock,
          () => go('/space/journal'),
          l.journalHint,
        ),
        LifeButton(
          label: 'Hide rhythm',
          kind: LifeButtonKind.text,
          onPressed: () => save((x) => x['hideRhythm'] = true, null, false),
        ),
      ],
    );
  }

  // An invitation never includes private check-ins.
  Widget shareInviteCard() => link(l.invite, LifeIconId.share, () async {
    const text = 'My Muslim Life';
    if (!await confirm(l.invite, text) || !mounted) return;
    try {
      await native.invokeMethod('shareMeals', text);
    } catch (_) {
      if (mounted) msg(l.unavailable);
    }
  });

  /// Onboarding first win (<60s): mark a prayer now and/or set the
  /// first reminder, before any account or premium surface.
  List<Widget> firstWin() => [
    heading(l.today),
    habitPanel(),
    panel([
      heading(l.alerts),
      toggle(l.fajr, d['alerts'].contains('Fajr'), (b) async {
        if (b && !await permission()) return;
        await save((x) {
          if (b && !x['alerts'].contains('Fajr')) x['alerts'].add('Fajr');
          if (!b) x['alerts'].remove('Fajr');
          x['notifyPlan'] ??= notifyPreset(x['notifyPreset'] ?? 1);
        });
      }),
      Text(l.delay),
    ]),
    Wrap(
      spacing: AppSpace.sm,
      runSpacing: AppSpace.sm,
      children: [
        for (final s in [l.starterWalk, l.starterRead, l.starterFamily])
          LifeChip(
            label: s,
            onTap: () => editor(first: true, initialTitle: s),
          ),
      ],
    ),
    btn(l.add, () => editor(first: true), variant: BtnVariant.secondary),
    if (d['city'] != null && d['table'] != null) sleepLink(),
  ];
}

class _WeeklyReveal extends StatefulWidget {
  const _WeeklyReveal({required this.title, required this.children});
  final String title;
  final List<Widget> children;

  @override
  State<_WeeklyReveal> createState() => _WeeklyRevealState();
}

class _WeeklyRevealState extends State<_WeeklyReveal> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final colors = LifeTheme.of(context).palette;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: colors.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          LifeRow(
            contentPadding: const EdgeInsets.symmetric(
              horizontal: AppSpace.md,
              vertical: 12,
            ),
            leading: LifeIcon(LifeIconId.dateRange, color: colors.primary),
            title: Text(
              widget.title,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            trailing: LifeIcon(
              _expanded ? LifeIconId.arrowUpward : LifeIconId.expandMore,
              color: colors.onSurfaceVariant,
            ),
            onTap: () => setState(() => _expanded = !_expanded),
          ),
          if (_expanded)
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpace.md,
                0,
                AppSpace.md,
                AppSpace.md,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: widget.children,
              ),
            ),
        ],
      ),
    );
  }
}
