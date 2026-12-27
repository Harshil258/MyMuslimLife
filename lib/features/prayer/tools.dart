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
        if (cities.containsKey(city)) {
          final methodId =
              (x['calcMethod'] as String?) ?? defaultMethodForCity(city);
          x['calcMethod'] = methodId;
          x['table'] = buildEstimatedTable(
            city: city,
            startDay: today.subtract(const Duration(days: 1)),
            methodId: methodId,
            hanafi: x['hanafi'] == true,
          );
        }
      }, city);
    }
    if (sheet != null && sheet.mounted) Navigator.pop(sheet);
  }

  Widget location([BuildContext? sheet]) => panel([
    heading(l.city),
    Text(place),
    if (d['stage'] == 8 && d['city'] != null)
      if (d['trip'] == null)
        link(l.trip, LifeIconId.flightTakeoff, tripSetup)
      else
        link(l.backHome, LifeIconId.flightLand, endTrip, tripLine),
    if (d['age'] == 'adult')
      link(l.nearby, LifeIconId.myLocation, () async {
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
    link(l.city, LifeIconId.search, () async {
      var query = '';
      final selected = await dialog<String>(l.city, (c, update) {
        final matches = cities.keys
            .where((city) => city.toLowerCase().contains(query))
            .toList();
        return stack([
          LifeField(
            autofocus: true,
            label: l.city,
            prefixIcon: LifeIconId.search,
            onChanged: (v) => update(() => query = v.trim().toLowerCase()),
          ),
          if (matches.isEmpty) Text(l.noResults),
          for (final city in matches)
            link(
              city,
              LifeIconId.locationCity,
              () => Navigator.pop(c, city),
              cities[city]!.$1,
            ),
        ]);
      });
      if (selected != null && mounted) await changeCity(selected, sheet);
    }),
    choices(
      cities.keys.toList(),
      cities.keys.toList().indexOf(d['city'] ?? ''),
      (i) => changeCity(cities.keys.elementAt(i), sheet),
    ),
    if (d['table'] == null)
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          LifeIcon(
            LifeIconId.info,
            color: LifeTheme.of(context).palette.secondary,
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
        LifeIconId.notificationsActive,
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
  List<(String, LifeIconId, String)> get toolItems => [
    (l.qibla, LifeIconId.explore, '/tools/qibla'),
    (l.calendar, LifeIconId.calendarToday, '/tools/hijri'),
    (l.ramadan, LifeIconId.darkMode, '/tools/ramadan'),
    (l.focus, LifeIconId.timer, '/plan/focus'),
    (l.lists, LifeIconId.checklist, '/plan/lists'),
    (l.tasbih, LifeIconId.touchApp, '/tools/tasbih'),
    (l.mySpace, LifeIconId.spa, '/space'),
  ];
  bool pinned(int i) => i == 3 || i == 4
      ? !d['hidden'].contains(i - 1)
      : (d['pins'] as List? ?? []).contains(i);
  List<Widget> tools() => [
    LifeButton(
      label: 'Search & Quick Capture',
      kind: LifeButtonKind.secondary,
      icon: LifeIconId.search,
      onPressed: () => go('/search'),
    ),
    Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionLabel('Worship'),
        ReadingPanel(
          child: Column(
            children: [
              LifeRow(
                contentPadding: EdgeInsets.zero,
                leading: ArchIcon(
                  LifeIconId.mosque,
                  background: tone(1),
                  color: dark ? cream : shortcutInks[1],
                ),
                title: Text(
                  l.prayer,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: Text(
                  source,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: LifeTheme.of(context).text.bodySmall,
                ),
                trailing: LifeIcon(
                  LifeIconId.chevronRight,
                  size: 20,
                  color: colors.onSurfaceVariant,
                ),
                onTap: () => go('/tools/prayer'),
              ),
              const LifeDivider(height: AppSpace.md),
              LifeRow(
                contentPadding: EdgeInsets.zero,
                leading: ArchIcon(
                  LifeIconId.healthAndSafety,
                  background: tone(1),
                  color: dark ? cream : shortcutInks[1],
                ),
                title: Text(
                  l.adhanCheck,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: Text(
                  '${channelLabels[d['channel'] ?? 0]} · ${paused ? l.quiet : l.on}',
                  style: LifeTheme.of(context).text.bodySmall,
                ),
                trailing: LifeIcon(
                  LifeIconId.chevronRight,
                  size: 20,
                  color: colors.onSurfaceVariant,
                ),
                onTap: () => go('/tools/reliability'),
              ),
            ],
          ),
        ),
      ],
    ),
    const SizedBox(height: AppSpace.xs),
    Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionLabel("Qur'an & Study"),
        ReadingPanel(
          tone: tone(0),
          child: Column(
            children: [
              LifeRow(
                contentPadding: EdgeInsets.zero,
                leading: ArchIcon(
                  LifeIconId.menuBook,
                  background: colors.surface,
                  color: colors.primary,
                ),
                title: const Text(
                  "Qur'an (Offline)",
                  style: TextStyle(fontWeight: FontWeight.w800),
                ),
                subtitle: Text(
                  d['quranLastRead'] != null
                      ? "Continue · ${d['quranLastRead']['name']} (${d['quranLastRead']['surah']}:${d['quranLastRead']['ayah']})"
                      : '114 Surahs · Arabic, EN, UR, HI, BN',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: LifeTheme.of(context).text.bodySmall,
                ),
                trailing: LifeIcon(
                  LifeIconId.chevronRight,
                  size: 20,
                  color: colors.onSurfaceVariant,
                ),
                onTap: () => go('/tools/quran'),
              ),
              const LifeDivider(height: AppSpace.md),
              LifeRow(
                contentPadding: EdgeInsets.zero,
                leading: ArchIcon(
                  LifeIconId.wbTwilight,
                  background: colors.surface,
                  color: colors.secondary,
                ),
                title: const Text(
                  'Adhkar & Duas',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: Text(
                  'Hisn al-Muslim · 14 offline chapters',
                  style: LifeTheme.of(context).text.bodySmall,
                ),
                trailing: LifeIcon(
                  LifeIconId.chevronRight,
                  size: 20,
                  color: colors.onSurfaceVariant,
                ),
                onTap: () => go('/tools/adhkar'),
              ),
              const LifeDivider(height: AppSpace.md),
              LifeRow(
                contentPadding: EdgeInsets.zero,
                leading: ArchIcon(
                  LifeIconId.history,
                  background: colors.surface,
                  color: colors.primary,
                ),
                title: const Text(
                  'Hifz revision',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: Text(
                  'Sabaq · Sabqi · Manzil tracker',
                  style: LifeTheme.of(context).text.bodySmall,
                ),
                trailing: LifeIcon(
                  LifeIconId.chevronRight,
                  size: 20,
                  color: colors.onSurfaceVariant,
                ),
                onTap: () => go('/tools/hifz'),
              ),
            ],
          ),
        ),
      ],
    ),
    const SizedBox(height: AppSpace.xs),
    Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionLabel('Daily tools'),
        stack([
          for (final (groupIndex, group) in [
            toolItems.take(3),
            toolItems.skip(3).take(3),
            toolItems.skip(6),
          ].indexed)
            ReadingPanel(
              child: Column(
                children: [
                  for (final (i, item) in group.indexed) ...[
                    if (i > 0) const LifeDivider(height: AppSpace.md),
                    LifeRow(
                      contentPadding: EdgeInsets.zero,
                      leading: ArchIcon(
                        item.$2,
                        background: tone(groupIndex),
                        color: dark ? cream : shortcutInks[groupIndex],
                      ),
                      title: Text(
                        item.$1,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      trailing: LifeIcon(
                        LifeIconId.chevronRight,
                        size: 20,
                        color: colors.onSurfaceVariant,
                      ),
                      onTap: () => go(item.$3),
                    ),
                  ],
                  if (groupIndex == 2) ...[
                    const LifeDivider(height: AppSpace.md),
                    LifeRow(
                      contentPadding: EdgeInsets.zero,
                      leading: ArchIcon(
                        LifeIconId.listAlt,
                        background: tone(1),
                        color: dark ? cream : shortcutInks[1],
                      ),
                      title: Text(
                        l.zakat,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      trailing: LifeIcon(
                        LifeIconId.chevronRight,
                        size: 20,
                        color: colors.onSurfaceVariant,
                      ),
                      onTap: () => go('/tools/zakat'),
                    ),
                    const LifeDivider(height: AppSpace.md),
                    LifeRow(
                      contentPadding: EdgeInsets.zero,
                      leading: ArchIcon(
                        LifeIconId.groups,
                        background: tone(2),
                        color: dark ? cream : shortcutInks[2],
                      ),
                      title: Text(
                        l.circle,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      subtitle: Text(
                        'Family lists & child mode',
                        style: LifeTheme.of(context).text.bodySmall,
                      ),
                      trailing: LifeIcon(
                        LifeIconId.chevronRight,
                        size: 20,
                        color: colors.onSurfaceVariant,
                      ),
                      onTap: () => go('/circle'),
                    ),
                  ],
                ],
              ),
            ),
        ], gap: AppSpace.md),
      ],
    ),
    _WeeklyReveal(
      title: l.pinTools,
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
  Widget sleepLink({DateTime? selectedDay}) {
    final instant = now;
    final date = selectedDay ?? today;
    var target = agenda.prayer('Fajr', date);
    if (selectedDay == null && target != null && !target.isAfter(instant)) {
      target = agenda.prayer('Fajr', date.add(const Duration(days: 1)));
    }
    final fajr = target;
    if (fajr == null || !fajr.isAfter(instant)) {
      return link(
        l.checkTable,
        LifeIconId.calendarToday,
        () => go('/tools/prayer'),
        l.missing,
      );
    }
    return link(l.bedtimePlan, LifeIconId.bedtime, () async {
      final prefs = Map<String, dynamic>.from(
        (d['bedtimePrefs'] as Map?) ?? const {},
      );
      var hours = (prefs['hours'] as int?) ?? 8;
      var wakeBefore = (prefs['wakeBefore'] as int?) ?? 0;
      var weekendVariant = (prefs['weekendVariant'] as bool?) ?? false;
      var escalating = (prefs['escalating'] as bool?) ?? true;
      var cueEnabled = (prefs['cueEnabled'] as bool?) ?? false;
      final isWeekend =
          fajr.weekday == DateTime.saturday || fajr.weekday == DateTime.sunday;
      final numbers = NumberFormat.decimalPattern(lang);
      final saved = await dialog<bool>(l.bedtimePlan, (c, update) {
        // Subtract elapsed time, not wall hours, across DST transitions.
        final plan = computeBedtimeFromFajr(
          fajr: fajr,
          sleepHours: hours,
          wakeBeforeFajrMinutes: wakeBefore,
          weekendExtraHour: weekendVariant && isWeekend,
        );
        final bed = plan.bedtime;
        final wind = plan.windDown;
        final fajrAlertOn = d['alerts'].contains('Fajr');
        return stack([
          Semantics(
            liveRegion: true,
            child: ReadingPanel(
              inset: AppSpace.md,
              tone: tone(0),
              child: stack([
                Row(
                  children: [
                    Expanded(child: Text(l.bedtime)),
                    const Rosette(size: 20),
                  ],
                ),
                Text(
                  time(bed),
                  style: const TextStyle(
                    fontSize: AppType.headline,
                    fontWeight: FontWeight.w800,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                ),
                Text(stamp(bed)),
              ], gap: AppSpace.sm),
            ),
          ),
          if (!bed.isAfter(now)) Text(l.pastBedtime),
          heading(l.sleepDuration),
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: AppSpace.sm,
            children: [
              LifeIconButton(
                kind: LifeIconButtonKind.outlined,
                tooltip: '${l.sleepDuration} −${numbers.format(1)}',
                onPressed: hours > 1 ? () => update(() => hours--) : null,
                icon: LifeIconId.remove,
              ),
              Text(
                numbers.format(hours),
                style: const TextStyle(
                  fontSize: AppType.heading,
                  fontWeight: FontWeight.w800,
                ),
              ),
              LifeIconButton(
                kind: LifeIconButtonKind.outlined,
                tooltip: '${l.sleepDuration} +${numbers.format(1)}',
                onPressed: hours < 12 ? () => update(() => hours++) : null,
                icon: LifeIconId.add,
              ),
            ],
          ),
          Text('Wake before Fajr (${wakeBefore}m)'),
          choices(
            const ['0m', '15m', '30m', '45m'],
            const [0, 15, 30, 45].indexOf(wakeBefore),
            (i) => update(() => wakeBefore = const [0, 15, 30, 45][i]),
          ),
          toggle(
            isWeekend
                ? 'Weekend +1h sleep (active today)'
                : 'Weekend +1h sleep (Sat/Sun)',
            weekendVariant,
            (v) => update(() => weekendVariant = v),
          ),
          toggle(
            'Escalating Fajr wake alarm (vibrates + sound)',
            escalating,
            (v) => update(() => escalating = v),
          ),
          toggle(
            'Save wind-down bedtime cue (user-set only)',
            cueEnabled,
            (v) => update(() => cueEnabled = v),
          ),
          for (final (label, at) in [
            (l.windDown, wind),
            ('Wake goal', plan.wakeGoal),
            (l.fajr, fajr),
          ])
            stack([
              Text(
                '$label · ${time(at)}',
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              Text(stamp(at)),
            ], gap: AppSpace.xs),
          Text('$place · $source'),
          Text(
            cueEnabled || fajrAlertOn
                ? 'Alarm check: ${fajrAlertOn ? 'Fajr alert active in Reminders' : 'Fajr alert is OFF — enable it in Prayer times to schedule an alarm'}'
                : l.planOnly,
            style: textStyles.bodySmall,
          ),
          btn(l.save, () => Navigator.pop(c, true)),
        ]);
      }, closeLabel: l.cancel);
      if (saved == true && mounted) {
        if (cueEnabled && !await permission()) return;
        await save((x) {
          x['bedtimePrefs'] = {
            'hours': hours,
            'wakeBefore': wakeBefore,
            'weekendVariant': weekendVariant,
            'escalating': escalating,
            'cueEnabled': cueEnabled,
          };
          x['bedtimeMinutes'] = planMinutesFromFajr(
            fajr: fajr,
            sleepHours: hours,
            wakeBefore: wakeBefore,
            weekendExtra: weekendVariant && isWeekend,
          );
          if (cueEnabled) {
            final plan = Map<String, dynamic>.from(
              (x['notifyPlan'] as Map?) ?? notifyPreset(x['notifyPreset'] ?? 1),
            );
            plan['bedtimeFajrPrep'] = true;
            x['notifyPlan'] = plan;
          }
        }, l.bedtimePlan);
      }
    });
  }

  Widget hero({bool cover = false}) {
    String? next;
    String? current;
    DateTime? when;
    for (final date in [today, today.add(const Duration(days: 1))]) {
      if (agenda.prayer('Fajr', date) == null) break;
      for (final (i, p) in prayers.indexed) {
        final t = agenda.prayer(p, date);
        if (t != null && t.isAfter(now)) {
          when = t;
          next = names[i];
          if (i == 0) {
            current = names[4]; // before Fajr -> Isha window
          } else if (i == 1) {
            final sr = agenda.prayer('Sunrise', date);
            if (sr == null || now.isBefore(sr)) {
              current = names[0]; // Fajr active before Sunrise
            }
          } else {
            current = names[i - 1];
          }
          break;
        }
      }
      if (next != null) break;
    }
    final target = when;
    return Landscape(
      cover: cover,
      setup: target == null,
      onTap: () => go(
        target != null && civil(target) != today
            ? '/tools/prayer?date=${iso(target)}'
            : '/tools/prayer',
      ),
      footer: DefaultTextStyle.merge(
        style: const TextStyle(
          color: cream,
          fontWeight: FontWeight.w600,
          fontSize: AppType.bodySmall,
        ),
        child: Row(
          children: [
            const LifeIcon(LifeIconId.locationOn, color: goldOnDark, size: 18),
            const SizedBox(width: AppSpace.sm),
            Expanded(
              child: Text(
                target == null && d['city'] != null
                    ? "${d['city']}  ·  ${d['table'] == null ? l.load : l.checkTable}"
                    : "${d['city'] ?? agenda.zone.name}  ·  $source",
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textDirection: Directionality.of(context) == TextDirection.rtl
                    ? TextDirection.ltr
                    : null,
                textAlign: Directionality.of(context) == TextDirection.rtl
                    ? TextAlign.right
                    : null,
                style: const TextStyle(
                  color: creamSoft,
                  fontSize: AppType.label,
                ),
              ),
            ),
            const LifeIcon(LifeIconId.chevronRight, color: cream),
          ],
        ),
      ),
      child: DefaultTextStyle.merge(
        style: const TextStyle(
          color: cream,
          fontSize: AppType.bodySmall,
          fontWeight: FontWeight.w600,
          height: 1.35,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              next == null ? l.prayer : '${l.upcoming} · $next',
              style: const TextStyle(
                color: goldOnDark,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: AppSpace.sm),
            if (target == null) ...[
              Text(
                d['city'] == null ? l.city : l.noUpcoming,
                style: LifeTheme.of(
                  context,
                ).text.headlineSmall.copyWith(color: cream),
              ),
            ] else ...[
              Text(
                time(target),
                style: TextStyle(
                  fontFamily: noTracking(lang) ? null : "Editorial",
                  fontSize: MediaQuery.sizeOf(context).width < 365 ? 36 : 42,
                  height: 1.12,
                  fontWeight: noTracking(lang)
                      ? FontWeight.w800
                      : FontWeight.w400,
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
              const SizedBox(height: AppSpace.sm),
              if (civil(target) != today) Text(stamp(target)),
              const SizedBox(height: AppSpace.sm),
              ValueListenableBuilder<int>(
                valueListenable: tick,
                builder: (_, _, _) {
                  final remaining = target.difference(now);
                  return ExcludeSemantics(
                    child: Wrap(
                      spacing: AppSpace.sm,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const LifeIcon(
                              LifeIconId.schedule,
                              color: goldOnDark,
                              size: 16,
                            ),
                            const SizedBox(width: AppSpace.xs),
                            Text(
                              (remaining.isNegative ? Duration.zero : remaining)
                                  .toString()
                                  .split('.')
                                  .first,
                              textDirection: TextDirection.ltr,
                              style: const TextStyle(
                                fontFeatures: [FontFeature.tabularFigures()],
                              ),
                            ),
                          ],
                        ),
                        if (current != null)
                          Text(
                            '· ${l.nowWindow}: $current',
                            style: const TextStyle(
                              color: creamSoft,
                              fontSize: AppType.label,
                            ),
                          ),
                      ],
                    ),
                  );
                },
              ),
            ],
          ],
        ),
      ),
    );
  }

  Future<void> online() async {
    final String city = d['city'];
    final date = day;
    bool hanafi = d['hanafi'] == true;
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
          if (data == null) return const LifeProgress(value: 0.4);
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
            const LifeDivider(),
            Text('AlAdhan API v1 · ${data.method}'),
            Text('${l.asr} · ${hanafi ? l.hanafi : l.standardAsr}'),
          ]);
        },
      ),
    );
  }

  Widget prayerGuide() => link(l.prayerGuide, LifeIconId.menuBook, () {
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

  Widget prayerLine(String name, DateTime? value) => Wrap(
    alignment: WrapAlignment.spaceBetween,
    crossAxisAlignment: WrapCrossAlignment.center,
    spacing: AppSpace.sm,
    children: [
      Text(
        name,
        style: const TextStyle(
          fontSize: AppType.body,
          fontWeight: FontWeight.w700,
        ),
      ),
      Text(
        time(value),
        style: TextStyle(
          fontSize: value == null ? AppType.body : AppType.heading,
          fontWeight: value == null ? FontWeight.w500 : FontWeight.w800,
          color: value == null
              ? LifeTheme.of(context).palette.onSurfaceVariant
              : null,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
    ],
  );

  List<Widget> timetable() => [
    choices(
      [l.daily, l.monthly],
      calendarView == 2 ? 1 : 0,
      (i) => switchCalendar(i == 1 ? 2 : 0),
    ),
    if (calendarView == 2)
      prayerMonth()
    else ...[
      bar(),
      if (agenda.prayer('Fajr', day)?.isAfter(now) == true)
        sleepLink(selectedDay: day)
      else if (day == today &&
          agenda.prayer('Fajr', today) != null &&
          agenda
                  .prayer('Fajr', today.add(const Duration(days: 1)))
                  ?.isAfter(now) ==
              true)
        sleepLink(),
      // Release has no network lookup by design (privacy): say so plainly
      // and give the manual setup path instead of a bare "Unavailable".
      if (d['table'] == null)
        panel([
          Center(
            child: LifeAvatar(
              radius: 24,
              backgroundColor: tone(1),
              child: LifeIcon(LifeIconId.wbTwilight, color: colors.secondary),
            ),
          ),
          Center(child: heading(l.prayer)),
          Text(l.missing, textAlign: TextAlign.center),
          Text(l.local, textAlign: TextAlign.center),
          if (d['city'] == null)
            Text(
              l.city,
              textAlign: TextAlign.center,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          if (d['city'] != null) ...[
            btn(l.load, importTable),
            LifeButton(
              label: 'Calculate locally (estimate)',
              kind: LifeButtonKind.secondary,
              icon: LifeIconId.schedule,
              onPressed: calculateLocalEstimate,
            ),
          ],
        ]),
      if (kDebugMode &&
          d['city'] != null &&
          d['age'] == 'adult' &&
          d['kid'] == null)
        link(l.onlineTimes, LifeIconId.publicGlobe, online),
      panel([
        heading(place),
        Text(source),
        for (final (i, p) in prayers.indexed) ...[
          LifePressable(
            borderRadius: BorderRadius.circular(AppRadius.sm),
            onTap: () => prayerDetails(i, day),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Row(
                  children: [
                    Expanded(
                      child: prayerLine(names[i], agenda.prayer(p, day)),
                    ),
                    const SizedBox(width: AppSpace.sm),
                    LifeIcon(
                      LifeIconId.chevronRight,
                      color: colors.onSurfaceVariant,
                    ),
                  ],
                ),
              ),
            ),
          ),
          Builder(
            builder: (_) {
              final plan = computeLeaveByForPrayer(agenda, d, p, day);
              if (plan == null) return const SizedBox.shrink();
              final label = plan.isUserMasjid ? 'Your masjid' : l.mosque;
              return Padding(
                padding: const EdgeInsets.only(bottom: AppSpace.xs),
                child: Text(
                  '$label · ${time(plan.jamaat)}  ·  Leave by ${time(plan.leaveBy)}',
                  style: TextStyle(
                    fontSize: AppType.bodySmall,
                    fontWeight: FontWeight.w600,
                    color: colors.primary,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              );
            },
          ),
          if (i < prayers.length - 1) const LifeDivider(),
        ],
        const LifeDivider(),
        if (d['table'] != null)
          prayerLine(l.sunrise, agenda.prayer('Sunrise', day)),
      ]),
      myMasjidPanel(),
    ],
    prayerGuide(),
    location(),
    // With a table loaded, replacing it is secondary; without one the
    // setup panel above already carries the single filled primary.
    if (d['city'] != null && d['table'] != null) ...[
      LifeButton(
        label: l.load,
        kind: LifeButtonKind.secondary,
        onPressed: importTable,
      ),
      LifeButton(
        label: 'Calculate locally (estimate)',
        kind: LifeButtonKind.text,
        icon: LifeIconId.schedule,
        onPressed: calculateLocalEstimate,
      ),
    ],
    if (d['table'] != null) ...[
      const SizedBox(height: 8),
      LifeButton(
        label: l.resetTable,
        kind: LifeButtonKind.text,
        destructive: true,
        icon: LifeIconId.removeCircle,
        onPressed: clearTable,
      ),
    ],
    notifications(),
  ];
  Widget myMasjidPanel() {
    final cfg = MasjidConfig.fromState(d);
    final digits = NumberFormat.decimalPattern(lang);
    return panel([
      Row(
        children: [
          Expanded(
            child: heading(
              cfg.name.isEmpty ? 'Your masjid · Manual jamaat' : cfg.name,
            ),
          ),
          Text(
            cfg.hasAnyJamaat ? 'Your masjid' : 'Not set',
            style: TextStyle(
              fontSize: AppType.label,
              fontWeight: FontWeight.w700,
              color: cfg.hasAnyJamaat
                  ? colors.primary
                  : colors.onSurfaceVariant,
            ),
          ),
        ],
      ),
      if (cfg.updatedAtIso != null)
        Text(
          'Updated ${cfg.updatedAtIso} · Commute ${digits.format(cfg.commuteMinutes)}m · Prep ${digits.format(cfg.prepMinutes)}m',
          style: textStyles.bodySmall,
        )
      else
        Text(
          'Enter local masjid congregation times separately from calculated starts to see Leave-by reminders.',
          style: textStyles.bodySmall,
        ),
      if (cfg.jumuahMinutes.isNotEmpty) ...[
        Text('Friday Jumu’ah congregations', style: textStyles.titleMedium),
        choices(
          [for (final m in cfg.jumuahMinutes) formatMinutes24(m)],
          cfg.selectedJumuahIndex,
          (idx) => save((x) {
            final cur = MasjidConfig.fromState(x);
            x['masjid'] = MasjidConfig(
              name: cur.name,
              jamaatMinutes: cur.jamaatMinutes,
              jumuahMinutes: cur.jumuahMinutes,
              selectedJumuahIndex: idx,
              commuteMinutes: cur.commuteMinutes,
              prepMinutes: cur.prepMinutes,
              updatedAtIso: cur.updatedAtIso,
            ).toMap();
          }),
        ),
      ],
      LifeButton(
        label: 'Edit My Masjid & Leave-by',
        kind: LifeButtonKind.secondary,
        icon: LifeIconId.mosque,
        onPressed: editMyMasjid,
      ),
      LifeButton(
        label: 'Import jamaat text (review first)',
        kind: LifeButtonKind.text,
        icon: LifeIconId.checklist,
        onPressed: importJamaatDraftDialog,
      ),
      if (tableMatchesSelectedCity(d))
        LifeButton(
          label: 'Share Leave-by & Calm card',
          kind: LifeButtonKind.text,
          icon: LifeIconId.share,
          onPressed: () {
            final card = buildLeaveByCard(agenda, d, life.clock());
            if (card == null) {
              msg(l.missing);
              return;
            }
            shareOfflineCard(card);
          },
        ),
    ]);
  }

  Future<void> editMyMasjid() async {
    final existing = MasjidConfig.fromState(d);
    final nameCtrl = TextEditingController(text: existing.name);
    final jamaatCtrls = <String, TextEditingController>{
      for (final p in prayers)
        p: TextEditingController(
          text: existing.jamaatMinutes[p] == null
              ? ''
              : formatMinutes24(existing.jamaatMinutes[p]!),
        ),
    };
    final jumuahCtrl = TextEditingController(
      text: existing.jumuahMinutes.map(formatMinutes24).join(', '),
    );
    var commute = existing.commuteMinutes;
    var prep = existing.prepMinutes;
    final ok = await dialog<bool>(
      'My Masjid & Leave-by',
      (c, update) => stack([
        LifeField(label: 'Masjid name (optional)', controller: nameCtrl),
        for (final (i, p) in prayers.indexed)
          LifeField(
            label: '${names[i]} jamaat (HH:MM, empty = none)',
            controller: jamaatCtrls[p],
          ),
        LifeField(
          label: 'Friday Jumu’ah times (comma HH:MM, e.g. 13:15, 14:00)',
          controller: jumuahCtrl,
        ),
        Text('Commute: $commute ${l.mins} · Prep: $prep ${l.mins}'),
        choices(
          ['5m', '10m', '15m', '20m', '30m'],
          [5, 10, 15, 20, 30].indexOf(commute),
          (idx) => update(() => commute = [5, 10, 15, 20, 30][idx]),
        ),
        choices(
          ['Prep 5m', 'Prep 10m', 'Prep 15m', 'Prep 20m'],
          [5, 10, 15, 20].indexOf(prep),
          (idx) => update(() => prep = [5, 10, 15, 20][idx]),
        ),
        btn(l.save, () => Navigator.pop(c, true)),
      ]),
    );
    final name = nameCtrl.text;
    final jamaatDraft = {for (final p in prayers) p: jamaatCtrls[p]!.text};
    final jumuahRaw = jumuahCtrl.text;
    nameCtrl.dispose();
    for (final ctrl in jamaatCtrls.values) {
      ctrl.dispose();
    }
    jumuahCtrl.dispose();
    if (ok != true || !mounted) return;
    final parsed = <String, int>{};
    for (final p in prayers) {
      final raw = jamaatDraft[p]!.trim();
      if (raw.isEmpty) continue;
      final mins = parseMinutes24(raw);
      if (mins == null) {
        msg(l.invalid);
        return;
      }
      parsed[p] = mins;
    }
    final jumuah = <int>[];
    for (final part in jumuahRaw.split(',')) {
      final clean = part.trim();
      if (clean.isEmpty) continue;
      final mins = parseMinutes24(clean);
      if (mins == null) {
        msg(l.invalid);
        return;
      }
      jumuah.add(mins);
    }
    jumuah.sort();
    await save((x) {
      x['masjid'] = MasjidConfig(
        name: name.trim(),
        jamaatMinutes: parsed,
        jumuahMinutes: jumuah,
        selectedJumuahIndex: 0,
        commuteMinutes: commute,
        prepMinutes: prep,
        updatedAtIso: iso(today),
      ).toMap();
    }, 'Your masjid saved');
  }

  Future<void> importJamaatDraftDialog() async {
    var rawText = '';
    final submitted = await dialog<String>(
      'Import jamaat text',
      (c, _) => stack([
        Text(
          'Paste noticeboard or photo-extracted text (e.g. "Fajr 05:45, Dhuhr 13:15"). Nothing saves until you confirm.',
          style: textStyles.bodySmall,
        ),
        LifeField(
          maxLines: 5,
          label: 'Timetable text',
          onChanged: (v) => rawText = v,
        ),
        btn(l.preview, () => Navigator.pop(c, rawText)),
      ]),
    );
    if (submitted == null || !mounted) return;
    final draft = extractJamaatDraft(submitted);
    if (draft.isEmpty) {
      msg(l.invalid);
      return;
    }
    final cfg = MasjidConfig.fromState(d);
    final summary = [
      'Your masjid draft — verify each time against your mosque noticeboard before saving:',
      for (final p in prayers)
        if (draft[p] != null) '$p · ${formatMinutes24(draft[p]!)}',
    ].join('\n');
    if (!await confirm('Confirm Your masjid times', summary, l.save) ||
        !mounted) {
      return;
    }
    await save((x) {
      final merged = Map<String, int>.from(cfg.jamaatMinutes)..addAll(draft);
      x['masjid'] = MasjidConfig(
        name: cfg.name,
        jamaatMinutes: merged,
        jumuahMinutes: cfg.jumuahMinutes,
        selectedJumuahIndex: cfg.selectedJumuahIndex,
        commuteMinutes: cfg.commuteMinutes,
        prepMinutes: cfg.prepMinutes,
        updatedAtIso: iso(today),
      ).toMap();
    }, 'Your masjid confirmed');
  }

  Widget prayerMonth() {
    final start = DateTime.utc(day.year, day.month);
    final length = DateTime.utc(day.year, day.month + 1, 0).day;
    final schedule = agenda;
    return panel([
      heading(place),
      row([
        LifeIconButton(
          tooltip: l.back,
          onPressed: start.year == 1900 && start.month == 1
              ? null
              : () => stepCalendar(-1),
          icon: LifeIconId.chevronLeft,
        ),
        Text(
          DateFormat.yMMMM(lang).format(start),
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        LifeIconButton(
          tooltip: l.next,
          onPressed: start.year == 2199 && start.month == 12
              ? null
              : () => stepCalendar(1),
          icon: LifeIconId.chevronRight,
        ),
      ]),
      Text(source),
      for (int n = 0; n < length; n++)
        Builder(
          builder: (context) {
            final date = start.add(Duration(days: n));
            final available = schedule.prayer('Fajr', date) != null;
            return LifePressable(
              key: ValueKey('prayer-${iso(date)}'),
              backgroundColor: date == today
                  ? tone(0)
                  : const Color(0x00000000),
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
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                        ),
                        if (date == today)
                          Text(
                            l.today,
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              color: colors.primary,
                            ),
                          ),
                        const SizedBox(width: 8),
                        LifeIcon(
                          LifeIconId.chevronRight,
                          color: colors.onSurfaceVariant,
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    if (!available)
                      Text(
                        l.unavailable,
                        style: TextStyle(color: colors.onSurfaceVariant),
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

  Future<void> calculateLocalEstimate() async {
    final String? city = d['city'] as String?;
    if (city == null || !cities.containsKey(city)) return;
    var selectedMethod = (d['calcMethod'] as String?) ?? 'karachi';
    var hanafi = d['hanafi'] == true;
    final ok = await dialog<bool>('Calculate locally (estimate)', (c, update) {
      final method = methodById(selectedMethod);
      final previewRow = calculateSolarDay(
        day: day,
        latitude: cities[city]!.$2,
        longitude: cities[city]!.$3,
        zone: tz.getLocation(cities[city]!.$1),
        method: method,
        hanafi: hanafi,
      );
      return stack([
        Text(
          '$city · ${cities[city]!.$1}',
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        Text(
          'Calculated offline using standard twilight angles. Verify against your local masjid timetable.',
          style: LifeTheme.of(c).text.bodySmall,
        ),
        choices(
          calculationMethods.map((m) => m.name).toList(),
          calculationMethods.indexWhere((m) => m.id == selectedMethod),
          (i) => update(() => selectedMethod = calculationMethods[i].id),
        ),
        Text(method.regionHint, style: LifeTheme.of(c).text.bodySmall),
        choices(
          [l.standardAsr, l.hanafi],
          hanafi ? 1 : 0,
          (i) => update(() => hanafi = i == 1),
        ),
        if (previewRow != null)
          ReadingPanel(
            inset: AppSpace.md,
            tone: tone(0),
            child: stack([
              for (final (i, p) in prayers.indexed)
                Row(
                  children: [
                    Expanded(child: Text(names[i])),
                    Text(
                      formatLifeTime(
                        c,
                        previewRow[p]! ~/ 60,
                        previewRow[p]! % 60,
                      ),
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
            ], gap: AppSpace.xs),
          ),
        btn(l.save, () => Navigator.pop(c, true)),
      ]);
    });
    if (ok != true || !mounted) return;
    final table = buildEstimatedTable(
      city: city,
      startDay: today.subtract(const Duration(days: 1)),
      methodId: selectedMethod,
      hanafi: hanafi,
    );
    await save(
      (x) => x
        ..['calcMethod'] = selectedMethod
        ..['hanafi'] = hanafi
        ..['table'] = table,
      '${methodById(selectedMethod).name} · $city',
    );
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
        LifeField(maxLines: 6, label: 'JSON', onChanged: (s) => raw = s),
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
            child: LifeAvatar(
              radius: 24,
              backgroundColor: tone(0),
              child: LifeIcon(LifeIconId.explore, color: colors.primary),
            ),
          ),
          Center(child: heading(l.qibla)),
          Text(l.qiblaMeaning, textAlign: TextAlign.center),
          Text(
            'Choose a city below so My Muslim Life can calculate the exact Qibla bearing offline.',
            textAlign: TextAlign.center,
            style: textStyles.bodySmall,
          ),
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
            colors: [indigoInk, darkGround],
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
        link(l.city, LifeIconId.locationOn, () async {
          await dialog<void>(l.qibla, (c, _) => location(c));
        }, place),
        link(
          l.helpPrivacy,
          LifeIconId.help,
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
        LifeField(
          initialValue: authority,
          maxLength: 90,
          label: l.authorityName,
          onChanged: (v) => update(() => authority = v.trim()),
        ),
        link(l.revisionDate, LifeIconId.calendarToday, () async {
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
          LifeButton(
            label: l.remove,
            kind: LifeButtonKind.text,
            destructive: true,
            onPressed: () async {
              if (await confirm(
                    l.remove,
                    '${old['name']} · ${stamp(current)}\n${localDateLabel(current)} → ${localDateLabel(current, offset: d['adjust'] ?? 0)}',
                  ) &&
                  c.mounted) {
                Navigator.pop(c, false);
              }
            },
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
    final includeTradition = d['hijriTraditionDates'] == true;
    final recOffset = defaultHijriOffsetForCity(d['city'] as String?);
    final curAdjust = (d['adjust'] as int?) ?? 0;
    final statusLabel = note != null
        ? "Confirmed locally · ${note['name']} (${note['published']})"
        : '${l.estimate} · Local moon sighting may differ ±1–2 days';
    return [
      bar(),
      panel([
        heading('${l.calendar} · ${localDateLabel(day)}'),
        Text(statusLabel),
        Text(place),
        if (recOffset != 0 && curAdjust == 0 && note == null)
          LifeButton(
            label: 'Apply regional sighting default ($recOffset d)',
            kind: LifeButtonKind.text,
            onPressed: () => save((x) => x['adjust'] = recOffset, l.calendar),
          ),
        if (d['city'] != null)
          link(
            l.localDates,
            LifeIconId.editCalendar,
            editRevision,
            note == null
                ? null
                : "${note['name']} · ${note['published']} · v${note['revision']}",
          ),
        if (note != null) Text(l.privateDates),
        if (note == null)
          choices(['−2', '−1', '0', '+1', '+2'], curAdjust + 2, (i) async {
            final v = hijri(day.add(Duration(days: i - 2)));
            if (await confirm(
              l.preview,
              '${v.$3} / ${v.$2} / ${v.$1} AH · ${l.estimate}',
            )) {
              await save((x) => x['adjust'] = i - 2);
            }
          }),
        toggle(
          'Community & tradition observances',
          includeTradition,
          (v) => save((x) => x['hijriTraditionDates'] = v),
        ),
        Text(
          'Opt-in neutral labels for dates observed differently across traditions',
          style: textStyles.bodySmall,
        ),
      ], 1),
      panel([
        heading(l.calendar),
        for (final e in upcomingIslamicDays(
          day,
          adjust: agenda.dateAdjustment(day),
          count: includeTradition ? 9 : 5,
          includeTraditionDates: includeTradition,
        ))
          link(
            e.$1,
            LifeIconId.nightlight,
            () {},
            '${stamp(e.$2)} · ${e.$3} · ${note != null ? 'Confirmed' : l.estimate}',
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
          link(l.mealSetup, LifeIconId.tune, mealSettings),
          if (mealSummary() != null) ...[
            link(l.shareMeals, LifeIconId.share, shareMeals),
            link(
              'Share 7-day Ramadan timetable card',
              LifeIconId.calendarMonth,
              () {
                final card = buildRamadanTimetableCard(
                  agenda,
                  d,
                  day,
                  suhoorLabel: l.suhoor,
                  iftarLabel: l.iftar,
                );
                if (card == null) {
                  msg(l.missing);
                  return;
                }
                shareOfflineCard(card);
              },
            ),
          ],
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
                  color: LifeTheme.of(context).palette.onSurfaceVariant,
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
              if (agenda.prayer(anchors[i], day) != null)
                Text(
                  formatPrayerGap(now, agenda.prayer(anchors[i], day)!),
                  style: textStyles.bodySmall.copyWith(color: colors.primary),
                ),
              if (agenda.prayer(anchors[i], day) == null)
                Text(l.missing)
              else
                LifeButton(
                  label: l.add,
                  kind: LifeButtonKind.secondary,
                  icon: LifeIconId.add,
                  onPressed: () => editor(meal: i),
                ),
            ]),
          Builder(
            builder: (_) {
              final todayKey = iso(day);
              final fastLog = Map<String, dynamic>.from(
                (d['fastLog'] as Map?) ?? const {},
              );
              final taraweehLog = Map<String, dynamic>.from(
                (d['taraweehLog'] as Map?) ?? const {},
              );
              final currentFast = fastLog[todayKey] as String?;
              final taraweehDone = taraweehLog[todayKey] == true;
              final pace = computeKhatmPace(d, day);
              final oddMarks = Set<int>.from(
                ((d['oddNights'] as List?) ?? const []).whereType<int>(),
              );
              final sadaqah = List<Map<String, dynamic>>.from(
                ((d['sadaqahLedger'] as List?) ?? const []).map(
                  (e) => Map<String, dynamic>.from(e as Map),
                ),
              );
              return stack([
                panel([
                  heading('Private fast & Taraweeh tracker'),
                  Text(
                    'Stays private on your device. Correct or pause anytime without guilt.',
                    style: textStyles.bodySmall,
                  ),
                  Wrap(
                    spacing: AppSpace.xs,
                    runSpacing: AppSpace.xs,
                    children: [
                      for (final (k, lbl) in const [
                        ('ramadan', 'Fasting today'),
                        ('shawwal', 'Shawwal fast'),
                        ('voluntary', 'Voluntary fast'),
                        ('excused', 'Excused / resting'),
                      ])
                        LifeChip(
                          label: lbl,
                          selected: currentFast == k,
                          onTap: () => save(
                            (x) {
                              final fl = Map<String, dynamic>.from(
                                (x['fastLog'] as Map?) ?? const {},
                              );
                              if (currentFast == k) {
                                fl.remove(todayKey);
                              } else {
                                fl[todayKey] = k;
                              }
                              x['fastLog'] = fl;
                            },
                            lbl,
                            false,
                          ),
                        ),
                    ],
                  ),
                  toggle(
                    'Taraweeh / night prayer done today',
                    taraweehDone,
                    (v) => save(
                      (x) {
                        final tl = Map<String, dynamic>.from(
                          (x['taraweehLog'] as Map?) ?? const {},
                        );
                        tl[todayKey] = v;
                        x['taraweehLog'] = tl;
                      },
                      null,
                      false,
                    ),
                  ),
                  Text(
                    'Logged fast days: ${fastLog.values.where((v) => v != "excused").length} · Khatm pace: ~${pace.pagesPerDay} pages/day (${pace.juzRemaining} Juz over ${pace.daysRemaining}d)',
                    style: textStyles.bodySmall,
                  ),
                ]),
                panel([
                  heading('Last 10 odd nights planner'),
                  Text(
                    'Seek Laylat al-Qadr equally across all odd nights — never pinpointed to one date.',
                    style: textStyles.bodySmall,
                  ),
                  Wrap(
                    spacing: AppSpace.xs,
                    runSpacing: AppSpace.xs,
                    children: [
                      for (final night in lastTenNightsOdd)
                        LifeChip(
                          label: 'Night $night',
                          selected: oddMarks.contains(night),
                          onTap: () => save(
                            (x) {
                              final set = Set<int>.from(
                                ((x['oddNights'] as List?) ?? const [])
                                    .whereType<int>(),
                              );
                              if (!set.add(night)) set.remove(night);
                              x['oddNights'] = set.toList()..sort();
                            },
                            null,
                            false,
                          ),
                        ),
                    ],
                  ),
                ]),
                panel([
                  heading('Private Sadaqah record (note only)'),
                  Text(
                    'Track giving intentions locally. No donations or payments are collected here.',
                    style: textStyles.bodySmall,
                  ),
                  for (final rec in sadaqah.reversed.take(3))
                    Text(
                      '${rec['date']} · ${rec['amountNote']} · ${rec['intention']}',
                      style: textStyles.bodySmall,
                    ),
                  LifeButton(
                    label: 'Log charity note',
                    kind: LifeButtonKind.secondary,
                    icon: LifeIconId.add,
                    onPressed: () async {
                      final note = await input('Sadaqah note & intention');
                      if (note == null || note.trim().isEmpty || !mounted) {
                        return;
                      }
                      await save(
                        (x) {
                          final list = List<dynamic>.from(
                            (x['sadaqahLedger'] as List?) ?? const [],
                          );
                          list.add(
                            SadaqahRecord(
                              dateIso: todayKey,
                              amountNote: note.trim(),
                              intention: 'Recorded privately',
                            ).toMap(),
                          );
                          x['sadaqahLedger'] = list;
                        },
                        'Saved privately',
                        false,
                      );
                    },
                  ),
                ]),
              ]);
            },
          ),
          if (d['table'] == null && d['city'] != null) ...[
            btn(l.load, importTable),
            LifeButton(
              label: 'Calculate locally (estimate)',
              kind: LifeButtonKind.secondary,
              icon: LifeIconId.schedule,
              onPressed: calculateLocalEstimate,
            ),
          ],
          Builder(
            builder: (ctx) {
              final juzMask = (d['khatmMask'] as int?) ?? 0;
              final doneCount = [
                for (var i = 0; i < 30; i++)
                  if ((juzMask & (1 << i)) != 0) i,
              ].length;
              final digits = NumberFormat.decimalPattern(lang);
              final colors = LifeTheme.of(ctx).palette;
              return ReadingPanel(
                inset: AppSpace.md,
                child: stack([
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          "Qur'an · ${digits.format(doneCount)} / ${digits.format(30)}",
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontFeatures: [FontFeature.tabularFigures()],
                          ),
                        ),
                      ),
                      if (doneCount > 0)
                        LifeButton(
                          label: l.reset,
                          kind: LifeButtonKind.text,
                          onPressed: () async {
                            if (await confirm(l.reset)) {
                              await save((x) => x.remove('khatmMask'));
                            }
                          },
                        ),
                    ],
                  ),
                  LifeProgress(value: doneCount / 30.0),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      for (var i = 0; i < 30; i++)
                        LifePressable(
                          onTap: () => save(
                            (x) => x['khatmMask'] =
                                ((x['khatmMask'] as int?) ?? 0) ^ (1 << i),
                            null,
                            false,
                          ),
                          semanticChecked: (juzMask & (1 << i)) != 0,
                          borderRadius: BorderRadius.circular(AppRadius.xs),
                          backgroundColor: (juzMask & (1 << i)) != 0
                              ? colors.primary
                              : colors.surface,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(AppRadius.xs),
                            side: BorderSide(
                              color: (juzMask & (1 << i)) != 0
                                  ? colors.primary
                                  : colors.outlineVariant,
                            ),
                          ),
                          child: SizedBox(
                            width: 48,
                            height: 48,
                            child: Center(
                              child: Text(
                                digits.format(i + 1),
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                  color: (juzMask & (1 << i)) != 0
                                      ? colors.onPrimary
                                      : colors.onSurface,
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ], gap: AppSpace.sm),
              );
            },
          ),
          link(l.lists, LifeIconId.checklist, () => go('/plan/lists')),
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
    final discreet = (raw?['discreet'] as bool?) ?? false;
    final phrase = (raw?['phrase'] as String?) ?? '';
    final persistedUndo = List<int>.from(
      ((raw?['undo'] as List?) ?? const []).cast<int>(),
    );
    final sessions = List<Map<String, dynamic>>.from(
      ((raw?['sessions'] as List?) ?? const []).map(
        (e) => Map<String, dynamic>.from(e as Map),
      ),
    );
    const targets = [0, 33, 99, 100];
    const phrases = ['SubhanAllah', 'Alhamdulillah', 'Allahu Akbar'];
    final targetIndex = targets.indexOf(target);
    Future<void> updateTasbih(
      int nextCount, {
      int? nextTarget,
      bool? nextHaptic,
      bool? nextDiscreet,
      String? nextPhrase,
      List<int>? nextUndo,
      List<Map<String, dynamic>>? nextSessions,
    }) => save(
      (x) {
        final t = Map<String, dynamic>.from((x['tasbih'] as Map?) ?? {});
        t['count'] = nextCount;
        t['target'] = nextTarget ?? target;
        t['haptic'] = nextHaptic ?? haptic;
        t['discreet'] = nextDiscreet ?? discreet;
        t['phrase'] = nextPhrase ?? phrase;
        final undoList = nextUndo ?? persistedUndo;
        if (undoList.length > 20) {
          t['undo'] = undoList.sublist(undoList.length - 20);
        } else {
          t['undo'] = undoList;
        }
        if (nextSessions != null) t['sessions'] = nextSessions;
        x['tasbih'] = t;
      },
      null,
      false,
    );

    Future<void> increment() async {
      final undoNext = [...persistedUndo, count];
      final next = count + 1;
      if (haptic && d['motion'] != true) {
        if (target > 0 && next == target) {
          HapticFeedback.mediumImpact();
        } else {
          HapticFeedback.lightImpact();
        }
      }
      await updateTasbih(next, nextUndo: undoNext);
    }

    return [
      // Tap anywhere on the counter panel counts; Undo/Reset buttons
      // inside still win their own taps.
      GestureDetector(
        behavior: HitTestBehavior.opaque,
        excludeFromSemantics: true,
        onTap: increment,
        child: panel([
          if (phrase.isNotEmpty && !discreet)
            Center(
              child: Text(
                phrase,
                style: LifeTheme.of(context).text.titleMedium,
              ),
            ),
          Center(
            child: Semantics(
              liveRegion: true,
              label: '${l.tasbihCount}: ${digits.format(count)}',
              child: LifePressable(
                borderRadius: BorderRadius.circular(80),
                semanticLabel: '${l.tasbihCount}: ${digits.format(count)}',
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
                    border: Border.all(color: colors.primary, width: 3),
                  ),
                  alignment: Alignment.center,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        discreet
                            ? '· ${digits.format(count)} ·'
                            : digits.format(count),
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: discreet ? 26 : 48,
                          fontWeight: FontWeight.w800,
                          fontFeatures: const [FontFeature.tabularFigures()],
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
          if (target > 0) LifeProgress(value: (count / target).clamp(0.0, 1.0)),
          Row(
            children: [
              Expanded(
                child: LifeButton(
                  label: l.undo,
                  kind: LifeButtonKind.secondary,
                  icon: LifeIconId.undo,
                  onPressed: persistedUndo.isEmpty
                      ? null
                      : () async {
                          final copy = List<int>.from(persistedUndo);
                          final prev = copy.removeLast();
                          await updateTasbih(prev, nextUndo: copy);
                        },
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: LifeButton(
                  label: l.reset,
                  kind: LifeButtonKind.secondary,
                  icon: LifeIconId.refresh,
                  onPressed: count == 0
                      ? null
                      : () async {
                          if (!await confirm(l.reset, l.resetConfirm)) return;
                          await updateTasbih(
                            0,
                            nextUndo: [...persistedUndo, count],
                          );
                        },
                ),
              ),
            ],
          ),
          if (count > 0)
            LifeButton(
              label: 'Save session ($count)',
              kind: LifeButtonKind.text,
              icon: LifeIconId.checklist,
              onPressed: () async {
                final updated = [
                  {
                    'phrase': phrase.isEmpty ? l.tasbih : phrase,
                    'count': count,
                    'target': target,
                    'at': now.millisecondsSinceEpoch,
                  },
                  ...sessions.take(9),
                ];
                await updateTasbih(count, nextSessions: updated);
                if (mounted) msg('Session saved');
              },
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
        link(l.customTarget, LifeIconId.edit, () async {
          final v = await input(l.customTarget, target > 0 ? '$target' : '');
          if (v == null || !mounted) return;
          final parsed = int.tryParse(v);
          if (parsed == null || parsed < 1 || parsed > 9999) {
            msg(l.invalid);
            return;
          }
          await updateTasbih(count, nextTarget: parsed);
        }, target > 0 && targetIndex < 0 ? digits.format(target) : null),
        heading(l.phrase),
        choices(
          phrases,
          phrases.indexOf(phrase),
          (i) => updateTasbih(
            count,
            nextPhrase: phrase == phrases[i] ? '' : phrases[i],
          ),
        ),
        link(l.phrase, LifeIconId.editNote, () async {
          final v = await input(l.phrase, phrase);
          if (v != null && mounted) await updateTasbih(count, nextPhrase: v);
        }, phrase.isNotEmpty && !phrases.contains(phrase) ? phrase : null),
        toggle(l.haptics, haptic, (v) => updateTasbih(count, nextHaptic: v)),
        toggle(
          'Discreet screen',
          discreet,
          (v) => updateTasbih(count, nextDiscreet: v),
        ),
        if (sessions.isNotEmpty) ...[
          const LifeDivider(),
          heading('Saved sessions'),
          for (final s in sessions)
            LifeRow(
              contentPadding: EdgeInsets.zero,
              title: Text('${s['phrase']} · ${digits.format(s['count'])}'),
              subtitle: Text(
                'Target: ${s['target'] == 0 ? l.noTarget : digits.format(s['target'])}',
                style: textStyles.bodySmall,
              ),
              trailing: LifeButton(
                label: 'Resume',
                kind: LifeButtonKind.text,
                onPressed: () => updateTasbih(
                  s['count'] as int,
                  nextTarget: s['target'] as int?,
                  nextPhrase: s['phrase'] == l.tasbih
                      ? ''
                      : s['phrase'] as String?,
                ),
              ),
            ),
        ],
      ]),
    ];
  }
}
