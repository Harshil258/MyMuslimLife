part of '../../main.dart';

extension PlanCalendar on Home {
  DateTime startOfWeek(DateTime v) {
    final first = MaterialLocalizations.of(context).firstDayOfWeekIndex;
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
    final strings = MaterialLocalizations.of(context);
    final darkInk = Theme.of(context).colorScheme.onSurface;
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
      final scheme = Theme.of(context).colorScheme;
      final bg = selected ? scheme.primary : Colors.transparent;
      final ink = selected ? scheme.onPrimary : darkInk;
      final label = lunar
          ? '${stamp(date)} · ${l.calendar} ≈ ${localDateLabel(date)}'
          : stamp(date);
      if (full) {
        return Material(
          color: selected ? tone(0) : Colors.transparent,
          borderRadius: BorderRadius.circular(16),
          child: ListTile(
            selected: selected,
            title: Text(label),
            onTap: () => choose(date),
            subtitle: list.isEmpty
                ? null
                : Text(list.map((e) => e.task['title']).join(' · ')),
            leading: Icon(
              selected ? Icons.check_circle : Icons.calendar_today_outlined,
            ),
          ),
        );
      }
      return Expanded(
        child: Semantics(
          label: list.isEmpty
              ? label
              : '$label · ${l.agenda} ${digits.format(list.length)}',
          button: true,
          selected: selected,
          child: ExcludeSemantics(
            child: Material(
              color: bg,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: BorderSide(
                  width: 1.3,
                  color: date == today && !selected
                      ? Theme.of(context).colorScheme.secondary
                      : Colors.transparent,
                ),
              ),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: () => choose(date),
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
                              strings.narrowWeekdays[date.weekday % 7],
                              style: TextStyle(color: ink, fontSize: 12),
                            ),
                          ),
                        Text(
                          digits.format(date.day),
                          style: TextStyle(
                            fontSize: 16,
                            color: date.month == day.month || !month
                                ? ink
                                : Theme.of(
                                    context,
                                  ).colorScheme.onSurfaceVariant,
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
                                        ? Theme.of(
                                            context,
                                          ).colorScheme.secondary
                                        : e.task['mode'] == 2
                                        ? Theme.of(
                                            context,
                                          ).colorScheme.secondary
                                        : Theme.of(context).colorScheme.primary,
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
            ),
          ),
        ),
      );
    }

    return Material(
      color: Theme.of(context).colorScheme.surface,
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: stack([
          Row(
            children: [
              IconButton(
                tooltip: strings.previousPageTooltip,
                onPressed: () => stepCalendar(-1),
                icon: const Icon(Icons.chevron_left),
              ),
              Expanded(
                child: TextButton(
                  onPressed: () async {
                    final v = await pick(day);
                    if (v != null && mounted) choose(v);
                  },
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Flexible(
                        child: Text(
                          DateFormat.yMMMM(lang).format(day),
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ),
                      const SizedBox(width: 8),
                      const Icon(Icons.expand_more, size: 20),
                    ],
                  ),
                ),
              ),
              IconButton(
                tooltip: strings.nextPageTooltip,
                onPressed: () => stepCalendar(1),
                icon: const Icon(Icons.chevron_right),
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
                                strings.narrowWeekdays[(start.weekday + i) % 7],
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
    final entries = <(DateTime?, Widget)>[];
    for (final (i, p) in prayers.indexed) {
      final at = agenda.prayer(p, day);
      if (at != null)
        entries.add((
          at,
          // Prayer is a quiet time marker, tasks are the cards: a flat
          // row with a small gold icon, no tinted panel chrome.
          Material(
            color: Colors.transparent,
            child: InkWell(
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
                      Icon(
                        Icons.wb_twilight_rounded,
                        size: 20,
                        color: Theme.of(context).colorScheme.secondary,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          names[i],
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            color: Theme.of(
                              context,
                            ).colorScheme.onSurfaceVariant,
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
                      const Icon(Icons.chevron_right, size: 20),
                    ],
                  ),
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
          TextButton(onPressed: () => choose(today), child: Text(l.today)),
      ]),
      Text(
        place,
        style: TextStyle(
          color: Theme.of(context).colorScheme.onSurfaceVariant,
          fontWeight: FontWeight.w600,
        ),
      ),
      for (final entry in entries) entry.$2,
      if (es.isEmpty)
        panel([
          Center(
            child: CircleAvatar(
              radius: 24,
              backgroundColor: tone(0),
              child: const Icon(Icons.event_available_outlined),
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
