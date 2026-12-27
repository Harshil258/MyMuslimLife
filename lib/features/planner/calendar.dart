part of '../../main.dart';

extension PlanCalendar on Home {
  DateTime startOfWeek(DateTime v) {
    final first = DateTime.monday;
    return v.subtract(Duration(days: (v.weekday - first) % 7));
  }

  void stepCalendar(int direction) {
    if (calendarView != 2) {
      choose(day.add(Duration(days: (calendarView == 0 ? 1 : 7) * direction)));
      return;
    }
    final first = DateTime.utc(day.year, day.month + direction);
    choose(
      DateTime.utc(
        first.year,
        first.month,
        math.min(day.day, DateTime.utc(first.year, first.month + 1, 0).day),
      ),
    );
  }

  Widget calendarHeader() {
    final darkInk = LifeTheme.of(context).palette.onSurface;
    final weekdayShort = [
      for (var i = 0; i < 7; i++)
        DateFormat.E(
          lang,
        ).format(DateTime.utc(2024, 1, 7 + i)).characters.take(2).toString(),
    ];
    final month = calendarView == 2;
    final first = DateTime.utc(day.year, day.month);
    final start = startOfWeek(month ? first : day);
    final end = DateTime.utc(day.year, day.month + 1, 0);
    final weeks = month ? (end.difference(start).inDays + 7) ~/ 7 : 1;
    final digits = NumberFormat.decimalPattern(lang);
    final lunar = month && d['showHijri'] == true;
    Widget dateButton(DateTime date, {bool full = false}) {
      final selected = day == date;
      final list = agenda.on(date);
      final scheme = LifeTheme.of(context).palette;
      final bg = selected ? scheme.primary : const Color(0x00000000);
      final ink = selected ? scheme.onPrimary : darkInk;
      final label = lunar
          ? '${stamp(date)} · ${l.calendar} ≈ ${localDateLabel(date)}'
          : stamp(date);
      if (full) {
        return LifeRow(
          selected: selected,
          selectedColor: tone(0),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 12,
            vertical: 6,
          ),
          title: Text(label),
          onTap: () => choose(date),
          subtitle: list.isEmpty
              ? null
              : Text(list.map((e) => e.task['title']).join(' · ')),
          leading: LifeIcon(
            selected ? LifeIconId.checkCircleFilled : LifeIconId.calendarToday,
            color: LifeTheme.of(context).palette.primary,
          ),
        );
      }
      return Expanded(
        child: LifePressable(
          onTap: () => choose(date),
          semanticLabel: list.isEmpty
              ? label
              : '$label · ${l.agenda} ${digits.format(list.length)}',
          semanticSelected: selected,
          borderRadius: BorderRadius.circular(16),
          backgroundColor: bg,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(
              width: 1.3,
              color: date == today && !selected
                  ? LifeTheme.of(context).palette.secondary
                  : const Color(0x00000000),
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (!month)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Text(
                        weekdayShort[date.weekday % 7],
                        style: TextStyle(color: ink, fontSize: 12),
                      ),
                    ),
                  Text(
                    digits.format(date.day),
                    style: TextStyle(
                      fontSize: 16,
                      color: date.month == day.month || !month
                          ? ink
                          : LifeTheme.of(context).palette.onSurfaceVariant,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  if (lunar)
                    Text(
                      '≈${digits.format(hijri(date.add(Duration(days: agenda.dateAdjustment(date)))).$3)}',
                      style: TextStyle(color: ink, fontSize: 12),
                    ),
                  const SizedBox(height: 4),
                  SizedBox(
                    height: 5,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      spacing: 4,
                      children: [
                        for (final e in list.take(3))
                          Container(
                            width: 5,
                            height: 5,
                            decoration: BoxDecoration(
                              color: selected
                                  ? LifeTheme.of(context).palette.secondary
                                  : e.task['mode'] == 2
                                  ? LifeTheme.of(context).palette.secondary
                                  : LifeTheme.of(context).palette.primary,
                              shape: BoxShape.circle,
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    return DecoratedBox(
      decoration: BoxDecoration(
        color: LifeTheme.of(context).palette.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: LifeTheme.of(context).palette.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: stack([
          Row(
            children: [
              LifeIconButton(
                tooltip: l.back,
                onPressed: () => stepCalendar(-1),
                icon: LifeIconId.chevronLeft,
              ),
              Expanded(
                child: LifePressable(
                  onTap: () async {
                    final v = await pick(day);
                    if (v != null && mounted) choose(v);
                  },
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 48),
                    child: Center(
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Flexible(
                            child: Text(
                              DateFormat.yMMMM(lang).format(day),
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                                color: LifeTheme.of(context).palette.primary,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ),
                          const SizedBox(width: 8),
                          LifeIcon(
                            LifeIconId.expandMore,
                            size: 20,
                            color: LifeTheme.of(context).palette.primary,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              LifeIconButton(
                tooltip: l.next,
                onPressed: () => stepCalendar(1),
                icon: LifeIconId.chevronRight,
              ),
            ],
          ),
          Center(
            child: choices(
              [l.agenda, l.weekly, l.monthly],
              calendarView,
              (i) => switchCalendar(i),
            ),
          ),
          if (month)
            toggle(l.showHijri, lunar, (v) => save((x) => x['showHijri'] = v)),
          if (lunar) Text(l.estimate),
          if (calendarView != 0)
            LayoutBuilder(
              builder: (c, box) {
                if (box.maxWidth < 336 ||
                    MediaQuery.textScalerOf(c).scale(16) > 22) {
                  return stack([
                    for (int i = 0; i < (month ? end.day : 7); i++)
                      dateButton(
                        (month ? first : start).add(Duration(days: i)),
                        full: true,
                      ),
                  ]);
                }
                return stack([
                  if (month)
                    Row(
                      children: [
                        for (int i = 0; i < 7; i++)
                          Expanded(
                            child: Center(
                              child: Text(
                                weekdayShort[(start.weekday + i) % 7],
                              ),
                            ),
                          ),
                      ],
                    ),
                  for (int w = 0; w < weeks; w++)
                    Row(
                      children: [
                        for (int i = 0; i < 7; i++)
                          dateButton(start.add(Duration(days: w * 7 + i))),
                      ],
                    ),
                ]);
              },
            ),
          if (calendarView == 0) bar(),
        ]),
      ),
    );
  }

  List<Widget> timeline(List<Entry> es) {
    final conflicts = findPrayerConflicts(agenda, es, day, after: now);
    final entries = <(DateTime?, Widget)>[];
    for (final (i, p) in prayers.indexed) {
      final at = agenda.prayer(p, day);
      if (at != null)
        entries.add((
          at,
          // Prayer is a quiet time marker, tasks are the cards: a flat
          // row with a small gold icon, no tinted panel chrome.
          LifePressable(
            borderRadius: BorderRadius.circular(16),
            onTap: () => openTimetable(day),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                child: Row(
                  children: [
                    LifeIcon(
                      LifeIconId.wbTwilight,
                      size: 20,
                      color: LifeTheme.of(context).palette.secondary,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        names[i],
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          color: LifeTheme.of(context).palette.onSurfaceVariant,
                        ),
                      ),
                    ),
                    Text(
                      time(at),
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),
                    const SizedBox(width: 8),
                    const LifeIcon(LifeIconId.chevronRight, size: 20),
                  ],
                ),
              ),
            ),
          ),
        ));
    }
    for (final e in es) {
      entries.add((e.time, taskTile(e)));
    }
    entries.sort(
      (a, b) => (a.$1?.millisecondsSinceEpoch ?? 9000000000000000).compareTo(
        b.$1?.millisecondsSinceEpoch ?? 9000000000000000,
      ),
    );
    return [
      row([
        heading(stamp(day)),
        if (day != today)
          LifeButton(
            label: l.today,
            kind: LifeButtonKind.text,
            onPressed: () => choose(today),
          ),
      ]),
      Text(
        place,
        style: TextStyle(
          color: LifeTheme.of(context).palette.onSurfaceVariant,
          fontWeight: FontWeight.w600,
        ),
      ),
      if (conflicts.isNotEmpty)
        ReadingPanel(
          tone: tone(1),
          child: stack([
            heading('Prayer conflict'),
            for (final c in conflicts) ...[
              Text(
                '${c.entry.task['title']} overlaps ${c.prayerName} (${time(c.prayerAt)}).',
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              if (c.suggestedStart != null)
                LifeButton(
                  label:
                      'Move ${c.entry.task['title']} to ${time(c.suggestedStart)}',
                  kind: LifeButtonKind.secondary,
                  onPressed: () async {
                    final target = c.suggestedStart!;
                    if (!await confirm(
                      l.save,
                      '${c.entry.task['title']} → ${stamp(target)} · ${time(target)} (clear of ${c.prayerName})',
                    )) {
                      return;
                    }
                    await save(
                      (x) => moveOccurrence(
                        x,
                        c.entry,
                        civil(target),
                        scheduled: target,
                      ),
                      c.entry.task['title'] as String?,
                    );
                  },
                ),
            ],
          ], gap: AppSpace.xs),
        ),
      for (final entry in entries) entry.$2,
      if (es.isEmpty)
        panel([
          Center(
            child: LifeAvatar(
              radius: 24,
              backgroundColor: tone(0),
              child: LifeIcon(
                LifeIconId.eventAvailable,
                color: LifeTheme.of(context).palette.primary,
              ),
            ),
          ),
          Center(
            child: Text(
              l.empty,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
          btn(l.add, () => editor()),
        ]),
    ];
  }

  void openTimetable(DateTime date) =>
      context.push('/tools/prayer?date=${iso(date)}');
}
