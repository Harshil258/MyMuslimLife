part of '../../main.dart';

class PrivacyShield extends StatefulWidget {
  final Widget child;
  final bool enabled;
  const PrivacyShield({required this.child, required this.enabled, super.key});
  @override
  State<PrivacyShield> createState() => _ShieldState();
}

class _ShieldState extends State<PrivacyShield> with WidgetsBindingObserver {
  late bool locked;
  bool asking = false;
  bool failed = false;
  @override
  void initState() {
    super.initState();
    locked = widget.enabled;
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didUpdateWidget(PrivacyShield old) {
    super.didUpdateWidget(old);
    if (!widget.enabled) locked = false;
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (widget.enabled &&
        (state == AppLifecycleState.paused ||
            state == AppLifecycleState.hidden)) {
      FocusManager.instance.primaryFocus?.unfocus();
      setState(() => locked = true);
    }
  }

  Future<void> unlock() async {
    if (asking) return;
    setState(() => asking = true);
    bool authorized = false;
    try {
      authorized = await native.invokeMethod<bool>('auth') == true;
    } catch (_) {}
    if (mounted)
      setState(() {
        asking = false;
        failed = !authorized;
        locked = !authorized;
      });
  }

  Future<void> _eraseLockedStore() async {
    final l = AppLocalizations.of(context)!;
    final ok = await showLifeDialog<bool>(
      context: context,
      builder: (c) => LifeDialog(
        title: Text(l.erase),
        content: Text(l.privacyInfo),
        actions: [
          LifeButton(
            label: l.cancel,
            kind: LifeButtonKind.text,
            onPressed: () => Navigator.pop(c, false),
          ),
          LifeButton(
            label: l.remove,
            destructive: true,
            onPressed: () => Navigator.pop(c, true),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    setState(() => asking = true);
    try {
      await eraseLocalStore();
    } catch (_) {}
    if (mounted) {
      setState(() {
        asking = false;
        failed = false;
        locked = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    return Stack(
      fit: StackFit.expand,
      children: [
        ExcludeFocus(
          excluding: locked,
          child: Offstage(
            offstage: locked,
            child: TickerMode(enabled: !locked, child: widget.child),
          ),
        ),
        if (locked)
          ColoredBox(
            color: LifeTheme.of(context).palette.ground,
            child: SafeArea(
              child: Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    spacing: 16,
                    children: [
                      LifeIcon(
                        LifeIconId.lock,
                        size: 48,
                        color: LifeTheme.of(context).palette.primary,
                      ),
                      const Text(
                        'My Muslim Life',
                        style: TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(l.local, textAlign: TextAlign.center),
                      if (failed) ...[
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            LifeIcon(
                              LifeIconId.error,
                              color: LifeTheme.of(context).palette.error,
                            ),
                            const SizedBox(width: 8),
                            Flexible(
                              child: Text(
                                l.unavailable,
                                style: TextStyle(
                                  color: LifeTheme.of(context).palette.error,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                        Text(l.lockHint, textAlign: TextAlign.center),
                      ],
                      LifeButton(
                        label: l.unlock,
                        onPressed: asking ? null : unlock,
                      ),
                      if (failed)
                        LifeButton(
                          label: l.erase,
                          kind: LifeButtonKind.text,
                          destructive: true,
                          onPressed: asking ? null : _eraseLockedStore,
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

extension Preferences on Home {
  Widget lockSetting() => panel([
    heading(l.helpPrivacy),
    Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        LifeIcon(
          LifeIconId.shield,
          color: LifeTheme.of(context).palette.primary,
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            l.privacyInfo,
            style: const TextStyle(fontSize: 16, height: 1.45),
          ),
        ),
      ],
    ),
    Text(
      l.local,
      style: TextStyle(
        fontWeight: FontWeight.w800,
        color: LifeTheme.of(context).palette.primary,
      ),
    ),
    toggle(l.appLock, d['appLock'] == true, (v) async {
      if (v && !await confirm(l.appLock, l.lockHint)) return;
      try {
        if (await native.invokeMethod<bool>('auth') == true) {
          if (mounted) await save((x) => x['appLock'] = v);
          return;
        }
      } catch (_) {}
      if (mounted) msg(l.unavailable);
    }),
    Text(l.lockHint),
  ]);
  List<String> get channelLabels => [l.sound, l.vibrate, l.silent];
  Future<void> quietHours() async {
    final start = await minutePicker(d['quiet']?['start'] ?? 1320);
    if (start == null || !mounted) return;
    final end = await minutePicker(d['quiet']?['end'] ?? 420);
    if (end == null || !mounted) return;
    if (start == end) {
      msg(l.invalid);
      return;
    }
    if (await confirm(
      l.quietHours,
      '${clockLabel(start)} – ${clockLabel(end)} · ${agenda.zone.name}',
    )) {
      await save((x) => x['quiet'] = {'start': start, 'end': end});
    }
  }

  Future<void> clockSettings() async {
    try {
      var show = await native.invokeMethod<bool>('widgetDate') ?? false;
      if (!mounted) return;
      final pin = await dialog<bool>(l.pinClock, (c, update) {
        final local = life.clock().toLocal();
        return stack([
          Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(24),
              gradient: const LinearGradient(colors: [indigoInk, darkGround]),
            ),
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                Text(
                  time(local),
                  style: const TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w800,
                    color: cream,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                ),
                if (show)
                  Text(
                    DateFormat('EEE, d MMM', lang).format(local),
                    style: const TextStyle(color: goldOnDark),
                  ),
              ],
            ),
          ),
          choices(
            [l.clockOnly, l.clockDate],
            show ? 1 : 0,
            (i) => update(() => show = i == 1),
          ),
          Text(l.privateClock),
          btn(l.pinClock, () => Navigator.pop(c, true)),
          LifeButton(
            label: l.save,
            kind: LifeButtonKind.secondary,
            onPressed: () => Navigator.pop(c, false),
          ),
        ]);
      });
      if (pin == null || !mounted) return;
      if (await native.invokeMethod<bool>('setWidgetDate', show) != true)
        throw StateError('widget');
      if (pin &&
          mounted &&
          await native.invokeMethod<bool>('pin') != true &&
          mounted)
        msg(l.unavailable);
    } catch (_) {
      if (mounted) msg(l.unavailable);
    }
  }

  Future<void> adConsentDialog() async {
    final current = AdPlacementGuard.consentStatus(d);
    await dialog<void>(
      'Ad & consent preferences',
      (c, set) => stack([
        Text(
          'Worship routes (Prayer, Qibla, Qur’an, Adhkar, Tasbih, Ramadan meal windows) and Child Mode never load ads.',
          style: textStyles.bodySmall,
        ),
        choices(
          const [
            'Non-personalized only (UMP)',
            'Allow personalized outside worship',
          ],
          current == AdConsentStatus.personalizedAllowed ? 1 : 0,
          (i) async {
            final next = i == 1
                ? AdConsentStatus.personalizedAllowed.name
                : AdConsentStatus.nonPersonalizedOnly.name;
            await save((x) => x['adConsent'] = next, null, false);
            if (c.mounted) Navigator.pop(c);
          },
        ),
        Text(
          'Blocked categories: ${blockedAdMobCategories.map((e) => e.replaceAll('_', ' ')).join(', ')}.',
          style: textStyles.bodySmall,
        ),
        btn('Remove all ads (Premium or 24h unlock)', () {
          Navigator.pop(c);
          go('/account/plus');
        }),
      ]),
    );
  }

  Future<bool> alarmAccess() async {
    try {
      return await native.invokeMethod<bool>('alarmAccess') == true;
    } catch (_) {
      return false;
    }
  }

  Future<void> requestAlarmAccess() async {
    if (!mounted || d['kid'] != null || d['age'] != 'adult') return;
    try {
      await native.invokeMethod('requestAlarmAccess');
    } catch (_) {
      if (mounted) msg(l.inexact);
    }
  }

  Future<void> setSensitive(bool enabled) async {
    if (!enabled) {
      await save((x) => x.remove('precise'));
      return;
    }
    if (!await confirm(l.precise, l.exactInfo) || !mounted) return;
    final allowed = await alarmAccess();
    if (!mounted || !await save((x) => x['precise'] = true)) return;
    if (!allowed) await requestAlarmAccess();
  }

  Future<void> diagnose() async {
    try {
      final planned = life.desiredChannels();
      final int mode = d['channel'] ?? 0;
      // Android permissions can differ per channel, including prayer overrides.
      final modes = {mode, ...planned.values};
      final blocked = <int>[];
      for (final channel in modes) {
        if (await native.invokeMethod<bool>('diagnose', channel) != true) {
          blocked.add(channel);
        }
      }
      final allowed = blocked.isEmpty;
      final access = await alarmAccess();
      bool ignoringBattery = true;
      String? manufacturer;
      try {
        final rawBattery = await native.invokeMethod<dynamic>('batteryStatus');
        if (rawBattery is Map) {
          manufacturer = rawBattery['manufacturer'] as String?;
          ignoringBattery =
              rawBattery['ignoringBatteryOptimizations'] as bool? ?? true;
        }
      } catch (_) {}
      final oemGuide = oemBatteryGuidanceFor(manufacturer);
      if (!mounted) return;
      final exact = access && d['precise'] == true;
      final needsAccess =
          !access && d['precise'] == true && d['age'] == 'adult';
      final count = NumberFormat.decimalPattern(lang).format(planned.length);
      await dialog<void>(
        l.diagnostics,
        (c, _) => stack([
          heading(
            !allowed
                ? l.blockedChannel
                : paused
                ? l.quiet
                : '${l.plannedAlerts} · $count',
          ),
          for (final channel in modes)
            Row(
              children: [
                LifeIcon(
                  blocked.contains(channel)
                      ? LifeIconId.notificationsOff
                      : LifeIconId.checkCircle,
                ),
                const SizedBox(width: AppSpace.sm),
                Expanded(
                  child: Text(
                    '${channelLabels[channel]} · ${blocked.contains(channel) ? l.off : l.on}',
                  ),
                ),
              ],
            ),
          if (!allowed || paused) Text('${l.plannedAlerts} · $count'),
          if (!paused || !allowed)
            Text('${l.quiet} · ${paused ? l.on : l.off}'),
          Text('${l.alarmAccess} · ${access ? l.on : l.off}'),
          Text(
            '${oemGuide.oemLabel} · Battery unrestricted: ${ignoringBattery ? l.on : l.off}',
          ),
          Text(oemGuide.guidance, style: textStyles.bodySmall),
          Text(exact ? l.precise : l.inexact),
          if (!ignoringBattery && d['age'] == 'adult')
            btn('Battery settings', () async {
              Navigator.pop(c);
              try {
                await native.invokeMethod('batterySettings');
              } catch (_) {
                if (mounted) msg(l.unavailable);
              }
            }, variant: BtnVariant.secondary),
          if (needsAccess)
            btn(l.alarmAccess, () {
              Navigator.pop(c);
              requestAlarmAccess();
            }, variant: allowed ? BtnVariant.primary : BtnVariant.secondary),
          if (allowed && !paused && !needsAccess)
            btn('${l.checkAlert} · ${channelLabels[mode]}', () {
              Navigator.pop(c);
              testAlert(mode);
            }),
          btn(l.notificationSettings, () async {
            Navigator.pop(c);
            try {
              await native.invokeMethod('settings');
            } catch (_) {
              if (mounted) msg(l.unavailable);
            }
          }, variant: allowed ? BtnVariant.secondary : BtnVariant.primary),
          Text(l.delay),
          btn(l.copyReport, () async {
            try {
              final report = [
                'My Muslim Life Android',
                'Notifications: $allowed',
                exact ? 'Mode: selective' : 'Mode: inexact',
                'Local storage: open',
              ].join('\n');
              await Clipboard.setData(ClipboardData(text: report));
              if (c.mounted) Navigator.pop(c);
              if (mounted) msg(l.copied);
            } catch (_) {
              if (mounted) msg(l.error);
            }
          }, variant: BtnVariant.text),
        ]),
      );
    } catch (_) {
      if (mounted) msg(l.unavailable);
    }
  }

  Future<void> testAlert(int mode) async {
    if (paused) {
      msg(l.quiet);
      return;
    }
    if (!await permission()) return;
    try {
      final sent = await native.invokeMethod<bool>('test', {
        'mode': mode,
        'body': life.body,
      });
      if (mounted) msg(sent == true ? l.testHint : l.denied);
    } catch (_) {
      if (mounted) msg(l.unavailable);
    }
  }

  List<Widget> notificationOptions() => [
    if (d['age'] == 'adult') ...[
      toggle(l.precise, d['precise'] == true, setSensitive),
      if (d['precise'] == true)
        FutureBuilder<bool>(
          future: alarmAccess(),
          builder: (context, snapshot) {
            if (!snapshot.hasData) return const LifeProgress(value: 0.4);
            if (snapshot.data == true)
              return Text('${l.alarmAccess} · ${l.on}');
            return link(
              l.alarmAccess,
              LifeIconId.alarm,
              requestAlarmAccess,
              l.inexact,
            );
          },
        ),
    ],
    choices(
      channelLabels,
      d['channel'] ?? 0,
      (v) => save((x) => x['channel'] = v),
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
    link(
      l.checkAlert,
      LifeIconId.notificationsActive,
      () => testAlert(d['channel'] ?? 0),
    ),
    link(l.diagnostics, LifeIconId.healthAndSafety, diagnose),
  ];

  Future<Map<String, dynamic>> _readReliabilityState() async {
    final planned = life.desiredChannels();
    final int mode = d['channel'] ?? 0;
    bool notifOk = false;
    try {
      notifOk = await native.invokeMethod<bool>('diagnose', mode) == true;
    } catch (_) {}
    final exactOk = await alarmAccess();
    bool batteryOk = true;
    String? manufacturer;
    int deliveredCount = 0;
    int? lastDeliveredMs;
    try {
      final raw = await native.invokeMethod<dynamic>('batteryStatus');
      if (raw is Map) {
        manufacturer = raw['manufacturer'] as String?;
        batteryOk = raw['ignoringBatteryOptimizations'] as bool? ?? true;
        deliveredCount = (raw['deliveredCount'] as int?) ?? 0;
        lastDeliveredMs = raw['lastDeliveredMs'] as int?;
      }
    } catch (_) {}
    return {
      'notifOk': notifOk,
      'exactOk': exactOk,
      'batteryOk': batteryOk,
      'manufacturer': manufacturer,
      'plannedCount': planned.length,
      'deliveredCount': deliveredCount,
      'lastDeliveredMs': lastDeliveredMs,
    };
  }

  List<Widget> reliabilityCentre() {
    final digits = NumberFormat.decimalPattern(lang);
    final planned = life.desiredChannels();
    final testRecord = d['adhanTest'] as Data?;
    return [
      ReadingPanel(
        tone: tone(1),
        child: stack([
          Row(
            children: [
              LifeIcon(LifeIconId.healthAndSafety, color: colors.secondary),
              const SizedBox(width: AppSpace.sm),
              Expanded(child: heading(l.adhanCheck)),
            ],
          ),
          Text(
            'Scheduled reminders are queued with Android AlarmManager, but battery savers can delay background alarms. Delivery is never guaranteed.',
            style: textStyles.bodySmall,
          ),
        ], gap: AppSpace.xs),
      ),
      FutureBuilder<Map<String, dynamic>>(
        future: _readReliabilityState(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            return panel([const LifeProgress(value: 0.4), Text(l.diagnostics)]);
          }
          final s = snapshot.data!;
          final guide = oemBatteryGuidanceFor(s['manufacturer'] as String?);
          final checks = buildHealthChecks(
            notificationsAllowed: s['notifOk'] == true,
            exactAlarmAllowed: s['exactOk'] == true,
            ignoringBattery: s['batteryOk'] == true,
            hasCity: d['city'] != null,
            hasPrayerTable: d['table'] != null,
            hasUpcomingAlert: planned.isNotEmpty,
            oemGuide: guide,
          );
          Future<void> runFix(String id) async {
            if (id == 'notifications') {
              try {
                await native.invokeMethod('settings');
              } catch (_) {
                if (mounted) msg(l.unavailable);
              }
            } else if (id == 'exact_alarm') {
              await requestAlarmAccess();
            } else if (id == 'battery') {
              try {
                await native.invokeMethod('batterySettings');
              } catch (_) {
                if (mounted) msg(l.unavailable);
              }
            } else {
              go('/tools/prayer');
            }
          }

          return stack([
            panel([
              heading('Health checklist'),
              for (final (i, item) in checks.indexed) ...[
                if (i > 0) const LifeDivider(height: AppSpace.md),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    LifeIcon(
                      item.healthy
                          ? LifeIconId.checkCircleFilled
                          : LifeIconId.error,
                      color: item.healthy ? colors.primary : colors.error,
                    ),
                    const SizedBox(width: AppSpace.sm),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item.title,
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          const SizedBox(height: 2),
                          Text(item.detail, style: textStyles.bodySmall),
                        ],
                      ),
                    ),
                  ],
                ),
                if (item.fixLabel != null)
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: LifeButton(
                      label: item.fixLabel!,
                      kind: LifeButtonKind.secondary,
                      onPressed: () => runFix(item.id),
                    ),
                  ),
              ],
            ]),
            panel([
              heading('Alert mode (Sound / Vibrate / Work-discreet)'),
              choices(
                channelLabels,
                d['channel'] ?? 0,
                (v) => save((x) => x['channel'] = v),
              ),
              btn('Run test reminder', () async {
                final int mode = d['channel'] ?? 0;
                bool sent = false;
                try {
                  sent =
                      await native.invokeMethod<bool>('test', {
                        'mode': mode,
                        'body': life.body,
                      }) ==
                      true;
                } catch (_) {}
                await save(
                  (x) => x['adhanTest'] = {
                    'at': now.millisecondsSinceEpoch,
                    'mode': mode,
                    'ok': sent,
                  },
                  null,
                  false,
                );
                if (mounted) msg(sent ? l.testHint : l.denied);
              }),
            ]),
            panel([
              heading('Scheduled vs delivered history'),
              Text(
                'Planned upcoming alerts: ${digits.format(planned.length)} · Native delivered recorded: ${digits.format(s['deliveredCount'] as int)}',
                style: const TextStyle(
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
              if (testRecord != null)
                Text(
                  'Last test reminder: ${testRecord['ok'] == true ? 'Triggered' : 'Blocked/denied'} (${channelLabels[(testRecord['mode'] as int? ?? 0).clamp(0, 2)]}) at ${time(DateTime.fromMillisecondsSinceEpoch(testRecord['at'] as int))}',
                  style: textStyles.bodySmall,
                )
              else
                Text(
                  'No test reminder recorded yet.',
                  style: textStyles.bodySmall,
                ),
              Text(
                'Note: "Scheduled" means handed to Android AlarmManager; "Delivered" is recorded only when the wake broadcast actually fires.',
                style: textStyles.bodySmall,
              ),
            ]),
          ], gap: AppSpace.md);
        },
      ),
    ];
  }

  Future<void> prayerDetails(int i, DateTime date) async {
    final p = prayers[i];
    final start = agenda.prayer(p, date);
    final plan = computeLeaveByForPrayer(agenda, d, p, date);
    final mosque = plan?.jamaat;
    bool enabled = d['alerts'].contains(p);
    int channel = d['channels']?[p] ?? d['channel'] ?? 0;
    int offset = prayerOffset(d, p);
    final accepted = await dialog<bool>(
      names[i],
      (c, set) => stack([
        Text(stamp(date)),
        Text(place),
        Text(source),
        Text(
          '${l.start} · ${time(start)}',
          style: const TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w800,
            fontFeatures: [FontFeature.tabularFigures()],
          ),
        ),
        Text(
          '${plan?.isUserMasjid == true ? 'Your masjid' : l.mosque} · ${time(mosque)}',
          style: const TextStyle(
            fontSize: 16,
            fontFeatures: [FontFeature.tabularFigures()],
          ),
        ),
        if (plan != null)
          Text(
            'Leave by ${time(plan.leaveBy)} · Prep ${time(plan.prepStart)}',
            style: TextStyle(
              fontWeight: FontWeight.w700,
              color: LifeTheme.of(c).palette.primary,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        Text('${l.offset}: ${offset >= 0 ? '+$offset' : '$offset'} ${l.mins}'),
        choices(
          ['-10', '-5', '0', '+5', '+10'],
          [-10, -5, 0, 5, 10].indexOf(offset),
          (idx) => set(() => offset = [-10, -5, 0, 5, 10][idx]),
        ),
        if (start != null) ...[
          toggle(l.alerts, enabled, (v) => set(() => enabled = v)),
          if (enabled) ...[
            choices(channelLabels, channel, (v) => set(() => channel = v)),
            LifeButton(
              label: l.checkAlert,
              kind: LifeButtonKind.text,
              onPressed: () => testAlert(channel),
            ),
          ],
          btn(l.save, () => Navigator.pop(c, true)),
        ],
      ]),
    );
    if (accepted != true || !mounted) return;
    if (enabled && !await permission()) return;
    await save((x) {
      x['alerts'].remove(p);
      if (enabled) x['alerts'].add(p);
      (x['channels'] ??= {})[p] = channel;
      final offsets = Map<String, dynamic>.from(
        (x['prayerOffsets'] as Map?) ?? {},
      );
      offsets[p] = offset;
      x['prayerOffsets'] = offsets;
    });
  }
}
