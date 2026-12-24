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
          Icons.bedtime_outlined,
          quietHours,
          d['quiet'] == null
              ? l.off
              : '${clockLabel(d['quiet']['start'])} – ${clockLabel(d['quiet']['end'])}',
        ),
        if (d['quiet'] != null)
          TextButton(
            onPressed: () => save((x) => x.remove('quiet')),
            child: Text(l.restore),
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
  Widget dynamicLeadCard() {
    final phase = homePhase(
      now: now,
      todayTimes: {for (final p in prayers) p: agenda.prayer(p, today)},
      ramadan: d['ramadan'] == true,
    );
    final lead = homeLeadCard(d, phase);
    final (label, icon, route) = switch (lead) {
      'jumuah' => ("Jumu'ah · Al-Kahf", Icons.mosque_outlined, '/tools/prayer'),
      'ramadan' => (l.ramadan, Icons.nights_stay, '/tools/ramadan'),
      'fajrPrep' => (
        '${l.fajr} · ${l.quietHours}',
        Icons.bedtime_outlined,
        '/settings',
      ),
      'quran' => ("Qur'an · ${l.daily}", Icons.menu_book_outlined, '/space'),
      'focus' => (l.focus, Icons.timer_outlined, '/plan/focus'),
      'tasbih' => (l.tasbih, Icons.touch_app_outlined, '/tools/tasbih'),
      _ => (l.upcoming, Icons.wb_twilight_rounded, '/tools/prayer'),
    };
    return panel([link(label, icon, () => go(route), l.today)], 1);
  }

  /// Weekly reflection entry: mercy-framed numbers + journal entry.
  Widget weeklyReflectionCard() {
    final log = Map<String, dynamic>.from((d['prayerLog'] as Map?) ?? {});
    final r = weeklyReflection(log, today);
    return panel([
      heading('${l.weekly} · ${l.review}'),
      Text(
        '${r.prayers}/35 · ${l.fajr} ${r.fajr}/7 · ${r.daysPresent}/7 ${l.calendar}',
        style: const TextStyle(
          fontWeight: FontWeight.w800,
          fontFeatures: [FontFeature.tabularFigures()],
        ),
      ),
      link(
        l.journal,
        Icons.lock_outline,
        () => go('/space/journal'),
        l.journalHint,
      ),
    ]);
  }

  /// Share/invite entry using existing content only: the user's own
  /// weekly numbers plus the app name, confirmed before sharing.
  Widget shareInviteCard() => panel([
    link(l.invite, Icons.share_outlined, () async {
      final log = Map<String, dynamic>.from((d['prayerLog'] as Map?) ?? {});
      final r = weeklyReflection(log, today);
      final text =
          'My Muslim Life · ${l.weekly} ${r.prayers}/35 · ${l.fajr} ${r.fajr}/7';
      if (!await confirm(l.invite, text) || !mounted) return;
      try {
        await native.invokeMethod('shareMeals', text);
      } catch (_) {
        if (mounted) msg(l.unavailable);
      }
    }, l.local),
  ]);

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
          ActionChip(
            label: Text(s),
            onPressed: () => editor(first: true, initialTitle: s),
          ),
      ],
    ),
    btn(l.add, () => editor(first: true), variant: BtnVariant.secondary),
  ];
}
