part of '../../main.dart';

final referenceLookup = Provider((ref) => lookup);

extension Tools on Home {
  List<String> get names => [
    l.fajr,
    l.dhuhr,
    l.asr,
    l.maghrib,
    l.isha,
    l.suhoor,
    l.iftar,
  ];
  String get place => "${d['city'] ?? l.city} · ${agenda.zone.name}";
  Future<void> changeCity(
    String city,
    BuildContext? sheet, {
    int? distance,
  }) async {
    if (city == d['city'] && distance == null) return;
    if (d['trip'] != null && city == d['trip']['home']) {
      await endTrip();
      if (sheet != null && sheet.mounted) Navigator.pop(sheet);
      return;
    }
    final next = Agenda({...d, 'city': city, 'table': null});
    final local = tz.TZDateTime.from(now, next.zone);
    final preview = <String>[
      if (distance != null) '≈ $distance km',
      '${stamp(local)} · ${time(local)} · ${next.zone.name}',
      l.dateChange,
    ];
    final seen = <String>{};
    for (int i = 0; i < 7; i++) {
      for (final e in agenda.on(today.add(Duration(days: i)))) {
        if (e.done || e.time == null || !seen.add(e.task['id'])) continue;
        final revised = next.resolve(e.task, e.day)?.time;
        preview.add(
          "${e.task['title']} · ${time(e.time)} → ${revised == null ? l.unavailable : '${stamp(revised)} ${time(revised)}'}",
        );
      }
    }
    final revision = life.revision;
    if ((d['city'] != null || distance != null || seen.isNotEmpty) &&
        !await confirm(city, preview.join('\n')))
      return;
    if (city != d['city']) {
      await save((x) {
        validateRevision(revision, life.revision);
        x['city'] = city;
        x.remove('raw');
        x.remove('table');
        x.remove('adjust');
        x.remove('busy');
      }, city);
    }
    if (sheet != null && sheet.mounted) Navigator.pop(sheet);
  }

