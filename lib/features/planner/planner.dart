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
            children: [for (final id in active) Chip(label: Text(titles[id]))],
          ),
      ]),
      panel([familyPriority()]),
      for (final (index, id) in (d['cards'] as List).cast<int>().indexed)
        panel([
          toggle(
            titles[id],
            !d['hidden'].contains(id),
            (v) =>
                save((x) => v ? x['hidden'].remove(id) : x['hidden'].add(id)),
          ),
          row([
            for (final delta in [-1, 1])
              if (index + delta >= 0 && index + delta < d['cards'].length)
                IconButton.outlined(
                  tooltip: delta < 0
                      ? WidgetsLocalizations.of(context).reorderItemUp
                      : WidgetsLocalizations.of(context).reorderItemDown,
                  icon: Icon(
                    delta < 0 ? Icons.arrow_upward : Icons.arrow_downward,
                  ),
                  onPressed: () => save((x) {
                    final List cards = x['cards'];
                    final old = cards.indexOf(id);
                    cards.removeAt(old);
                    cards.insert(old + delta, id);
                  }),
                ),
          ]),
        ]),
      OutlinedButton(
        onPressed: () => save(
          (x) => x
            ..['cards'] = [0, 1, 2, 3]
            ..['hidden'] = []
            ..['pins'] = []
            ..remove('familyPin'),
        ),
        child: Text(l.reset),
      ),
    ];
  }

  /// Daily habit loop: five prayer dots (tap to mark, shame-free),
  /// ring progress, streak with grace, next Islamic day countdown and
  /// a Friday Jumu'ah banner. Reuses existing strings; day names are
  /// proper nouns. No red, no reset-to-zero pressure.
  Widget habitPanel() {
    final log = Map<String, dynamic>.from((d['prayerLog'] as Map?) ?? {});
    final mask = (log[iso(today)] as int?) ?? 0;
    final marked = [0, 1, 2, 3, 4].where((i) => mask & (1 << i) != 0).length;
    final streak = prayerStreakWithGrace(log, today, data: d);
    final present = prayerDaysPresent(log, today);
    final next = upcomingIslamicDays(
      today,
      adjust: agenda.dateAdjustment(today),
      count: 1,
    );
    final scheme = Theme.of(context).colorScheme;
    return panel([
      row([
        heading(l.prayer),
        Text(
          '$marked / 5',
          style: const TextStyle(
            fontWeight: FontWeight.w800,
            fontFeatures: [FontFeature.tabularFigures()],
          ),
        ),
      ]),
      LinearProgressIndicator(
        value: marked / 5,
        minHeight: 8,
        borderRadius: BorderRadius.circular(8),
        color: scheme.primary,
        backgroundColor: scheme.surfaceContainerHighest,
      ),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final (i, name) in names.take(5).indexed)
            FilterChip(
              label: Text(name),
              selected: mask & (1 << i) != 0,
              showCheckmark: true,
              onSelected: (v) => save(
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
        ],
      ),
      if (excusedOn(d, today))
        Text(l.quiet, style: TextStyle(color: scheme.onSurfaceVariant)),
      if (!excusedOn(d, today) && (streak > 0 || present > 0))
        Text(
          [
            if (streak > 0) '🔥 $streak',
            '$present · ${l.calendar}',
          ].join('   '),
          style: TextStyle(color: scheme.onSurfaceVariant),
        ),
      if (today.weekday == DateTime.friday)
        link("Jumu'ah", Icons.mosque_outlined, () => go('/tools/prayer')),
      if (next.isNotEmpty)
        link(
          next.first.$1,
          Icons.nightlight_outlined,
          () => go('/tools/hijri'),
          '${stamp(next.first.$2)} · ${next.first.$3} ${l.estimate}',
        ),
    ]);
  }

  bool get paused => (d['pause'] ?? 0) > now.millisecondsSinceEpoch;
  List<Widget> dashboard() {
    final entries = agenda
        .on(today)
        .where((e) => !e.done && agenda.visible(e, now))
        .toList();
    final active = (d['cards'] as List)
        .where((v) => !d['hidden'].contains(v))
        .toList();
    final content = <Widget>[];
    for (var i = 0; i < active.length; i++) {
      final n = active[i];
      if (n == 0) {
        content.add(hero());
        continue;
      }
      if (n == 1) {
        content.addAll([
          const SizedBox(height: 4),
          row([
            heading(l.steps),
            TextButton.icon(
              onPressed: () => go('/today/adapt'),
              icon: const Icon(Icons.tune_rounded, size: 17),
              label: Text(l.adjust),
            ),
          ]),
          if (entries.isEmpty)
            Material(
              color: Theme.of(context).colorScheme.surface,
              borderRadius: BorderRadius.circular(16),
              child: ListTile(
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                leading: CircleAvatar(
                  backgroundColor: tone(0),
                  child: const Icon(Icons.add_rounded),
                ),
                title: Text(
                  l.add,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => editor(),
              ),
            ),
          for (final e in entries.take(d['style'] == 0 ? 1 : homeStepDose(d)))
            taskTile(e),
        ]);
        continue;
      }
      Widget quick(int k) => k == 2
          ? shortcut(l.focus, Icons.timer_outlined, '/plan/focus', 1)
          : shortcut(l.lists, Icons.checklist, '/plan/lists', 2);
      content.add(
        tiles([
          quick(n),
          if (i + 1 < active.length && active[i + 1] >= 2) quick(active[++i]),
        ]),
      );
    }
    return [
      InkWell(
        onTap: () => go('/plan/day'),
        borderRadius: BorderRadius.circular(12),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  '${stamp(today)}   ·   ${localDateLabel(today)} AH   ·   ${agenda.zone.name}',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
              const Icon(Icons.calendar_today_outlined, size: 18),
            ],
          ),
        ),
      ),
      habitPanel(),
      dynamicLeadCard(),
      ...content,
      if (habitLevel(d) > 0) weeklyReflectionCard(),
      if (habitLevel(d) > 0) shareInviteCard(),
      if (d['trip'] != null)
        link(l.backHome, Icons.flight_land, endTrip, tripLine),
      if (busyToday) link(l.busy, Icons.filter_list, () => go('/today/adapt')),
      if (paused)
        link(l.quiet, Icons.notifications_paused, () => go('/today/adapt')),
      if (d['familyPin'] == true)
        link(l.familyPin, Icons.groups_outlined, () => go('/circle')),
      if ([0, 1, 2, 5, 6, 7].any(pinned))
        tiles([
          for (final (i, item) in toolItems.indexed)
            if (i != 3 && i != 4 && pinned(i))
              shortcut(item.$1, item.$2, item.$3, i % 4),
        ]),
      if (d['ramadan'] == true && !pinned(2))
        link(l.ramadan, Icons.nights_stay, () => go('/tools/ramadan')),
      row([
        TextButton.icon(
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
                  mounted)
                msg(l.unavailable);
            } catch (_) {
              if (mounted) msg(l.unavailable);
            }
          },
          icon: const Icon(Icons.volume_up_outlined),
          label: Text(l.summary),
        ),
        TextButton(
          onPressed: () async {
            try {
              await native.invokeMethod('stop');
            } catch (_) {
              if (mounted) msg(l.unavailable);
            }
          },
          child: Text(l.stop),
        ),
        TextButton.icon(
          onPressed: () => go('/today/edit'),
          icon: const Icon(Icons.dashboard_customize_outlined),
          label: Text(l.edit),
        ),
      ]),
    ];
  }

  List<Widget> adapt() => [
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
              return OutlinedButton(
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(48, 48),
                ),
                onPressed: () async {
                  if (await confirm(l.quiet, label))
                    await save(
                      (x) => x['pause'] = now
                          .add(Duration(hours: hours))
                          .millisecondsSinceEpoch,
                    );
                },
                child: Text(label),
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
        link(e.task['title'], Icons.arrow_forward, () => postpone(e), l.later),
    ...modes(),
    location(),
  ];
  List<Widget> planner({bool review = false}) {
    final es = agenda.on(day).where((e) => !review || !e.done).toList();
    return [
      if (review) ...[
        bar(),
        Text(
          place,
          style: TextStyle(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
            fontWeight: FontWeight.w600,
          ),
        ),
        if (es.isEmpty)
          panel([
            Center(
              child: CircleAvatar(
                radius: 24,
                backgroundColor: tone(0),
                child: const Icon(Icons.event_available_outlined),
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
        if (d['age'] == 'adult')
          link(l.ics, Icons.event_available, importCalendar),
        link(l.review, Icons.history, () => go('/plan/review')),
        link(l.lists, Icons.list, () => go('/plan/lists')),
        link(l.focus, Icons.timer, () => go('/plan/focus')),
      ],
    ];
  }

  Future<void> importCalendar() async {
    var value = '';
    final raw = await dialog<String>(
      l.ics,
      (c, _) => stack([
        TextFormField(
          maxLines: 7,
          decoration: const InputDecoration(
            labelText: 'iCalendar · VEVENT · UTC',
          ),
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
  Widget taskTile(Entry e) => Material(
    color: d['style'] == 2
        ? tone(e.task['category'] ?? 0)
        : Theme.of(context).colorScheme.surface,
    borderRadius: BorderRadius.circular(16),
    child: ListTile(
      leading: e.task['uid'] != null
          ? const Icon(Icons.event)
          : Checkbox(
              value: e.done,
              semanticLabel: e.task['title'],
              onChanged: (v) => save((x) {
                final List keys = task(x, e)['done'];
                v == true ? keys.add(e.key) : keys.remove(e.key);
              }, e.task['title']),
            ),
      title: Text(
        e.task['title'],
        style: TextStyle(
          fontWeight: FontWeight.bold,
          decoration: e.done ? TextDecoration.lineThrough : null,
        ),
      ),
      subtitle: Text("${describe(e)} · ${categories[e.task['category'] ?? 0]}"),
      contentPadding: const EdgeInsetsDirectional.fromSTEB(8, 8, 16, 8),
      trailing: Icon(
        [
          Icons.auto_awesome_motion_outlined,
          Icons.schedule_rounded,
          Icons.wb_twilight_outlined,
          Icons.inbox_outlined,
        ][e.task['mode']],
        size: 20,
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
            OutlinedButton(
              onPressed: () => Navigator.pop(c, 1),
              child: Text(l.edit),
            )
          else
            btn(l.edit, () => Navigator.pop(c, 1)),
        if (!e.done && t['mode'] != 1)
          OutlinedButton(
            onPressed: () => Navigator.pop(c, 2),
            child: Text(l.later),
          ),
        const SizedBox(height: 8),
        OutlinedButton(
          style: OutlinedButton.styleFrom(
            foregroundColor: Theme.of(context).colorScheme.error,
            side: BorderSide(color: Theme.of(context).colorScheme.error),
            minimumSize: const Size(48, 48),
          ),
          onPressed: () => Navigator.pop(c, 3),
          child: Text(l.remove),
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
          OutlinedButton(
            onPressed: () => Navigator.pop(cx, true),
            child: Text(l.future),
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
      Widget field(String key, String title, {int? limit}) => TextFormField(
        key: ValueKey(key),
        initialValue: t[key].toString(),
        decoration: InputDecoration(labelText: title),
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
                Icon(
                  Icons.error_outline,
                  color: Theme.of(context).colorScheme.error,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    error!,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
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
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(minimumSize: const Size(48, 48)),
            onPressed: () async {
              final v = await pick(start);
              if (v != null && c.mounted) set(() => t['date'] = iso(v));
            },
            icon: const Icon(Icons.calendar_today_outlined),
            label: Text(stamp(start)),
          ),
          choices(
            [l.flex, l.fixed, l.relative, l.none],
            t['mode'],
            (i) => set(() => t['mode'] = i),
          ),
          if (t['mode'] == 1)
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(minimumSize: const Size(48, 48)),
              icon: const Icon(Icons.schedule_outlined),
              label: Text(
                TimeOfDay(
                  hour: t['minutes'] ~/ 60,
                  minute: t['minutes'] % 60,
                ).format(context),
                style: const TextStyle(
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
              onPressed: () async {
                final v = await showTimePicker(
                  context: c,
                  initialTime: TimeOfDay(
                    hour: t['minutes'] ~/ 60,
                    minute: t['minutes'] % 60,
                  ),
                );
                if (v != null && c.mounted)
                  set(() => t['minutes'] = v.hour * 60 + v.minute);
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
                OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(48, 48),
                  ),
                  onPressed: () async {
                    final m = await minutePicker(t[k]);
                    if (m != null && c.mounted) set(() => t[k] = m);
                  },
                  child: Text(
                    '${k == 'from' ? l.start : l.finish} · ${clockLabel(t[k])}',
                    style: const TextStyle(
                      fontFeatures: [FontFeature.tabularFigures()],
                    ),
                  ),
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
                  FilterChip(
                    label: Text(
                      DateFormat.E(lang).format(DateTime.utc(2024, 1, i)),
                    ),
                    selected: weekdays.isEmpty
                        ? i == start.weekday
                        : weekdays.contains(i),
                    onSelected: (v) => set(() {
                      touched = true;
                      if (weekdays.isEmpty) weekdays.add(start.weekday);
                      if (v) {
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
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(48, 48),
                ),
                onPressed: () async {
                  final v = await pick(start);
                  if (v != null && c.mounted) set(() => t['until'] = iso(v));
                },
                icon: const Icon(Icons.event_outlined),
                label: Text(t['until'] ?? l.until),
              ),
          ],
          if (t['repeat'] != 0 && !limited && t['until'] != null)
            TextButton(
              onPressed: () => set(() => t['until'] = null),
              child: Text(l.reset),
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
                    OutlinedButton(
                      onPressed: () => Navigator.pop(cx, true),
                      child: Text('${l.edit} · ${time(candidate)}'),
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
          child: CircleAvatar(
            radius: 24,
            backgroundColor: tone(0),
            child: const Icon(Icons.checklist_outlined),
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
    for (final (i, a) in (d['lists'] as List).indexed)
      panel([
        heading(a['name']),
        Text(
          '${NumberFormat.decimalPattern(lang).format((a['items'] as List).where((item) => item['done'] == true).length)} / ${NumberFormat.decimalPattern(lang).format(a['items'].length)}',
          style: TextStyle(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
            fontWeight: FontWeight.w700,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
        if ((a['items'] as List).isEmpty) Text(l.empty),
        for (final (j, item) in (a['items'] as List).indexed) ...[
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            value: item['done'],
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
                  IconButton(
                    tooltip: step < 0
                        ? WidgetsLocalizations.of(context).reorderItemUp
                        : WidgetsLocalizations.of(context).reorderItemDown,
                    onPressed: () => save((x) {
                      final List items = x['lists'][i]['items'];
                      items.insert(j + step, items.removeAt(j));
                    }, item['title']),
                    icon: Icon(
                      step < 0 ? Icons.arrow_upward : Icons.arrow_downward,
                    ),
                  ),
              IconButton(
                tooltip: l.edit,
                onPressed: () async {
                  final v = await input(l.title, item['title']);
                  if (v != null)
                    await save(
                      (x) => x['lists'][i]['items'][j]['title'] = v,
                      item['title'],
                    );
                },
                icon: const Icon(Icons.edit_outlined),
              ),
              IconButton(
                tooltip: l.remove,
                color: Theme.of(context).colorScheme.error,
                constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                onPressed: () => save(
                  (x) => x['lists'][i]['items'].removeAt(j),
                  item['title'],
                ),
                icon: const Icon(Icons.delete_outline),
              ),
            ],
          ),
        ],
        OutlinedButton.icon(
          style: OutlinedButton.styleFrom(minimumSize: const Size(48, 48)),
          onPressed: () async {
            final v = await input(l.title);
            if (v != null)
              await save(
                (x) => x['lists'][i]['items'].add({'title': v, 'done': false}),
                v,
              );
          },
          icon: const Icon(Icons.add_rounded),
          label: Text(l.add),
        ),
        const SizedBox(height: 8),
        TextButton.icon(
          style: TextButton.styleFrom(
            foregroundColor: Theme.of(context).colorScheme.error,
            minimumSize: const Size(48, 48),
          ),
          onPressed: () async {
            if (await confirm(l.remove, a['name']))
              await save((x) => x['lists'].removeAt(i), a['name']);
          },
          icon: const Icon(Icons.delete_outline),
          label: Text(l.remove),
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
                colors: [green, darkGround],
              ),
            ),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 290),
                child: AspectRatio(
                  aspectRatio: 1,
                  child: CustomPaint(
                    painter: FocusDial(liveRemaining / total),
                    // No FittedBox shrink: large-text users keep large text;
                    // the column wraps/grows inside the dial instead.
                    child: Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Semantics(
                          liveRegion: true,
                          label:
                              '${liveRemaining ~/ 60}:${(liveRemaining % 60).toString().padLeft(2, '0')}',
                          child: ExcludeSemantics(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  end == null
                                      ? Icons.hourglass_empty_rounded
                                      : Icons.timelapse_rounded,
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
              ChoiceChip(
                label: Text('$i ${l.mins}'),
                selected: total == 60 * i,
                onSelected: (_) => save(
                  (x) => x
                    ..['left'] = 60 * i
                    ..['total'] = 60 * i,
                ),
              ),
          ]),
        toggle(l.alerts, d['timerNotify'] == true, (v) async {
          if (!v || await permission()) await save((x) => x['timerNotify'] = v);
        }),
        if (remaining > 0)
          btn(
            end == null ? l.start : l.pause,
            () => save((x) {
              if (end == null) {
                x['end'] = now.millisecondsSinceEpoch + remaining * 1000;
              } else {
                x
                  ..remove('end')
                  ..['left'] = remaining;
              }
            }),
          )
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
        OutlinedButton(
          style: OutlinedButton.styleFrom(minimumSize: const Size(48, 48)),
          onPressed: () async {
            if (await confirm(l.reset))
              await save(
                (x) => x
                  ..remove('end')
                  ..remove('left')
                  ..remove('total'),
              );
          },
          child: Text(l.reset),
        ),
      ]),
    ];
  }
}
