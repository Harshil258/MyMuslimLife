part of '../../main.dart';

extension Adaptation on Home {
  String clockLabel(int m) => formatLifeTime(context, m ~/ 60, m % 60);
  Future<int?> minutePicker(int m) async {
    final value = await showLifeTimePicker(
      context: context,
      initialHour: m ~/ 60,
      initialMinute: m % 60,
      title: l.start,
      cancelLabel: l.cancel,
      confirmLabel: l.save,
    );
    return value == null ? null : value.$1 * 60 + value.$2;
  }

  Future<void> dayChange(bool rest, {DateTime? reviewDate}) async {
    final rev = life.revision, start = today;
    final origin = reviewDate ?? start;
    int? expiry;
    final tasks = agenda
        .on(origin)
        .where(
          (e) =>
              (e.task['mode'] == 0 ||
                  reviewDate != null && e.task['mode'] == 3) &&
              !e.done,
        )
        .toList();
    final ids = <String>{};
    final tomorrow = start.add(const Duration(days: 1));
    final ok = await dialog<bool>(
      rest ? l.rest : l.busy,
      (c, set) => stack([
        Text(rest ? '${l.later} · ${stamp(tomorrow)}' : l.hideToday),
        if (!rest)
          LifeButton(
            label: expiry == null ? l.until : clockLabel(expiry!),
            kind: LifeButtonKind.secondary,
            onPressed: () async {
              final v = await minutePicker(
                expiry ?? (now.hour * 60 + now.minute),
              );
              if (v == null || !c.mounted) return;
              if (!wall(agenda.zone, start, v).isAfter(now)) {
                msg(l.invalid);
                return;
              }
              set(() => expiry = v);
            },
          ),
        if (tasks.isEmpty) Text(l.empty),
        for (final e in tasks)
          LifeCheckboxRow(
            value: ids.contains(e.task['id']),
            contentPadding: EdgeInsets.zero,
            title: Text(e.task['title']),
            subtitle: Text(describe(e)),
            onChanged: (v) => set(
              () =>
                  v == true ? ids.add(e.task['id']) : ids.remove(e.task['id']),
            ),
          ),
        if (ids.isNotEmpty)
          btn(l.preview, () async {
            final selected = tasks
                .where((e) => ids.contains(e.task['id']))
                .map(
                  (e) =>
                      "${e.task['title']} · ${stamp(origin)} → ${rest
                          ? stamp(tomorrow)
                          : expiry == null
                          ? stamp(tomorrow)
                          : clockLabel(expiry!)}",
                )
                .join('\n');
            if (await confirm(rest ? l.later : l.hideToday, selected) &&
                c.mounted)
              Navigator.pop(c, true);
          }),
      ]),
    );
    if (ok != true || !mounted) return;
    await save((x) {
      validateRevision(rev, life.revision);
      if (start != today) throw StateError('Day changed');
      if (rest) {
        for (final e in tasks.where((e) => ids.contains(e.task['id']))) {
          moveOccurrence(x, e, tomorrow);
        }
      } else {
        x['busy'] = {
          'date': iso(start),
          'ids': ids.toList(),
          'expires': wall(
            agenda.zone,
            expiry == null ? tomorrow : start,
            expiry ?? 0,
          ).millisecondsSinceEpoch,
        };
      }
    }, rest ? l.rest : l.busy);
  }

  void moveOccurrence(
    Data x,
    Entry e,
    DateTime target, {
    tz.TZDateTime? scheduled,
  }) {
    task(x, e)['skip'].add(e.key);
    x['tasks'].add({
      ...e.task,
      'id': const Uuid().v4(),
      'date': iso(target),
      'done': [],
      'skip': [],
      'repeat': 0,
      'until': null,
      'count': null,
      'days': [],
      if (scheduled != null) ...{
        'mode': 1,
        'instant': scheduled.millisecondsSinceEpoch,
        'minutes': scheduled.hour * 60 + scheduled.minute,
        'zone': agenda.zone.name,
      },
    });
  }

  Future<void> shiftWindow({Entry? entry}) async {
    final rev = life.revision;
    int from =
        entry?.task['from'] ??
        d['shift']?['from'] ??
        (entry == null ? 1320 : 540);
    int until =
        entry?.task['to'] ?? d['shift']?['to'] ?? (entry == null ? 360 : 1020);
    tz.TZDateTime? slot;
    String? error;
    final ok = await dialog<bool>(
      entry == null ? l.shift : l.suggest,
      (c, set) => stack([
        Text(l.shiftHint),
        LifeButton(
          label: '${l.start} · ${clockLabel(from)}',
          kind: LifeButtonKind.secondary,
          onPressed: () async {
            final m = await minutePicker(from);
            if (m != null && c.mounted) set(() => from = m);
          },
        ),
        LifeButton(
          label: '${l.finish} · ${clockLabel(until)}',
          kind: LifeButtonKind.secondary,
          onPressed: () async {
            final m = await minutePicker(until);
            if (m != null && c.mounted) set(() => until = m);
          },
        ),
        if (error != null)
          Semantics(
            liveRegion: true,
            child: Text(
              error!,
              style: TextStyle(
                color: LifeTheme.of(context).palette.error,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        btn(l.preview, () async {
          if (from == until) {
            set(() => error = l.invalid);
            return;
          }
          String line = '${clockLabel(from)} – ${clockLabel(until)}';
          if (entry != null) {
            slot = agenda.slot(
              entry.day,
              from,
              until,
              entry.length,
              after: now,
            );
            if (slot == null) {
              set(() => error = l.noSlot);
              return;
            }
            line =
                "${entry.task['title']}\n${stamp(slot!)} · ${time(slot)}\n${entry.length} ${l.mins}";
          }
          if (await confirm(l.save, line) && c.mounted) Navigator.pop(c, true);
        }),
      ]),
    );
    if (ok != true || !mounted) return;
    await save((x) {
      validateRevision(rev, life.revision);
      if (entry == null) {
        x['shift'] = {'from': from, 'to': until};
      } else {
        if (slot!.isBefore(now)) throw StateError('Past slot');
        moveOccurrence(x, entry, civil(slot!), scheduled: slot);
      }
    }, entry?.task['title'] ?? l.shift);
  }

  String get tripLine {
    final Data trip = d['trip'];
    final home = trip['home'];
    final at = tz.TZDateTime.fromMillisecondsSinceEpoch(
      tz.getLocation(cities[home]!.$1),
      trip['end'],
    );
    return "${d['city']} → $home · ${stamp(at)} ${time(at)} · ${at.location.name}";
  }

  Future<void> endTrip() async {
    final rev = life.revision;
    final home = d['trip']['home'];
    if (await confirm(l.backHome, '$home\n${l.dateChange}'))
      await save((x) {
        validateRevision(rev, life.revision);
        returnHome(x);
      });
  }

  Future<void> tripSetup() async {
    final rev = life.revision;
    final origin = d['city'];
    final options = cities.keys.where((v) => v != origin).toList();
    final durations = [6, 12, 24, 48, 72, 168, 336];
    int hours = 24, index = -1;
    DateTime? departure;
    final result = await dialog<bool>(
      l.trip,
      (c, update) => stack([
        Text(l.tripHint),
        heading('${l.home} · $origin'),
        choices(options, index, (v) => update(() => index = v)),
        heading(l.hours),
        choices(
          durations.map((v) => '$v').toList(),
          durations.indexOf(hours),
          (v) => update(() => hours = durations[v]),
        ),
        if (index >= 0)
          btn(l.preview, () async {
            departure = now;
            final next = {...d};
            startTrip(next, options[index], departure!, Duration(hours: hours));
            final there = Agenda(next);
            final local = tz.TZDateTime.from(departure!, there.zone);
            final end = departure!.add(Duration(hours: hours));
            final lines = [
              '${options[index]} · ${stamp(local)} ${time(local)} · ${there.zone.name}',
              '${l.backHome} · $origin · ${stamp(end)} ${time(end)} · ${agenda.zone.name}',
              l.dateChange,
              l.missing,
            ];
            final seen = <String>{};
            for (int i = 0; i <= hours ~/ 24 + 1; i++) {
              for (final e in agenda.on(today.add(Duration(days: i)))) {
                if (e.done ||
                    e.time == null ||
                    e.time!.isBefore(departure!) ||
                    !e.time!.isBefore(end) ||
                    !seen.add(e.task['id']))
                  continue;
                final revised = there.resolve(e.task, e.day)?.time;
                lines.add(
                  "${e.task['title']} · ${stamp(e.time!)} ${time(e.time)} → ${revised == null ? l.unavailable : '${stamp(revised)} ${time(revised)}'}",
                );
              }
            }
            if (await confirm(l.trip, lines.join('\n')) && c.mounted)
              Navigator.pop(c, true);
          }),
      ]),
    );
    if (result == true && mounted)
      await save((x) {
        validateRevision(rev, life.revision);
        if (!departure!.add(Duration(hours: hours)).isAfter(now))
          throw StateError('expired');
        startTrip(x, options[index], departure!, Duration(hours: hours));
      }, l.trip);
  }

  bool get busyToday =>
      d['busy'] != null &&
      d['busy']['date'] == iso(today) &&
      d['busy']['expires'] > now.millisecondsSinceEpoch;
  List<Widget> modes() => [
    panel([
      heading(l.discreetMode),
      choices(
        channelLabels,
        d['channel'] ?? 0,
        (v) => save((x) => x['channel'] = v),
      ),
      const LifeDivider(),
      link(l.busy, LifeIconId.filterList, () => dayChange(false), l.hideToday),
      if (busyToday)
        LifeButton(
          label: l.restore,
          kind: LifeButtonKind.secondary,
          onPressed: () => save((x) => x.remove('busy')),
        ),
      const LifeDivider(),
      link(l.rest, LifeIconId.spa, () => dayChange(true), l.later),
      const LifeDivider(),
      link(
        l.shift,
        LifeIconId.nightlight,
        () => shiftWindow(),
        d['shift'] == null
            ? l.shiftHint
            : '${clockLabel(d['shift']['from'])} – ${clockLabel(d['shift']['to'])}',
      ),
      if (d['shift'] != null)
        LifeButton(
          label: l.restore,
          kind: LifeButtonKind.secondary,
          onPressed: () => save((x) => x.remove('shift')),
        ),
    ]),
    heading(l.travel),
    Text(l.dateChange),
  ];
}
