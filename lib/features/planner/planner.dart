part of '../../main.dart';

extension Planner on Home {
  List<String> get titles => [l.prayer, l.steps, l.focus, l.lists];
  List<Widget> cardSwitches() => [
    for (final int i in d['cards'])
      toggle(
        titles[i],
        !d['hidden'].contains(i),
        (v) => save((x) => v ? x['hidden'].remove(i) : x['hidden'].add(i)),
      ),
  ];
  Widget familyPriority() => toggle(
    l.familyPin,
    d['familyPin'] == true,
    (v) => save((x) => x['familyPin'] = v),
  );
  List<Widget> cards() {
    final active = (d['cards'] as List)
        .cast<int>()
        .where((id) => !d['hidden'].contains(id))
        .toList();
    return [
      panel([
        heading(l.preview),
        if (active.isEmpty)
          Text(l.empty)
        else
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [for (final id in active) LifeChip(label: titles[id])],
          ),
      ]),
      panel([familyPriority()]),
      for (final (index, id) in (d['cards'] as List).cast<int>().indexed)
        stack([
          toggle(
            titles[id],
            !d['hidden'].contains(id),
            (v) =>
                save((x) => v ? x['hidden'].remove(id) : x['hidden'].add(id)),
          ),
          row([
            for (final delta in [-1, 1])
              if (index + delta >= 0 && index + delta < d['cards'].length)
                LifeIconButton(
                  kind: LifeIconButtonKind.outlined,
                  tooltip: delta < 0
                      ? WidgetsLocalizations.of(context).reorderItemUp
                      : WidgetsLocalizations.of(context).reorderItemDown,
                  icon: delta < 0
                      ? LifeIconId.arrowUpward
                      : LifeIconId.arrowDownward,
                  onPressed: () => save((x) {
                    final List cards = x['cards'];
                    final old = cards.indexOf(id);
                    cards.removeAt(old);
                    cards.insert(old + delta, id);
                  }),
                ),
          ]),
        ]),
      LifeButton(
        label: l.reset,
        kind: LifeButtonKind.secondary,
        onPressed: () => save(
          (x) => x
            ..['cards'] = [0, 1, 2, 3]
            ..['hidden'] = []
            ..['pins'] = []
            ..remove('familyPin'),
        ),
      ),
    ];
  }

  /// Private, reversible check-ins are independent of the prayer schedule.
  Widget habitPanel() {
    final log = Map<String, dynamic>.from((d['prayerLog'] as Map?) ?? {});
    final mask = (log[iso(today)] as int?) ?? 0;
    final scheme = LifeTheme.of(context).palette;
    return stack([
      Row(
        children: [
          Expanded(child: heading(l.checkIn)),
          const SizedBox(width: 8),
          const Rosette(size: 22),
        ],
      ),
      if (excusedOn(d, today))
        Text(l.quiet, style: TextStyle(color: scheme.onSurfaceVariant))
      else
        PrayerChecks(
          labels: names.take(5).toList(),
          mask: mask,
          change: (i, v) => save(
            (x) {
              final m = Map<String, dynamic>.from(
                (x['prayerLog'] as Map?) ?? {},
              );
              final cur = (m[iso(today)] as int?) ?? 0;
              m[iso(today)] = v ? cur | (1 << i) : cur & ~(1 << i);
              final cutoff = iso(today.subtract(const Duration(days: 400)));
              m.removeWhere((k, _) => k.compareTo(cutoff) < 0);
              x['prayerLog'] = m;
            },
            null,
            false,
          ),
        ),
    ], gap: AppSpace.sm);
  }

  List<Widget> occasionLinks() {
    final next = upcomingIslamicDays(
      today,
      adjust: agenda.dateAdjustment(today),
      count: 1,
      includeTraditionDates: d['hijriTraditionDates'] == true,
    );
    return [
      if (today.weekday == DateTime.friday)
        ReadingPanel(
          inset: AppSpace.md,
          tone: tone(1),
          child: stack([
            link(
              "Jumu'ah · Surah Al-Kahf",
              LifeIconId.mosque,
              () => go('/tools/quran/18'),
              'Read offline · $place',
            ),
            toggle(
              'Friday Jumu’ah mode (opt-in)',
              d['fridayMode'] == true,
              (v) => save((x) => x['fridayMode'] = v, null, false),
            ),
          ], gap: AppSpace.xs),
        ),
      if (next.isNotEmpty)
        link(
          next.first.$1,
          LifeIconId.nightlight,
          () => go('/tools/hijri'),
          '${stamp(next.first.$2)} · ${l.estimate}',
        ),
    ];
  }

  bool get paused => (d['pause'] ?? 0) > now.millisecondsSinceEpoch;
  Widget dateHeader() => LifePressable(
    onTap: () => go('/plan/day'),
    borderRadius: BorderRadius.circular(12),
    child: ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 48),
      child: Row(
        children: [
          Expanded(
            child: Text(
              '${stamp(today)}  ·  ${localDateLabel(today)} AH',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: colors.onSurfaceVariant,
              ),
            ),
          ),
          LifeIcon(
            LifeIconId.calendarToday,
            size: 18,
            color: colors.onSurfaceVariant,
          ),
        ],
      ),
    ),
  );

  bool get useDayCover =>
      (d['cards'] as List)
          .where((id) => !d['hidden'].contains(id))
          .firstOrNull ==
      0;
  List<Widget> dashboard() {
    final entries = agenda
        .on(today)
        .where((e) => !e.done && agenda.visible(e, now))
        .toList();
    final active = (d['cards'] as List)
        .where((v) => !d['hidden'].contains(v))
        .toList();
    final lead = dynamicLeadCard();
    final restart = startAgainCard();
    final moment = adaptiveMomentCard();
    final content = <Widget>[];
    if (shouldSuggestRamadan(d, life.clock())) {
      content.add(
        panel([
          heading('Ramadan tools available'),
          Text(
            'Turn on Suhoor/Iftar times, flexible Khatm, and private fast tracking? Never switches automatically without your choice.',
            style: textStyles.bodySmall,
          ),
          Wrap(
            spacing: AppSpace.sm,
            children: [
              btn(
                'Enable Ramadan mode',
                () => save((x) => x['ramadan'] = true),
              ),
              LifeButton(
                label: 'Not now',
                kind: LifeButtonKind.text,
                onPressed: () => save(
                  (x) => x['ramadanPromptDismissed'] = true,
                  null,
                  false,
                ),
              ),
            ],
          ),
        ]),
      );
    }
    if (isShawwalBridgeWindow(d, life.clock()) && d['shawwalAnchor'] == null) {
      content.add(
        panel([
          heading('After Ramadan · Keep one anchor'),
          Text(
            'Eid Mubarak. Carry just one calm practice forward into Shawwal:',
            style: textStyles.bodySmall,
          ),
          Wrap(
            spacing: AppSpace.xs,
            runSpacing: AppSpace.xs,
            children: [
              for (final (id, lbl) in shawwalAnchors)
                LifeChip(
                  label: lbl,
                  selected: d['shawwalAnchor'] == id,
                  onTap: () => save(
                    (x) {
                      x['shawwalAnchor'] = id;
                      x['postEidPlusShown'] = true;
                    },
                    lbl,
                    false,
                  ),
                ),
            ],
          ),
          if (d['postEidPlusShown'] != true)
            LifeButton(
              label: 'Optional: Remove ads post-Eid',
              kind: LifeButtonKind.text,
              onPressed: () async {
                await save((x) => x['postEidPlusShown'] = true, null, false);
                go('/account/plus');
              },
            ),
        ]),
      );
    }
    if (today.weekday == DateTime.friday && d['fridayMode'] == true) {
      final masjid = MasjidConfig.fromState(d);
      final jCheck = Map<String, dynamic>.from(
        (d['fridayChecklist'] as Map?) ?? const {},
      );
      final jPlan = computeLeaveByForPrayer(agenda, d, 'Dhuhr', today);
      content.add(
        ReadingPanel(
          tone: tone(1),
          child: stack([
            heading("Jumu'ah preparation"),
            if (jPlan != null)
              Text(
                'Congregation ${time(jPlan.jamaat)} · Leave by ${time(jPlan.leaveBy)}',
                style: textStyles.bodySmall.copyWith(color: colors.primary),
              )
            else if (masjid.jumuahMinutes.isNotEmpty)
              Text(
                'Jumu’ah ${formatMinutes24(masjid.jumuahMinutes[masjid.selectedJumuahIndex])}',
                style: textStyles.bodySmall,
              ),
            for (final (id, label) in fridayChecklistItems)
              LifeCheckboxRow(
                contentPadding: EdgeInsets.zero,
                value: jCheck['${iso(today)}:$id'] == true,
                title: Text(label),
                onChanged: (v) => save(
                  (x) {
                    final map = Map<String, dynamic>.from(
                      (x['fridayChecklist'] as Map?) ?? const {},
                    );
                    map['${iso(today)}:$id'] = v;
                    x['fridayChecklist'] = map;
                  },
                  null,
                  false,
                ),
              ),
            LifeButton(
              label: 'Open Surah Al-Kahf (offline)',
              kind: LifeButtonKind.secondary,
              onPressed: () => go('/tools/quran/18'),
            ),
          ]),
        ),
      );
    }
    for (var i = 0; i < active.length; i++) {
      final n = active[i];
      if (n == 0) {
        if (useDayCover) {
          content.add(
            DayCover(
              title: l.today,
              date: '${stamp(today)}  ·  ${localDateLabel(today)} AH',
              settingsLabel: l.settings,
              openDate: () => go('/plan/day'),
              openSettings: () => go('/settings'),
              answer: hero(cover: true),
            ),
          );
        } else {
          content.add(hero());
        }
        if (useDayCover) content.add(habitPanel());
        if (restart != null) content.add(restart);
        content.add(moment);
        if (lead != null && !active.contains(1)) content.add(lead);
        continue;
      }
      if (n == 1) {
        content.add(
          stack([
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: AppSpace.sm,
              children: [
                heading(l.steps),
                LifeButton(
                  label: l.adjust,
                  kind: LifeButtonKind.text,
                  icon: LifeIconId.tune,
                  onPressed: () => go('/today/adapt'),
                ),
              ],
            ),
            if (lead != null) lead,
            if (entries.isEmpty && lead == null)
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpace.sm),
                child: Text(
                  l.empty,
                  style: TextStyle(
                    color: LifeTheme.of(context).palette.onSurfaceVariant,
                  ),
                ),
              ),
            for (final e in entries.take(d['style'] == 0 ? 1 : homeStepDose(d)))
              taskTile(e),
          ], gap: 0),
        );
        continue;
      }
      Widget quick(int k) => k == 2
          ? shortcut(l.focus, LifeIconId.timer, '/plan/focus', 1)
          : shortcut(l.lists, LifeIconId.checklist, '/plan/lists', 2);
      final followsSteps = i > 0 && active[i - 1] == 1;
      final shortcuts = tiles([
        quick(n),
        if (i + 1 < active.length && active[i + 1] >= 2) quick(active[++i]),
      ]);
      if (followsSteps) {
        final steps = content.removeLast();
        content.add(stack([steps, shortcuts], gap: AppSpace.sm));
      } else {
        content.add(shortcuts);
      }
    }
    return [
      // Respect custom order, including an explicitly hidden prayer card.
      ...content,
      if (!active.contains(0) && restart != null) restart,
      if (!active.contains(0)) moment,
      if (!active.contains(0) && !active.contains(1) && lead != null) lead,
      if (!useDayCover) habitPanel(),
      if (d['quranLastRead'] is Map)
        link(
          "Continue Qur'an · ${d['quranLastRead']['name'] ?? 'Surah'} (${d['quranLastRead']['surah']}:${d['quranLastRead']['ayah']})",
          LifeIconId.menuBook,
          () => go(
            '/tools/quran/${d['quranLastRead']['surah']}?ayah=${d['quranLastRead']['ayah']}',
          ),
        ),
      dailyAyahCard(),
      ...occasionLinks(),
      if (habitLevel(d) > 0 && d['hideRhythm'] != true) weeklyReflectionCard(),
      if (habitLevel(d) > 0) shareInviteCard(),
      if (d['trip'] != null)
        link(l.backHome, LifeIconId.flightLand, endTrip, tripLine),
      if (busyToday)
        link(l.busy, LifeIconId.filterList, () => go('/today/adapt')),
      if (paused)
        link(l.quiet, LifeIconId.notificationsPaused, () => go('/today/adapt')),
      if (d['familyPin'] == true)
        link(l.familyPin, LifeIconId.groups, () => go('/circle')),
      if ([0, 1, 2, 5, 6, 7].any(pinned))
        tiles([
          for (final (i, item) in toolItems.indexed)
            if (i != 3 && i != 4 && pinned(i))
              shortcut(item.$1, item.$2, item.$3, i % 4),
        ]),
      if (d['ramadan'] == true && !pinned(2))
        link(l.ramadan, LifeIconId.nightsStay, () => go('/tools/ramadan')),
      row([
        LifeButton(
          label: l.summary,
          kind: LifeButtonKind.text,
          icon: LifeIconId.volumeUp,
          onPressed: () async {
            try {
              if (await native.invokeMethod<bool>('speak', [
                        lang,
                        [
                          stamp(today),
                          ...entries.map((e) => e.task['title']),
                        ].join('. '),
                        [0.75, 1.0, 1.25, 1.5][d['speed'] ?? 1],
                      ]) !=
                      true &&
                  mounted) {
                msg(l.unavailable);
              }
            } catch (_) {
              if (mounted) msg(l.unavailable);
            }
          },
        ),
        LifeButton(
          label: l.stop,
          kind: LifeButtonKind.text,
          onPressed: () async {
            try {
              await native.invokeMethod('stop');
            } catch (_) {
              if (mounted) msg(l.unavailable);
            }
          },
        ),
        LifeButton(
          label: l.edit,
          kind: LifeButtonKind.text,
          icon: LifeIconId.dashboardCustomize,
          onPressed: () => go('/today/edit'),
        ),
      ]),
    ];
  }

  List<Widget> adapt() {
    final curMode = (d['dayMode'] as String?) ?? 'normal';
    return [
      panel([
        heading('Day mode'),
        Text(
          'Switch context without losing or deleting any planned tasks.',
          style: textStyles.bodySmall,
        ),
        Wrap(
          spacing: AppSpace.xs,
          runSpacing: AppSpace.xs,
          children: [
            for (final (id, label) in dayModeOptions)
              LifeChip(
                label: label,
                selected: curMode == id,
                onTap: () => save((x) => x['dayMode'] = id, label, false),
              ),
          ],
        ),
      ]),
      panel([
        heading(l.quiet),
        Text(l.delay),
        if (paused) ...[
          Text(
            '${stamp(tz.TZDateTime.fromMillisecondsSinceEpoch(agenda.zone, d['pause']))} · ${time(tz.TZDateTime.fromMillisecondsSinceEpoch(agenda.zone, d['pause']))}',
            style: const TextStyle(
              fontWeight: FontWeight.w700,
              fontFeatures: [FontFeature.tabularFigures()],
            ),
          ),
          btn(l.restore, () => save((x) => x.remove('pause'))),
        ],
        row([
          for (final hours in [1, 4, 12, 24])
            Builder(
              builder: (_) {
                final label = hours == 1
                    ? l.oneHour
                    : '${NumberFormat.decimalPattern(lang).format(hours)} ${l.hours}';
                return LifeButton(
                  label: label,
                  kind: LifeButtonKind.secondary,
                  onPressed: () async {
                    if (await confirm(l.quiet, label)) {
                      await save(
                        (x) => x['pause'] = now
                            .add(Duration(hours: hours))
                            .millisecondsSinceEpoch,
                      );
                    }
                  },
                );
              },
            ),
        ]),
      ], 1),
      heading(l.flex),
      if (!agenda.on(today).any((e) => e.task['mode'] == 0 && !e.done))
        panel([Text(l.empty)]),
      for (final e in agenda.on(today))
        if (e.task['mode'] == 0 && !e.done)
          link(
            e.task['title'],
            LifeIconId.arrowForward,
            () => postpone(e),
            l.later,
          ),
      ...modes(),
      location(),
    ];
  }

  List<Widget> planner({bool review = false}) {
    final es = agenda.on(day).where((e) => !review || !e.done).toList();
    return [
      if (review) ...[
        bar(),
        Text(
          place,
          style: TextStyle(
            color: LifeTheme.of(context).palette.onSurfaceVariant,
            fontWeight: FontWeight.w600,
          ),
        ),
        if (es.isEmpty)
          panel([
            Center(
              child: LifeAvatar(
                radius: 24,
                backgroundColor: tone(0),
                child: LifeIcon(
                  LifeIconId.eventAvailable,
                  color: colors.primary,
                ),
              ),
            ),
            Center(child: heading(l.empty)),
            btn(l.add, () => editor()),
          ]),
        if (!day.isAfter(today) &&
            es.any((e) => e.task['mode'] == 0 || e.task['mode'] == 3))
          btn(l.later, () => dayChange(true, reviewDate: day)),
        for (final e in es) taskTile(e),
      ] else ...[
        calendarHeader(),
        // Category filter stays mounted even on an empty day so its
        // position and selected state never jump.
        Semantics(
          container: true,
          label: l.category,
          child: choices(
            [l.all, l.work, l.personal, l.home, l.study],
            planCategory == null ? 0 : planCategory! + 1,
            (i) => setPlanCategory(i == 0 ? null : i - 1),
          ),
        ),
        ...timeline(
          planCategory == null
              ? es
              : es.where((e) => e.task['category'] == planCategory).toList(),
        ),
        const SizedBox(height: AppSpace.xs),
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SectionLabel('Planner tools'),
            ReadingPanel(
              child: Column(
                children: [
                  link(l.review, LifeIconId.history, () => go('/plan/review')),
                  const LifeDivider(height: AppSpace.md),
                  link(l.lists, LifeIconId.list, () => go('/plan/lists')),
                  const LifeDivider(height: AppSpace.md),
                  link(l.focus, LifeIconId.timer, () => go('/plan/focus')),
                  if (d['age'] == 'adult') ...[
                    const LifeDivider(height: AppSpace.md),
                    link(l.ics, LifeIconId.eventAvailable, importCalendar),
                  ],
                ],
              ),
            ),
          ],
        ),
      ],
    ];
  }

  Future<void> importCalendar() async {
    var value = '';
    final raw = await dialog<String>(
      l.ics,
      (c, _) => stack([
        LifeField(
          maxLines: 7,
          label: 'Paste calendar event (.ics)',
          onChanged: (v) => value = v,
        ),
        btn(l.preview, () => Navigator.pop(c, value)),
      ]),
    );
    if (raw == null) return;
    try {
      final item = calendarEvent(raw, agenda.zone);
      if ((d['tasks'] as List).any((v) => v['id'] == item['id'])) {
        msg(l.existing);
        return;
      }
      final at = date(item['date']);
      final e = agenda.resolve(item, at)!;
      if (await confirm(
        l.readOnly,
        "${item['title']} · ${stamp(at)} · ${describe(e)}",
      )) {
        if (await save((x) => x['tasks'].add(item), item['title']) && mounted)
          choose(at);
      }
    } on FormatException {
      msg(l.invalid);
    }
  }

  Data task(Data x, Entry e) =>
      x['tasks'].firstWhere((t) => t['id'] == e.task['id']);
  String describe(Entry e) =>
      "${e.task['mode'] == 0
          ? l.flex
          : e.task['mode'] == 3
          ? l.none
          : time(e.time)} · ${e.length} ${l.mins}";
  Widget taskTile(Entry e) => DecoratedBox(
    decoration: BoxDecoration(
      color: d['style'] == 2 ? tone(e.task['category'] ?? 0) : colors.surface,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: colors.outlineVariant),
    ),
    child: LifeRow(
      contentPadding: const EdgeInsetsDirectional.fromSTEB(8, 8, 16, 8),
      leading: e.task['uid'] != null
          ? LifeIcon(LifeIconId.event, color: colors.primary)
          : Semantics(
              label: e.task['title'],
              child: LifeCheck(
                value: e.done,
                onChanged: (v) => save((x) {
                  final List keys = task(x, e)['done'];
                  v == true ? keys.add(e.key) : keys.remove(e.key);
                }, e.task['title']),
              ),
            ),
      title: Text(
        e.task['title'],
        style: TextStyle(
          fontWeight: FontWeight.bold,
          decoration: e.done ? TextDecoration.lineThrough : null,
        ),
      ),
      subtitle: Text("${describe(e)} · ${categories[e.task['category'] ?? 0]}"),
      trailing: LifeIcon(
        [
          LifeIconId.autoAwesomeMotion,
          LifeIconId.schedule,
          LifeIconId.wbTwilight,
          LifeIconId.inbox,
        ][e.task['mode']],
        size: 20,
        color: colors.onSurfaceVariant,
      ),
      onTap: () => details(e),
    ),
  );
  Future<void> details(Entry e) async {
    final t = e.task;
    if (t['uid'] != null) {
      if (await confirm(
        l.readOnly,
        "${t['title']} · ${describe(e)} · ${t['uid']}\n${l.remove}?",
      )) {
        await save(
          (x) => x['tasks'].removeWhere((v) => v['id'] == t['id']),
          t['title'],
        );
      }
      return;
    }
    final action = await dialog<int>(
      t['title'],
      (c, _) => stack([
        Text('${stamp(e.day)} · ${describe(e)}'),
        if (t['mode'] == 2)
          Text(
            "${names[anchors.indexOf(t['anchor'])]} ${t['offset']} ${l.mins}",
          ),
        Text(
          '${[l.task, l.event, l.alerts][t['kind'] ?? 0]} · ${categories[t['category'] ?? 0]}',
        ),
        if (t['from'] != null)
          Text('${clockLabel(t['from'])} – ${clockLabel(t['to'])}'),
        Text(t['note']),
        if (t['repeat'] != 0) Text(frequencies[t['repeat']]),
        if (!e.done && t['mode'] == 0)
          btn(l.suggest, () => Navigator.pop(c, 4)),
        if (!e.done)
          if (t['mode'] == 0)
            LifeButton(
              label: l.edit,
              kind: LifeButtonKind.secondary,
              onPressed: () => Navigator.pop(c, 1),
            )
          else
            btn(l.edit, () => Navigator.pop(c, 1)),
        if (!e.done && t['mode'] != 1)
          LifeButton(
            label: l.later,
            kind: LifeButtonKind.secondary,
            onPressed: () => Navigator.pop(c, 2),
          ),
        const SizedBox(height: 8),
        LifeButton(
          label: l.remove,
          kind: LifeButtonKind.secondary,
          destructive: true,
          onPressed: () => Navigator.pop(c, 3),
        ),
      ]),
    );
    var future = false;
    if ((action == 1 || action == 3) &&
        t['repeat'] != 0 &&
        !e.day.isBefore(today) &&
        !(t['done'] as List).any((v) => v.compareTo(e.key) >= 0)) {
      final scope = await dialog<bool>(
        frequencies[t['repeat']],
        (cx, _) => stack([
          btn(l.single, () => Navigator.pop(cx, false)),
          LifeButton(
            label: l.future,
            kind: LifeButtonKind.secondary,
            onPressed: () => Navigator.pop(cx, true),
          ),
        ]),
      );
      if (scope == null) return;
      future = scope;
    }
    if (action == 1) await editor(existing: e, future: future);
    if (action == 4) await shiftWindow(entry: e);
    if (action == 2) await postpone(e);
    if (action == 3 && await confirm(l.remove, t['title']))
      await save((x) => retire(x, e, future), t['title']);
  }

  void retire(Data x, Entry e, bool future) {
    if (future) {
      task(x, e)['until'] = iso(e.day.subtract(const Duration(days: 1)));
    } else {
      task(x, e)['skip'].add(e.key);
    }
  }

  Future<void> postpone(Entry e) async {
    final target = today.add(const Duration(days: 1));
    if (await confirm(l.later, '${e.task['title']} · ${stamp(target)}'))
      await save((x) => moveOccurrence(x, e, target), e.task['title']);
  }

  List<String> get categories => [l.personal, l.home, l.work, l.study];
  List<String> get frequencies => [l.once, l.daily, l.weekly, l.monthly];
  Future<void> editor({
    Entry? existing,
    bool future = false,
    bool first = false,
    int? meal,
    String? initialTitle,
  }) async {
    final rev = life.revision;
    final Data t = {
      'id': const Uuid().v4(),
      'category': 0,
      'kind': 0,
      'title': initialTitle ?? (meal == null ? '' : names[meal]),
      'mode': meal == null ? 0 : 2,
      'date': iso(day),
      'minutes': now.hour * 60 + now.minute,
      'offset': meal == null ? 0 : -(d['mealLead']?[anchors[meal]] ?? 0),
      'length': 30,
      'repeat': 0,
      'interval': 1,
      'note': '',
      'anchor': anchors[meal ?? 0],
      'alert': meal != null && d['mealAlerts'] == true,
      'done': [],
      'skip': [],
      ...?existing?.task,
    };
    if (existing != null) {
      t
        ..['id'] = const Uuid().v4()
        ..['date'] = existing.key
        ..['repeat'] = future ? existing.task['repeat'] : 0
        ..['until'] = future ? existing.task['until'] : null
        ..['skip'] = future
            ? [
                for (final key in existing.task['skip'])
                  if (key.compareTo(existing.key) >= 0) key,
              ]
            : []
        ..['done'] = [
          for (final key in existing.task['done'])
            if (future ? key.compareTo(existing.key) >= 0 : key == existing.key)
              key,
        ];
    }
    if (existing != null && future && t['count'] != null)
      t['count'] -= occurrenceNumber(existing.task, existing.day)! - 1;
    final weekdays = <int>{...((t['days'] as List?) ?? []).cast<int>()};
    var limited = t['count'] != null && future;
    final before = jsonEncode(t);
    var touched = false;
    var creatingList = false;
    String? error;
    final result = await dialog<bool>(existing == null ? l.add : l.edit, (
      c,
      set,
    ) {
      Widget field(String key, String title, {int? limit}) => LifeField(
        key: ValueKey(key),
        initialValue: t[key].toString(),
        label: title,
        maxLength: limit,
        keyboardType: limit == null
            ? const TextInputType.numberWithOptions(signed: true)
            : TextInputType.text,
        onChanged: (v) => t[key] = limit == null ? int.tryParse(v) : v,
      );
      final start = date(t['date']);
      return stack([
        field('title', l.title, limit: 120),
        if (error != null)
          Semantics(
            liveRegion: true,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                LifeIcon(
                  LifeIconId.error,
                  color: LifeTheme.of(context).palette.error,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    error!,
                    style: TextStyle(
                      color: LifeTheme.of(context).palette.error,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
        Text(l.local),
        choices(
          [
            l.task,
            l.event,
            l.alerts,
            if (existing == null && !first && meal == null) l.lists,
          ],
          creatingList ? 3 : t['kind'] ?? 0,
          (v) => set(() {
            creatingList = v == 3;
            if (creatingList) return;
            t['kind'] = v;
            if (v != 0) t['mode'] = 1;
            t['alert'] = v == 2;
          }),
        ),
        if (creatingList) ...[
          btn(l.save, () async {
            final String name = t['title'].trim();
            if (name.isEmpty) {
              set(() => error = l.invalid);
              return;
            }
            if (await confirm(l.lists, name) && c.mounted)
              Navigator.pop(c, true);
          }),
        ] else ...[
          field('note', l.note, limit: 2000),
          Text(l.category),
          choices(
            categories,
            t['category'] ?? 0,
            (v) => set(() => t['category'] = v),
          ),
          field('length', '${l.mins} · 5–720'),
          LifeButton(
            label: stamp(start),
            kind: LifeButtonKind.secondary,
            icon: LifeIconId.calendarToday,
            onPressed: () async {
              final v = await pick(start);
              if (v != null && c.mounted) set(() => t['date'] = iso(v));
            },
          ),
          choices(
            [l.flex, l.fixed, l.relative, l.none],
            t['mode'],
            (i) => set(() => t['mode'] = i),
          ),
          if (t['mode'] == 1)
            LifeButton(
              label: formatLifeTime(
                context,
                t['minutes'] ~/ 60,
                t['minutes'] % 60,
              ),
              kind: LifeButtonKind.secondary,
              icon: LifeIconId.schedule,
              onPressed: () async {
                final v = await showLifeTimePicker(
                  context: c,
                  initialHour: t['minutes'] ~/ 60,
                  initialMinute: t['minutes'] % 60,
                  title: l.fixed,
                  cancelLabel: l.cancel,
                  confirmLabel: l.save,
                );
                if (v != null && c.mounted) {
                  set(() => t['minutes'] = v.$1 * 60 + v.$2);
                }
              },
            ),
          if (t['mode'] == 0) ...[
            toggle(
              l.window,
              t['from'] != null,
              (v) => set(() {
                if (v) {
                  t['from'] = d['shift']?['from'] ?? 540;
                  t['to'] = d['shift']?['to'] ?? 1020;
                } else {
                  t.remove('from');
                  t.remove('to');
                }
              }),
            ),
            if (t['from'] != null)
              for (final k in ['from', 'to'])
                LifeButton(
                  label:
                      '${k == 'from' ? l.start : l.finish} · ${clockLabel(t[k])}',
                  kind: LifeButtonKind.secondary,
                  onPressed: () async {
                    final m = await minutePicker(t[k]);
                    if (m != null && c.mounted) set(() => t[k] = m);
                  },
                ),
          ],
          if (t['mode'] == 1 &&
              (t['repeat'] != 0 ||
                  wall(agenda.zone, start, t['minutes']) !=
                      wall(agenda.zone, start, t['minutes'], later: true)))
            toggle(
              l.laterOffset,
              t['late'] == true,
              (v) => set(() => t['late'] = v),
            ),
          if (t['mode'] == 2) ...[
            choices(
              names,
              anchors.indexOf(t['anchor']),
              (i) => set(() => t['anchor'] = anchors[i]),
            ),
            field('offset', l.offset),
          ],
          choices(frequencies, t['repeat'], (i) => set(() => t['repeat'] = i)),
          if (t['repeat'] != 0) ...[
            field('interval', l.every),
            if (t['repeat'] == 2)
              row([
                for (int i = 1; i <= 7; i++)
                  LifeChip(
                    label: DateFormat.E(lang).format(DateTime.utc(2024, 1, i)),
                    selected: weekdays.isEmpty
                        ? i == start.weekday
                        : weekdays.contains(i),
                    onTap: () => set(() {
                      touched = true;
                      if (weekdays.isEmpty) weekdays.add(start.weekday);
                      if (!weekdays.contains(i)) {
                        weekdays.add(i);
                      } else {
                        weekdays.remove(i);
                      }
                    }),
                  ),
              ]),
            toggle(
              l.occurrences,
              limited,
              (v) => set(() {
                touched = true;
                limited = v;
                t['count'] = v ? 3 : null;
                t['until'] = null;
              }),
            ),
            if (limited)
              field('count', l.occurrences)
            else
              LifeButton(
                label: t['until'] ?? l.until,
                kind: LifeButtonKind.secondary,
                icon: LifeIconId.event,
                onPressed: () async {
                  final v = await pick(start);
                  if (v != null && c.mounted) set(() => t['until'] = iso(v));
                },
              ),
          ],
          if (t['repeat'] != 0 && !limited && t['until'] != null)
            LifeButton(
              label: l.reset,
              kind: LifeButtonKind.text,
              onPressed: () => set(() => t['until'] = null),
            ),
          if (t['mode'] == 1 || t['mode'] == 2)
            toggle(l.alerts, t['alert'], (v) => set(() => t['alert'] = v)),
          btn(l.preview, () async {
            if (t['repeat'] == 0) {
              t['interval'] = 1;
              t['until'] = null;
            }
            if (!limited || t['repeat'] == 0) t['count'] = null;
            t['days'] = t['repeat'] == 2 ? weekdays.toList() : [];
            if (t['mode'] != 0) {
              t.remove('from');
              t.remove('to');
            }
            if ((t['from'] != null && t['to'] == t['from']) ||
                (limited &&
                    t['repeat'] != 0 &&
                    (t['count'] == null ||
                        t['count'] < 1 ||
                        t['count'] > 9999)) ||
                ((t['kind'] ?? 0) != 0 && ![1, 2].contains(t['mode']))) {
              set(() => error = l.invalid);
              return;
            }
            if (t['mode'] != 2) t['offset'] = 0;
            if (future && existing != null && start.isBefore(existing.day)) {
              set(() => error = l.invalid);
              return;
            }
            if (![1, 2].contains(t['mode'])) t['alert'] = false;
            t['zone'] = agenda.zone.name;
            if (t['title'].trim().isEmpty ||
                t['length'] == null ||
                t['length'] < 5 ||
                t['length'] > 720 ||
                t['offset'] == null ||
                t['offset'].abs() > 720 ||
                t['interval'] == null ||
                t['interval'] < 1 ||
                t['interval'] > 99 ||
                t['until'] != null && date(t['until']).isBefore(start)) {
              set(() => error = l.invalid);
              return;
            }
            t.remove('instant');
            if (t['mode'] == 1 && t['repeat'] == 0)
              t['instant'] = wall(
                agenda.zone,
                start,
                t['minutes'],
                later: t['late'] == true,
              ).millisecondsSinceEpoch;
            final previews = <String>[];
            final scan = agenda.inspect(t, replacing: existing, future: future);
            for (final e in scan.preview) {
              previews.add('${stamp(e.time ?? e.day)} · ${describe(e)}');
              if (t['mode'] == 1 &&
                  e.time != null &&
                  e.time!.hour * 60 + e.time!.minute != t['minutes'])
                previews.add(l.changed);
            }
            if (previews.isNotEmpty &&
                t['repeat'] != 0 &&
                [1, 2].contains(t['mode']))
              previews.add(l.scanYear);
            final conflicts = <String>[
              for (final other in scan.conflicts.take(12))
                "${stamp(other.time!)} · ${other.task['title']} · ${describe(other)}",
              if (scan.conflicts.length > 12)
                "${l.moreConflicts} · ${scan.conflicts.length - 12}",
            ];
            if (previews.isEmpty) {
              set(() => error = l.invalid);
              return;
            }
            if (conflicts.isNotEmpty &&
                t['mode'] == 1 &&
                t['repeat'] == 0 &&
                existing == null) {
              final candidate = freeSlot(
                wall(
                  agenda.zone,
                  start,
                  t['minutes'],
                  later: t['late'] == true,
                ),
                wall(agenda.zone, start.add(const Duration(days: 1)), 0),
                t['length'],
                [
                  for (final i in [-1, 0, 1])
                    ...agenda.on(start.add(Duration(days: i))),
                ],
              );
              if (candidate != null) {
                final choice = await dialog<bool>(
                  l.conflict,
                  (cx, _) => stack([
                    Text([...previews, ...conflicts].join('\n')),
                    LifeButton(
                      label: '${l.edit} · ${time(candidate)}',
                      kind: LifeButtonKind.secondary,
                      onPressed: () => Navigator.pop(cx, true),
                    ),
                    btn(l.keep, () => Navigator.pop(cx, false)),
                  ]),
                );
                if (choice == null || !c.mounted) return;
                if (choice) {
                  set(
                    () => t['minutes'] = candidate.hour * 60 + candidate.minute,
                  );
                  return;
                }
              }
            }
            if (t['alert'] == true &&
                [1, 2].contains(t['mode']) &&
                d['notify'] != true &&
                !await permission()) {
              if (c.mounted) set(() => error = l.denied);
              return;
            }
            if (await confirm(
                  conflicts.isEmpty ? l.save : l.keep,
                  [
                    t['title'],
                    ...previews,
                    if (conflicts.isNotEmpty) l.conflict,
                    ...conflicts,
                  ].join('\n'),
                ) &&
                c.mounted)
              Navigator.pop(c, true);
          }),
        ],
      ]);
    }, dirty: () => touched || before != jsonEncode(t));
    if (result != true) return;
    if (creatingList) {
      final ok = await save((x) {
        validateRevision(rev, life.revision);
        x['lists'].add({'name': t['title'].trim(), 'items': []});
      });
      if (ok && mounted) go('/plan/lists');
      return;
    }
    await save((x) {
      validateRevision(rev, life.revision);
      if (first) x['stage'] = 8;
      if (existing != null) retire(x, existing, future);
      if (t['alert'] && [1, 2].contains(t['mode'])) x['notify'] = true;
      x['tasks'].add(t);
    }, t['title']);
  }

  List<Widget> lists() => [
    if ((d['lists'] as List).isEmpty)
      panel([
        Center(
          child: LifeAvatar(
            radius: 24,
            backgroundColor: tone(0),
            child: LifeIcon(LifeIconId.checklist, color: colors.primary),
          ),
        ),
        Center(child: heading(l.lists)),
        Text(l.local, textAlign: TextAlign.center),
        btn(l.add, () async {
          final name = await input(l.title);
          if (name != null)
            await save((x) => x['lists'].add({'name': name, 'items': []}));
        }),
      ])
    else
      btn(l.add, () async {
        final name = await input(l.title);
        if (name != null)
          await save((x) => x['lists'].add({'name': name, 'items': []}));
      }),
    panel([
      heading('Offline prep templates'),
      Wrap(
        spacing: AppSpace.xs,
        runSpacing: AppSpace.xs,
        children: [
          for (final entry in offlineListTemplates.entries)
            LifeChip(
              label: '+ ${entry.key}',
              selected: false,
              onTap: () => save(
                (x) {
                  (x['lists'] as List).add({
                    'name': entry.key,
                    'items': [
                      for (final item in entry.value)
                        {'title': item, 'done': false},
                    ],
                  });
                },
                entry.key,
                false,
              ),
            ),
        ],
      ),
    ]),
    for (final (i, a) in (d['lists'] as List).indexed)
      panel([
        heading(a['name']),
        Text(
          '${NumberFormat.decimalPattern(lang).format((a['items'] as List).where((item) => item['done'] == true).length)} / ${NumberFormat.decimalPattern(lang).format(a['items'].length)}',
          style: TextStyle(
            color: LifeTheme.of(context).palette.onSurfaceVariant,
            fontWeight: FontWeight.w700,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
        if ((a['items'] as List).isEmpty) Text(l.empty),
        for (final (j, item) in (a['items'] as List).indexed) ...[
          LifeCheckboxRow(
            contentPadding: EdgeInsets.zero,
            value: item['done'] == true,
            title: Text(item['title']),
            onChanged: (v) => save(
              (x) => x['lists'][i]['items'][j]['done'] = v,
              item['title'],
            ),
          ),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final step in [-1, 1])
                if (j + step >= 0 && j + step < a['items'].length)
                  LifeIconButton(
                    tooltip: step < 0
                        ? WidgetsLocalizations.of(context).reorderItemUp
                        : WidgetsLocalizations.of(context).reorderItemDown,
                    onPressed: () => save((x) {
                      final List items = x['lists'][i]['items'];
                      items.insert(j + step, items.removeAt(j));
                    }, item['title']),
                    icon: step < 0
                        ? LifeIconId.arrowUpward
                        : LifeIconId.arrowDownward,
                  ),
              LifeIconButton(
                tooltip: l.edit,
                onPressed: () async {
                  final v = await input(l.title, item['title']);
                  if (v != null) {
                    await save(
                      (x) => x['lists'][i]['items'][j]['title'] = v,
                      item['title'],
                    );
                  }
                },
                icon: LifeIconId.edit,
              ),
              LifeIconButton(
                tooltip: l.remove,
                color: colors.error,
                onPressed: () => save(
                  (x) => x['lists'][i]['items'].removeAt(j),
                  item['title'],
                ),
                icon: LifeIconId.delete,
              ),
            ],
          ),
        ],
        LifeButton(
          label: l.add,
          kind: LifeButtonKind.secondary,
          icon: LifeIconId.add,
          onPressed: () async {
            final v = await input(l.title);
            if (v != null) {
              await save(
                (x) => x['lists'][i]['items'].add({'title': v, 'done': false}),
                v,
              );
            }
          },
        ),
        const SizedBox(height: 8),
        LifeButton(
          label: l.remove,
          kind: LifeButtonKind.text,
          destructive: true,
          icon: LifeIconId.delete,
          onPressed: () async {
            if (await confirm(l.remove, a['name'])) {
              await save((x) => x['lists'].removeAt(i), a['name']);
            }
          },
        ),
      ]),
  ];
  static final elapsed = Stopwatch()..start();
  static int? lastEnd;
  static int finish = 0;
  List<Widget> focus() {
    final int? end = d['end'];
    if (end != lastEnd) {
      lastEnd = end;
      finish =
          (end ?? 0) - now.millisecondsSinceEpoch + elapsed.elapsedMilliseconds;
    }
    final int remaining = end == null
        ? d['left'] ?? 1500
        : math.max(0, ((finish - elapsed.elapsedMilliseconds) / 1000).ceil());
    final int total = d['total'] ?? 1500;
    String? nextPrayerName;
    DateTime? nextPrayerTime;
    for (final dayProbe in [today, today.add(const Duration(days: 1))]) {
      for (final (i, p) in prayers.indexed) {
        final t = agenda.prayer(p, dayProbe);
        if (t != null && t.isAfter(now)) {
          nextPrayerName = names[i];
          nextPrayerTime = t;
          break;
        }
      }
      if (nextPrayerTime != null) break;
    }
    final int? minsUntilPrayer = nextPrayerTime == null
        ? null
        : nextPrayerTime.difference(now).inMinutes;
    final bool crossesPrayer =
        end == null &&
        minsUntilPrayer != null &&
        remaining > minsUntilPrayer * 60 &&
        minsUntilPrayer >= 0;
    final int suggestedFitMins = minsUntilPrayer == null
        ? 25
        : minsUntilPrayer.clamp(1, 45);
    return [
      ValueListenableBuilder<int>(
        valueListenable: tick,
        builder: (_, _, _) {
          final liveRemaining = end == null
              ? remaining
              : math.max(
                  0,
                  ((finish - elapsed.elapsedMilliseconds) / 1000).ceil(),
                );
          return Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              gradient: const RadialGradient(
                radius: .85,
                colors: [indigoInk, darkGround],
              ),
            ),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 290),
                child: LayoutBuilder(
                  builder: (context, bounds) {
                    if (MediaQuery.textScalerOf(context).scale(48) * 5 >
                        bounds.maxWidth) {
                      return Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            "${liveRemaining ~/ 60}:${(liveRemaining % 60).toString().padLeft(2, '0')}",
                            textDirection: TextDirection.ltr,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: cream,
                              fontWeight: FontWeight.w800,
                              fontSize: AppType.pageTitle,
                              fontFeatures: [FontFeature.tabularFigures()],
                            ),
                          ),
                          const SizedBox(height: AppSpace.md),
                          LifeProgress(
                            value: liveRemaining / total,
                            color: goldOnDark,
                            trackColor: focusTrack,
                          ),
                        ],
                      );
                    }
                    return AspectRatio(
                      aspectRatio: 1,
                      child: CustomPaint(
                        painter: FocusDial(liveRemaining / total),
                        // No FittedBox shrink: large-text users keep large text;
                        // the column wraps/grows inside the dial instead.
                        child: Center(
                          child: Padding(
                            padding: const EdgeInsets.all(24),
                            child: Semantics(
                              label:
                                  '${liveRemaining ~/ 60}:${(liveRemaining % 60).toString().padLeft(2, '0')}',
                              child: ExcludeSemantics(
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    LifeIcon(
                                      end == null
                                          ? LifeIconId.hourglassEmpty
                                          : LifeIconId.timelapse,
                                      color: goldOnDark,
                                      size: 28,
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      '${liveRemaining ~/ 60}:${(liveRemaining % 60).toString().padLeft(2, '0')}',
                                      textDirection: TextDirection.ltr,
                                      textAlign: TextAlign.center,
                                      style: const TextStyle(
                                        color: cream,
                                        fontSize: 48,
                                        fontWeight: FontWeight.w800,
                                        height: 1.1,
                                        fontFeatures: [
                                          FontFeature.tabularFigures(),
                                        ],
                                      ),
                                    ),
                                    Text(
                                      '${NumberFormat.decimalPattern(lang).format(total ~/ 60)} ${l.mins}',
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        color: cream.withValues(alpha: .8),
                                        fontWeight: FontWeight.w600,
                                        fontFeatures: const [
                                          FontFeature.tabularFigures(),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
          );
        },
      ),
      panel([
        if (end == null)
          row([
            for (final i in [5, 15, 25, 45])
              LifeChip(
                label: '$i ${l.mins}',
                selected: total == 60 * i,
                onTap: () => save(
                  (x) => x
                    ..['left'] = 60 * i
                    ..['total'] = 60 * i,
                ),
              ),
          ]),
        toggle(l.alerts, d['timerNotify'] == true, (v) async {
          if (!v || await permission()) await save((x) => x['timerNotify'] = v);
        }),
        if (crossesPrayer)
          ReadingPanel(
            tone: tone(1),
            inset: AppSpace.md,
            child: stack([
              Text(
                '$nextPrayerName begins in ${minsUntilPrayer}m (${time(nextPrayerTime)}). A ${(remaining / 60).ceil()}m session crosses this prayer window.',
                style: textStyles.bodySmall,
              ),
              LifeButton(
                label: 'Fit $suggestedFitMins ${l.mins} before $nextPrayerName',
                kind: LifeButtonKind.secondary,
                onPressed: () => save(
                  (x) => x
                    ..['left'] = 60 * suggestedFitMins
                    ..['total'] = 60 * suggestedFitMins,
                ),
              ),
            ], gap: AppSpace.xs),
          ),
        if (remaining > 0)
          btn(end == null ? l.start : l.pause, () async {
            if (end == null && crossesPrayer) {
              final proceed = await confirm(
                'Cross $nextPrayerName window?',
                '$nextPrayerName starts at ${time(nextPrayerTime)}. Fit the session or confirm starting anyway.',
                l.start,
              );
              if (!proceed || !mounted) return;
            }
            await save((x) {
              if (end == null) {
                x['end'] = now.millisecondsSinceEpoch + remaining * 1000;
              } else {
                x
                  ..remove('end')
                  ..['left'] = remaining;
              }
            });
          })
        else ...[
          Center(child: heading(l.empty)),
          btn(
            l.start,
            () => save(
              (x) => x
                ..remove('end')
                ..['left'] = total,
            ),
          ),
        ],
        LifeButton(
          label: l.reset,
          kind: LifeButtonKind.secondary,
          onPressed: () async {
            if (await confirm(l.reset)) {
              await save(
                (x) => x
                  ..remove('end')
                  ..remove('left')
                  ..remove('total'),
              );
            }
          },
        ),
      ]),
    ];
  }

  List<Widget> globalSearch() => [
    _GlobalSearchView(
      state: d,
      onNavigate: go,
      onQuickTask: (title) => save((x) {
        (x['tasks'] as List).add({
          'id': const Uuid().v4(),
          'title': title,
          'mode': 1,
          'date': iso(today),
          'minutes': 540,
          'length': 20,
          'done': <dynamic>[],
          'skip': <dynamic>[],
          'repeat': 0,
          'interval': 1,
        });
      }, title),
      onQuickDua: (title) => save(
        (x) {
          final list = List<dynamic>.from(
            (x['personalDuas'] as List?) ?? const [],
          );
          list.add({
            'id': const Uuid().v4(),
            'title': title,
            'folder': 'Guidance',
            'note': '',
            'archived': false,
          });
          x['personalDuas'] = list;
        },
        title,
        false,
      ),
    ),
  ];
}

class _GlobalSearchView extends StatefulWidget {
  const _GlobalSearchView({
    required this.state,
    required this.onNavigate,
    required this.onQuickTask,
    required this.onQuickDua,
  });

  final Data state;
  final void Function(String) onNavigate;
  final Future<bool> Function(String title) onQuickTask;
  final Future<bool> Function(String title) onQuickDua;

  @override
  State<_GlobalSearchView> createState() => _GlobalSearchViewState();
}

class _GlobalSearchViewState extends State<_GlobalSearchView> {
  final _query = TextEditingController();

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = LifeTheme.of(context);
    final colors = theme.palette;
    final text = _query.text.trim();
    final hits = globalOfflineSearch(widget.state, text);

    return ReadingPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpace.md,
        children: [
          LifeField(
            controller: _query,
            label: 'Search offline (prayer, dua, tasks, notes, lists)',
            prefixIcon: LifeIconId.search,
            onChanged: (_) => setState(() {}),
          ),
          if (text.isNotEmpty) ...[
            Text(
              'Quick capture (stays private)',
              style: theme.text.labelMedium,
            ),
            Wrap(
              spacing: AppSpace.xs,
              runSpacing: AppSpace.xs,
              children: [
                LifeButton(
                  label: '+ Task: $text',
                  kind: LifeButtonKind.secondary,
                  onPressed: () async {
                    await widget.onQuickTask(text);
                    _query.clear();
                    if (mounted) setState(() {});
                  },
                ),
                LifeButton(
                  label: '+ Personal Dua: $text',
                  kind: LifeButtonKind.secondary,
                  onPressed: () async {
                    await widget.onQuickDua(text);
                    _query.clear();
                    if (mounted) setState(() {});
                  },
                ),
              ],
            ),
          ],
          if (hits.isEmpty && text.isNotEmpty)
            Text('No local matches for "$text".', style: theme.text.bodySmall),
          for (final h in hits)
            LifePressable(
              onTap: () => widget.onNavigate(h.route),
              borderRadius: BorderRadius.circular(AppRadius.sm),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: AppSpace.xs),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${h.category} · ${h.title}',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    Text(
                      h.subtitle,
                      style: theme.text.bodySmall.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