  Widget location([BuildContext? sheet]) => panel([
    heading(l.city),
    Text(place),
    if (d['stage'] == 8 && d['city'] != null)
      if (d['trip'] == null)
        link(l.trip, Icons.flight_takeoff, tripSetup)
      else
        link(l.backHome, Icons.flight_land, endTrip, tripLine),
    if (d['age'] == 'adult')
      link(l.nearby, Icons.my_location_rounded, () async {
        if (!await confirm(l.nearby, l.nearbyInfo)) return;
        try {
          final point = await native.invokeListMethod<double>('locate');
          if (!mounted || d['kid'] != null || d['age'] != 'adult') return;
          final match = point == null ? null : nearestCity(point[0], point[1]);
          if (match == null) {
            msg(l.noCity);
            return;
          }
          await changeCity(match.$1, sheet, distance: match.$2);
        } catch (_) {
          if (mounted) msg(l.noCity);
        }
      }),
    link(
      MaterialLocalizations.of(context).searchFieldLabel,
      Icons.search,
      () async {
        var query = '';
        final selected = await dialog<String>(l.city, (c, update) {
          final matches = cities.keys
              .where((city) => city.toLowerCase().contains(query))
              .toList();
          return stack([
            TextField(
              autofocus: true,
              decoration: InputDecoration(
                labelText: MaterialLocalizations.of(c).searchFieldLabel,
              ),
              onChanged: (v) => update(() => query = v.trim().toLowerCase()),
            ),
            if (matches.isEmpty) Text(l.noResults),
            for (final city in matches)
              link(
                city,
                Icons.location_city_outlined,
                () => Navigator.pop(c, city),
                cities[city]!.$1,
              ),
          ]);
        });
        if (selected != null && mounted) await changeCity(selected, sheet);
      },
    ),
    choices(
      cities.keys.toList(),
      cities.keys.toList().indexOf(d['city'] ?? ''),
      (i) => changeCity(cities.keys.elementAt(i), sheet),
    ),
    if (d['table'] == null)
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.info_outline,
            color: Theme.of(context).colorScheme.secondary,
          ),
          const SizedBox(width: 8),
          Expanded(child: Text(l.missing)),
        ],
      ),
  ]);
  Future<bool> permission() async {
    try {
      if (await native.invokeMethod<bool>('allow') == true) return true;
    } catch (_) {}
    if (mounted) msg(l.denied);
    return false;
  }

  Widget notifications() => panel([
    heading(l.alerts),
    Text(l.delay),
    toggle(l.task, d['notify'] == true, (b) async {
      if (!b || await permission()) await save((x) => x['notify'] = b);
    }),
    if (d['stage'] == 6) ...[
      choices(
        channelLabels,
        d['channel'] ?? 0,
        (v) => save((x) => x['channel'] = v),
      ),
      link(
        l.checkAlert,
        Icons.notifications_active_outlined,
        () => testAlert(d['channel'] ?? 0),
      ),
    ],
    if (d['stage'] == 8) ...notificationOptions(),
    if (d['table'] != null)
      for (final (i, p) in prayers.indexed)
        toggle(names[i], d['alerts'].contains(p), (b) async {
          if (!b || await permission())
            await save((x) => b ? x['alerts'].add(p) : x['alerts'].remove(p));
        }),
  ]);
  List<(String, IconData, String)> get toolItems => [
    (l.qibla, Icons.explore_outlined, '/tools/qibla'),
    (l.calendar, Icons.calendar_today, '/tools/hijri'),
    (l.ramadan, Icons.dark_mode_outlined, '/tools/ramadan'),
    (l.focus, Icons.timer_outlined, '/plan/focus'),
    (l.lists, Icons.checklist, '/plan/lists'),
    (l.tasbih, Icons.touch_app_outlined, '/tools/tasbih'),
    (l.mySpace, Icons.spa_outlined, '/space'),
    (l.settings, Icons.settings_outlined, '/settings'),
  ];
  bool pinned(int i) => i == 3 || i == 4
      ? !d['hidden'].contains(i - 1)
      : (d['pins'] as List? ?? []).contains(i);
  List<Widget> tools() => [
    hero(),
    tiles([
      for (final (i, item) in toolItems.indexed)
        shortcut(item.$1, item.$2, item.$3, i % 4),
    ]),
    ExpansionTile(
      leading: const Icon(Icons.push_pin_outlined),
      title: Text(l.pinTools),
      children: [
        for (final (i, item) in toolItems.indexed)
          toggle(
            item.$1,
            pinned(i),
            (on) => save((x) {
              if (i == 3 || i == 4) {
                final List hidden = x['hidden'];
                if (on) {
                  hidden.remove(i - 1);
                } else if (!hidden.contains(i - 1)) {
                  hidden.add(i - 1);
                }
              } else {
                final List pins = x['pins'] ??= <int>[];
                if (!on) {
                  pins.remove(i);
                } else if (!pins.contains(i)) {
                  pins.add(i);
                }
              }
            }),
          ),
      ],
    ),
  ];
  String get source => d['table'] == null
      ? l.missing
      : "${d['table']['source']} · ${d['table']['version']}";
  Widget hero() {
    String? next;
    DateTime? when;
    for (final date in [today, today.add(const Duration(days: 1))]) {
      if (agenda.prayer('Fajr', date) == null) break;
      for (final (i, p) in prayers.indexed) {
        final t = agenda.prayer(p, date);
        if (t != null && t.isAfter(now)) {
          when = t;
          next = names[i];
          break;
        }
      }
      if (next != null) break;
    }
    return Material(
      color: green,
      borderRadius: BorderRadius.circular(20),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => go('/tools/prayer'),
        child: Stack(
          children: [
            Positioned.fill(
              child: RepaintBoundary(
                child: CustomPaint(
                  painter: Horizon(
                    Directionality.of(context) == TextDirection.rtl,
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(24),
              child: DefaultTextStyle.merge(
                style: const TextStyle(
                  color: cream,
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  height: 1.35,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Icons.wb_twilight_rounded,
                          color: goldOnDark,
                          size: 21,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            next == null ? l.prayer : '${l.upcoming} · $next',
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                        const Icon(
                          Icons.arrow_outward_rounded,
                          color: cream,
                          size: 20,
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Text(
                      d['city'] == null
                          ? l.city
                          : when == null
                          ? l.unavailable
                          : time(when),
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 36,
                        height: 1.15,
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(source, style: const TextStyle(fontSize: 13)),
                    if (when != null)
                      ValueListenableBuilder<int>(
                        valueListenable: tick,
                        builder: (_, _, _) => Semantics(
                          liveRegion: true,
                          label:
                              '${l.upcoming} · ${when.difference(now).toString().split('.').first}',
                          child: ExcludeSemantics(
                            child: Text(
                              when.difference(now).toString().split('.').first,
                              textDirection: TextDirection.ltr,
                              style: const TextStyle(
                                fontFeatures: [FontFeature.tabularFigures()],
                              ),
                            ),
                          ),
                        ),
                      ),
                    const SizedBox(height: 24),
                    Row(
                      children: [
                        const Icon(
                          Icons.location_on_outlined,
                          color: cream,
                          size: 17,
                        ),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            d['city'] ?? agenda.zone.name,
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> online() async {
    final String city = d['city'];
    final date = day;
    bool hanafi = false;
    final granted = await dialog<bool>(
      l.onlineTimes,
      (c, update) => stack([
        heading('AlAdhan · $city'),
        Text(stamp(date)),
        Text(l.shareCity),
        Text(l.unreviewed),
        heading(l.asr),
        choices(
          [l.standardAsr, l.hanafi],
          hanafi ? 1 : 0,
          (i) => update(() => hanafi = i == 1),
        ),
        btn(l.next, () => Navigator.pop(c, true)),
      ]),
    );
    if (!mounted ||
        granted != true ||
        d['kid'] != null ||
        d['age'] != 'adult' ||
        d['city'] != city)
      return;
    final result = ref.read(referenceLookup)(city, date, hanafi);
    final labels = [l.fajr, l.sunrise, ...names.skip(1).take(4)];
    await dialog<void>(
      'AlAdhan · $city',
      (c, _) => FutureBuilder<ReferenceDay>(
        future: result,
        builder: (context, snapshot) {
          if (snapshot.hasError) return Text(l.lookupError);
          final data = snapshot.data;
          if (data == null) return const LinearProgressIndicator();
          return stack([
            Text('${stamp(date)} · ${cities[city]!.$1}'),
            Text(
              l.unreviewed,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            for (final (i, t) in data.starts.indexed)
              row([
                Text(labels[i]),
                Text(
                  time(t),
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                ),
              ]),
            const Divider(),
            Text('AlAdhan API v1 · ${data.method}'),
            Text('${l.asr} · ${hanafi ? l.hanafi : l.standardAsr}'),
          ]);
        },
      ),
    );
  }

  Widget prayerGuide() => link(l.prayerGuide, Icons.menu_book_outlined, () {
    final terms = [...names, l.qibla];
    final meanings = [
      l.dawnMeaning,
      l.middayMeaning,
      l.afternoonMeaning,
      l.sunsetMeaning,
      l.nightMeaning,
      l.suhoorMeaning,
      l.iftarMeaning,
      l.qiblaMeaning,
    ];
    dialog<void>(
      l.prayerGuide,
      (c, _) => stack([
        for (final (i, term) in terms.indexed)
          Semantics(
            container: true,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [heading(term), Text(meanings[i])],
            ),
          ),
      ]),
    );
  });

  List<Widget> timetable() => [
    prayerGuide(),
    choices(
      [l.daily, l.monthly],
      calendarView == 2 ? 1 : 0,
      (i) => switchCalendar(i == 1 ? 2 : 0),
    ),
    if (calendarView == 2)
      prayerMonth()
    else ...[
      bar(),
      // Release has no network lookup by design (privacy): say so plainly
      // and give the manual setup path instead of a bare "Unavailable".
      if (d['table'] == null)
        panel([
          Center(
            child: CircleAvatar(
              radius: 24,
              backgroundColor: tone(1),
              child: const Icon(Icons.wb_twilight_rounded),
            ),
          ),
          Center(child: heading(l.prayer)),
          Text(l.missing, textAlign: TextAlign.center),
          Text(l.local, textAlign: TextAlign.center),
          Text(
            d['city'] == null ? l.city : l.load,
            textAlign: TextAlign.center,
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
          if (d['city'] != null) btn(l.load, importTable),
        ]),
      if (kDebugMode &&
          d['city'] != null &&
          d['age'] == 'adult' &&
          d['kid'] == null)
        link(l.onlineTimes, Icons.public, online),
      panel([
        heading(place),
        Text(source),
        for (final (i, p) in prayers.indexed) ...[
          Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: () => prayerDetails(i, day),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 48),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          names[i],
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      Text(
                        time(agenda.prayer(p, day)),
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          fontFeatures: [FontFeature.tabularFigures()],
                        ),
                      ),
                      const SizedBox(width: 8),
                      const Icon(Icons.chevron_right),
                    ],
                  ),
                ),
              ),
            ),
          ),
          if (agenda.prayer('mosque$p', day) != null)
            Text(
              '${l.mosque} · ${time(agenda.prayer('mosque$p', day))}',
              style: const TextStyle(
                fontFeatures: [FontFeature.tabularFigures()],
              ),
            ),
          if (i < prayers.length - 1) const Divider(),
        ],
        const Divider(),
        Row(
          children: [
            Expanded(
              child: Text(
                l.sunrise,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            Text(
              time(agenda.prayer('Sunrise', day)),
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                fontFeatures: [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
      ]),
    ],
    location(),
    // With a table loaded, replacing it is secondary; without one the
    // setup panel above already carries the single filled primary.
    if (d['city'] != null && d['table'] != null)
      OutlinedButton(onPressed: importTable, child: Text(l.load)),
    if (d['table'] != null) ...[
      const SizedBox(height: 8),
      TextButton.icon(
        style: TextButton.styleFrom(
          foregroundColor: Theme.of(context).colorScheme.error,
          minimumSize: const Size(48, 48),
        ),
        onPressed: clearTable,
        icon: const Icon(Icons.remove_circle_outline),
        label: Text(l.resetTable),
      ),
    ],
    notifications(),
  ];
  Widget prayerMonth() {
    final start = DateTime.utc(day.year, day.month);
    final length = DateTime.utc(day.year, day.month + 1, 0).day;
    final strings = MaterialLocalizations.of(context);
    final schedule = agenda;
    return panel([
      heading(place),
      row([
        IconButton(
          tooltip: strings.previousMonthTooltip,
          onPressed: start.year == 1900 && start.month == 1
              ? null
              : () => stepCalendar(-1),
          icon: const Icon(Icons.chevron_left),
        ),
        Text(
          DateFormat.yMMMM(lang).format(start),
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        IconButton(
          tooltip: strings.nextMonthTooltip,
          onPressed: start.year == 2199 && start.month == 12
              ? null
              : () => stepCalendar(1),
          icon: const Icon(Icons.chevron_right),
        ),
      ]),
      Text(source),
      for (int n = 0; n < length; n++)
        Builder(
          builder: (context) {
            final date = start.add(Duration(days: n));
            final available = schedule.prayer('Fajr', date) != null;
            return Material(
              color: date == today ? tone(0) : Colors.transparent,
              // Today is also labelled in text below, never colour-only.
              borderRadius: BorderRadius.circular(16),
              child: InkWell(
                key: ValueKey('prayer-${iso(date)}'),
                borderRadius: BorderRadius.circular(16),
                onTap: () {
                  choose(date);
                  switchCalendar(0);
                },
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              DateFormat.MMMEd(lang).format(date),
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          if (date == today)
                            Text(
                              l.today,
                              style: TextStyle(
                                fontWeight: FontWeight.w800,
                                color: Theme.of(context).colorScheme.primary,
                              ),
                            ),
                          const SizedBox(width: 8),
                          const Icon(Icons.chevron_right),
                        ],
                      ),
                      const SizedBox(height: 8),
                      if (!available)
                        Text(
                          l.unavailable,
                          style: TextStyle(
                            color: Theme.of(
                              context,
                            ).colorScheme.onSurfaceVariant,
                          ),
                        )
                      else
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            for (final (i, p) in prayers.indexed)
                              Text(
                                '${names[i]} · ${time(schedule.prayer(p, date))}',
                                style: const TextStyle(
                                  fontFeatures: [FontFeature.tabularFigures()],
                                ),
                              ),
                          ],
                        ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
    ]);
  }

  List<String> tableChanges(Agenda next) {
    final original = agenda;
    final start = today;
    final dates = <String>{
      ...?(d['table']?['days'] as Data?)?.keys,
      ...?(next.data['table']?['days'] as Data?)?.keys,
    }.where((key) => key.compareTo(iso(start)) >= 0).toList()..sort();
    final changes = <String>[];
    for (final t in d['tasks']) {
      if (t['mode'] != 2) continue;
      int count = 0;
      String? first;
      for (final key in dates) {
        final anchorDay = date(key);
        final before = original.resolve(t, anchorDay);
        if (before == null || before.done) continue;
        final after = next.resolve(t, anchorDay);
        if (before.time == after?.time) continue;
        count++;
        String format(DateTime? value) =>
            value == null ? l.unavailable : '${stamp(value)} ${time(value)}';
        first ??= '${format(before.time)} → ${format(after?.time)}';
      }
      if (count > 0) changes.add("${t['title']} ($count) · $first");
    }
    return changes.isEmpty ? [] : [l.affected, ...changes];
  }

  Future<void> clearTable() async {
    final rev = life.revision;
    final summary = [
      source,
      l.missing,
      ...tableChanges(Agenda({...d, 'table': null})),
    ];
    if (await confirm(l.resetTable, summary.join('\n')) && mounted) {
      await save((x) {
        validateRevision(rev, life.revision);
        x.remove('table');
        x.remove('raw');
        x['alerts'] = [];
        x.remove('channels');
      });
    }
  }

  Future<void> importTable() async {
    String raw = '';
    final result = await dialog<String>(
      l.load,
      (c, _) => stack([
        Text(l.missing),
        Text(l.local),
        TextFormField(
          maxLines: 6,
          decoration: const InputDecoration(labelText: 'JSON'),
          onChanged: (s) => raw = s,
        ),
        btn(l.preview, () => Navigator.pop(c, raw)),
      ]),
    );
    if (result == null) return;
    try {
      final file = reviewed(result, d['city']);
      final dates = (file['days'] as Data).keys.toList()..sort();
      final revision = life.revision;
      final changed = Agenda({...d, 'table': file});
      final preview = <String>[
        "${file['source']} · ${file['version']}",
        place,
        "${dates.first} – ${dates.last} (${dates.length})",
        for (final (i, p) in prayers.indexed)
          "${names[i]} · ${time(agenda.prayer(p, day))} → ${time(changed.prayer(p, day))}",
      ];
      preview.insert(3, stamp(day));
      preview.addAll(tableChanges(changed));
      if (await confirm(l.load, preview.join('\n')))
        await save((x) {
          validateRevision(revision, life.revision);
          x['raw'] = result;
          x['table'] = file;
        });
    } catch (_) {
      if (mounted) msg(l.reject);
    }
  }

  List<Widget> qibla() {
    final coords = cities[d['city']];
    if (coords == null)
      return [
        panel([
          Center(
            child: CircleAvatar(
              radius: 24,
              backgroundColor: tone(0),
              child: const Icon(Icons.explore_outlined),
            ),
          ),
          Center(child: heading(l.qibla)),
          Text(l.qiblaMeaning, textAlign: TextAlign.center),
          Text(l.manual, textAlign: TextAlign.center),
        ]),
        location(),
      ];
    final b = bearing(coords.$2, coords.$3);
    return [
      Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          gradient: const RadialGradient(
            radius: .85,
            colors: [green, darkGround],
          ),
        ),
        padding: const EdgeInsets.all(24),
        child: DefaultTextStyle.merge(
          style: const TextStyle(color: cream, height: 1.4),
          child: stack([
            Center(
              child: Text(
                place,
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
            Compass(coords.$2, coords.$3, b, key: ValueKey(place)),
          ]),
        ),
      ),
      panel([
        link(l.city, Icons.location_on_outlined, () async {
          await dialog<void>(l.qibla, (c, _) => location(c));
        }, place),
        link(
          l.helpPrivacy,
          Icons.help_outline,
          () => dialog<void>(
            l.qibla,
            (c, _) => stack([Text(l.confidence), Text(l.manual)]),
          ),
        ),
      ]),
    ];
  }

  Future<void> mealSettings() async {
    final leads = [
      for (final key in ['Suhoor', 'Iftar']) (d['mealLead']?[key] ?? 0) as int,
    ];
    var alerts = d['mealAlerts'] == true;
    final snapshot = day;
    final result = await dialog<bool>(
      l.mealSetup,
      (c, update) => stack([
        Text(l.newMeals),
        Text(source),
        for (final i in [0, 1]) ...[
          heading(names[i + 5]),
          Text(l.lead),
          choices(
            ['0', '5', '10', '15', '30', '60'],
            [0, 5, 10, 15, 30, 60].indexOf(leads[i]),
            (v) => update(() => leads[i] = [0, 5, 10, 15, 30, 60][v]),
          ),
        ],
        toggle(l.alerts, alerts, (v) => update(() => alerts = v)),
        btn(l.preview, () async {
          final summary = [
            stamp(snapshot),
            for (final i in [0, 1])
              '${names[i + 5]} · −${leads[i]} ${l.mins} · ${time(relative(agenda.prayer(anchors[i + 5], snapshot), -leads[i]))}',
            '${l.alerts} · ${alerts ? l.on : l.off}',
          ];
          if (await confirm(l.save, summary.join('\n')) && c.mounted)
            Navigator.pop(c, true);
        }),
      ]),
    );
    if (result == true && mounted)
      await save((x) {
        x['mealLead'] = {'Suhoor': leads[0], 'Iftar': leads[1]};
        x['mealAlerts'] = alerts;
      });
  }

  String? mealSummary() {
    if (d['age'] != 'adult' ||
        d['kid'] != null ||
        paused ||
        d['ramadan'] != true)
      return null;
    final pre = agenda.prayer('Suhoor', day),
        post = agenda.prayer('Iftar', day);
    if (pre == null || post == null || !pre.isBefore(post)) return null;
    return [
      place,
      stamp(day),
      '${l.suhoor} · ${time(pre)}',
      '${l.iftar} · ${time(post)}',
      source,
    ].join('\n');
  }

  Future<void> shareMeals() async {
    final text = mealSummary();
    if (text == null ||
        !await confirm(l.shareMeals, text) ||
        !mounted ||
        text != mealSummary())
      return;
    try {
      await native.invokeMethod('shareMeals', text);
    } catch (_) {
      if (mounted) msg(l.unavailable);
    }
  }

  String localDateLabel(DateTime date, {int? offset}) {
    final h = hijri(
      date.add(Duration(days: offset ?? agenda.dateAdjustment(date))),
    );
    final digits = NumberFormat('0', lang);
    return '${digits.format(h.$3)} / ${digits.format(h.$2)} / ${digits.format(h.$1)}';
  }

  Future<void> editRevision() async {
    final current = day;
    final rev = life.revision;
    final key = agenda.monthKey(current);
    final Data? old = d['dateRevisions']?[key];
    String authority = old?['name'] ?? '';
    DateTime published = old == null ? today : date(old['published']);
    int offset = agenda.dateAdjustment(current);
    final choice = await dialog<bool>(
      l.localDates,
      (c, update) => stack([
        heading('${d['city']} · ${DateFormat.yMMMM(lang).format(current)}'),
        Text(l.privateDates),
        TextFormField(
          initialValue: authority,
          maxLength: 90,
          decoration: InputDecoration(labelText: l.authorityName),
          onChanged: (v) => update(() => authority = v.trim()),
        ),
        link(l.revisionDate, Icons.calendar_today, () async {
          final chosen = await pick(published);
          if (chosen == null || !c.mounted) return;
          if (chosen.isAfter(today)) {
            msg(l.invalid);
            return;
          }
          update(() => published = chosen);
        }, stamp(published)),
        choices(
          ['−2', '−1', '0', '+1', '+2'],
          offset + 2,
          (i) => update(() => offset = i - 2),
        ),
        if (authority.isNotEmpty)
          btn(l.preview, () async {
            final diff = [
              if (old != null) "${old['name']} · ${old['published']}",
              '$authority · ${stamp(published)}',
              stamp(current),
              '${localDateLabel(current)} → ${localDateLabel(current, offset: offset)}',
              l.privateDates,
            ];
            if (await confirm(l.save, diff.join('\n')) && c.mounted)
              Navigator.pop(c, true);
          }),
        if (old != null)
          TextButton(
            onPressed: () async {
              if (await confirm(
                    l.remove,
                    '${old['name']} · ${stamp(current)}\n${localDateLabel(current)} → ${localDateLabel(current, offset: d['adjust'] ?? 0)}',
                  ) &&
                  c.mounted)
                Navigator.pop(c, false);
            },
            child: Text(l.remove),
          ),
      ]),
    );
    if (choice == null || !mounted) return;
    await save((x) {
      validateRevision(rev, life.revision);
      final Data revisions = x['dateRevisions'] ??= <String, dynamic>{};
      if (choice) {
        revisions[key] = {
          'name': authority,
          'published': iso(published),
          'offset': offset,
          'revision': (old?['revision'] ?? 0) + 1,
        };
      } else {
        revisions.remove(key);
      }
    }, l.localDates);
  }

  List<Widget> calendar(bool ramadan) {
    final Data? note = d['dateRevisions']?[agenda.monthKey(day)];
    return [
      bar(),
      panel([
        heading('${l.calendar} · ${localDateLabel(day)}'),
        Text(l.estimate),
        Text(place),
        if (d['city'] != null)
          link(
            l.localDates,
            Icons.edit_calendar_outlined,
            editRevision,
            note == null
                ? null
                : "${note['name']} · ${note['published']} · v${note['revision']}",
          ),
        if (note != null) Text(l.privateDates),
        if (note == null)
          choices(['−2', '−1', '0', '+1', '+2'], (d['adjust'] ?? 0) + 2, (
            i,
          ) async {
            final v = hijri(day.add(Duration(days: i - 2)));
            if (await confirm(
              l.preview,
              '${v.$3} / ${v.$2} / ${v.$1} AH · ${l.estimate}',
            ))
              await save((x) => x['adjust'] = i - 2);
          }),
      ], 1),
      panel([
        heading(l.calendar),
        for (final e in upcomingIslamicDays(
          day,
          adjust: agenda.dateAdjustment(day),
        ))
          link(
            e.$1,
            Icons.nightlight_outlined,
            () {},
            '${stamp(e.$2)} · ${e.$3} · ${l.estimate}',
          ),
      ]),
      if (ramadan) ...[
        toggle(
          l.ramadan,
          d['ramadan'] == true,
          (v) => save((x) => x['ramadan'] = v),
        ),
        if (d['ramadan'] == true) ...[
          Text(source),
          link(l.mealSetup, Icons.tune, mealSettings),
          if (mealSummary() != null)
            link(l.shareMeals, Icons.share_outlined, shareMeals),
          // Suhoor/Iftar are the deciding numbers of this screen: large
          // tabular time first, equal outlined Add actions (no competing
          // filled primaries), Lists demoted to a quiet link row.
          for (int i = 5; i < 7; i++)
            panel([
              Text(
                names[i],
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
              Text(
                time(agenda.prayer(anchors[i], day)),
                style: const TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w800,
                  height: 1.15,
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
              if (agenda.prayer(anchors[i], day) == null)
                Text(l.missing)
              else
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(48, 48),
                  ),
                  onPressed: () => editor(meal: i),
                  icon: const Icon(Icons.add_rounded),
                  label: Text(l.add),
                ),
            ]),
          if (d['table'] == null && d['city'] != null) btn(l.load, importTable),
          link(l.lists, Icons.checklist, () => go('/plan/lists')),
        ],
      ],
    ];
  }

  List<Widget> tasbih() {
    final digits = NumberFormat.decimalPattern(lang);
    final raw = d['tasbih'] as Data?;
    final count = (raw?['count'] as int?) ?? 0;
    final target = (raw?['target'] as int?) ?? 33;
    final haptic = (raw?['haptic'] as bool?) ?? true;
    final phrase = (raw?['phrase'] as String?) ?? '';
    const targets = [0, 33, 99, 100];
    const phrases = ['SubhanAllah', 'Alhamdulillah', 'Allahu Akbar'];
    final targetIndex = targets.indexOf(target);
    Future<void> updateTasbih(
      int nextCount, {
      int? nextTarget,
      bool? nextHaptic,
      String? nextPhrase,
    }) => save(
      (x) {
        final t = Map<String, dynamic>.from((x['tasbih'] as Map?) ?? {});
        t['count'] = nextCount;
        t['target'] = nextTarget ?? target;
        t['haptic'] = nextHaptic ?? haptic;
        t['phrase'] = nextPhrase ?? phrase;
        x['tasbih'] = t;
      },
      null,
      false,
    );

    Future<void> increment() async {
      tasbihUndo.add(count);
      if (tasbihUndo.length > 50) tasbihUndo.removeAt(0);
      final next = count + 1;
      if (haptic && d['motion'] != true) {
        if (target > 0 && next == target) {
          HapticFeedback.mediumImpact();
        } else {
          HapticFeedback.lightImpact();
        }
      }
      await updateTasbih(next);
    }

    return [
      // Tap anywhere on the counter panel counts; Undo/Reset buttons
      // inside still win their own taps.
      GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: increment,
        child: panel([
          if (phrase.isNotEmpty)
            Center(
              child: Text(
                phrase,
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
          Center(
            child: Semantics(
              button: true,
              liveRegion: true,
              onTap: increment,
              label: '${l.tasbihCount}: ${digits.format(count)}',
              child: ExcludeSemantics(
                child: InkWell(
                  borderRadius: BorderRadius.circular(80),
                  onTap: increment,
                  child: Container(
                    width: MediaQuery.textScalerOf(context).scale(14) > 18
                        ? double.infinity
                        : 210,
                    constraints: const BoxConstraints(minHeight: 210),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 36,
                    ),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(80),
                      border: Border.all(
                        color: Theme.of(context).colorScheme.primary,
                        width: 3,
                      ),
                    ),
                    alignment: Alignment.center,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          digits.format(count),
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 48,
                            fontWeight: FontWeight.w800,
                            fontFeatures: [FontFeature.tabularFigures()],
                          ),
                        ),
                        if (target > 0)
                          Text(
                            '${digits.format(count)} / ${digits.format(target)}${count >= target ? ' (×${digits.format(count ~/ target)})' : ''}',
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontFeatures: [FontFeature.tabularFigures()],
                            ),
                          ),
                        const SizedBox(height: 8),
                        Text(l.tasbihCount, textAlign: TextAlign.center),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          if (target > 0)
            LinearProgressIndicator(value: (count / target).clamp(0.0, 1.0)),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: tasbihUndo.isEmpty
                      ? null
                      : () async {
                          final prev = tasbihUndo.removeLast();
                          await updateTasbih(prev);
                        },
                  icon: const Icon(Icons.undo),
                  label: Text(l.undo),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: count == 0
                      ? null
                      : () async {
                          if (!await confirm(l.reset, l.resetConfirm)) return;
                          tasbihUndo.add(count);
                          await updateTasbih(0);
                        },
                  icon: const Icon(Icons.refresh),
                  label: Text(l.reset),
                ),
              ),
            ],
          ),
        ]),
      ),
      panel([
        heading(l.target),
        choices(
          [
            l.noTarget,
            digits.format(33),
            digits.format(99),
            digits.format(100),
          ],
          targetIndex,
          (i) => updateTasbih(count, nextTarget: targets[i]),
        ),
        link(
          l.customTarget,
          Icons.edit_outlined,
          () async {
            final v = await input(l.customTarget, target > 0 ? '$target' : '');
            if (v == null || !mounted) return;
            final parsed = int.tryParse(v);
            if (parsed == null || parsed < 1 || parsed > 9999) {
              msg(l.invalid);
              return;
            }
            await updateTasbih(count, nextTarget: parsed);
          },
          target > 0 && targetIndex < 0 ? digits.format(target) : null,
        ),
        heading(l.phrase),
        choices(
          phrases,
          phrases.indexOf(phrase),
          (i) => updateTasbih(
            count,
            nextPhrase: phrase == phrases[i] ? '' : phrases[i],
          ),
        ),
        link(
          l.phrase,
          Icons.edit_note,
          () async {
            final v = await input(l.phrase, phrase);
            if (v != null && mounted) await updateTasbih(count, nextPhrase: v);
          },
          phrase.isNotEmpty && !phrases.contains(phrase) ? phrase : null,
        ),
        toggle(l.haptics, haptic, (v) => updateTasbih(count, nextHaptic: v)),
      ]),
    ];
  }
}
