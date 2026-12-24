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
          Material(
            color: Theme.of(context).scaffoldBackgroundColor,
            child: SafeArea(
              child: Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    spacing: 16,
                    children: [
                      Icon(
                        Icons.lock_outline_rounded,
                        size: 48,
                        color: Theme.of(context).colorScheme.primary,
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
                            Icon(
                              Icons.error_outline,
                              color: Theme.of(context).colorScheme.error,
                            ),
                            const SizedBox(width: 8),
                            Flexible(
                              child: Text(
                                l.unavailable,
                                style: TextStyle(
                                  color: Theme.of(context).colorScheme.error,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                        Text(l.lockHint, textAlign: TextAlign.center),
                      ],
                      FilledButton(
                        style: FilledButton.styleFrom(
                          minimumSize: const Size(160, 48),
                        ),
                        onPressed: asking ? null : unlock,
                        child: Text(l.unlock),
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
        Icon(
          Icons.shield_outlined,
          color: Theme.of(context).colorScheme.primary,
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
        color: Theme.of(context).colorScheme.primary,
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
              gradient: const LinearGradient(colors: [green, darkGround]),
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
          OutlinedButton(
            onPressed: () => Navigator.pop(c, false),
            child: Text(l.save),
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
      final allowed = await native.invokeMethod<bool>(
        'diagnose',
        d['channel'] ?? 0,
      );
      final access = await alarmAccess();
      final exact = access && d['precise'] == true;
      if (!mounted) return;
      await dialog<void>(
        l.diagnostics,
        (c, _) => stack([
          Text('${l.alerts} · ${allowed == true ? l.on : l.off}'),
          Text(
            '${l.scheduled} · ${NumberFormat.decimalPattern(lang).format(life.desiredAlarms().length)}',
            style: const TextStyle(
              fontFeatures: [FontFeature.tabularFigures()],
            ),
          ),
          Text('${l.quiet} · ${paused ? l.on : l.off}'),
          Text('${l.alarmAccess} · ${access ? l.on : l.off}'),
          Text(exact ? l.precise : l.inexact),
          if (!access && d['precise'] == true && d['age'] == 'adult')
            OutlinedButton(
              onPressed: requestAlarmAccess,
              child: Text(l.alarmAccess),
            ),
          Text(l.delay),
          btn(l.copyReport, () async {
            try {
              final report = [
                'My Muslim Life Android',
                'Notifications: ${allowed == true}',
                exact ? 'Mode: selective' : 'Mode: inexact',
                'Local storage: open',
              ].join('\n');
              await Clipboard.setData(ClipboardData(text: report));
              if (c.mounted) Navigator.pop(c);
              if (mounted) msg(l.copied);
            } catch (_) {
              if (mounted) msg(l.error);
            }
          }),
          OutlinedButton(
            onPressed: () async {
              try {
                await native.invokeMethod('settings');
              } catch (_) {
                if (mounted) msg(l.unavailable);
              }
            },
            child: Text(l.notificationSettings),
          ),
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
      if (await native.invokeMethod<bool>('test', {
                'mode': mode,
                'body': life.body,
              }) !=
              true &&
          mounted)
        msg(l.denied);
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
            if (!snapshot.hasData) return const LinearProgressIndicator();
            if (snapshot.data == true)
              return Text('${l.alarmAccess} · ${l.on}');
            return link(
              l.alarmAccess,
              Icons.alarm,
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
    link(
      l.checkAlert,
      Icons.notifications_active_outlined,
      () => testAlert(d['channel'] ?? 0),
    ),
    link(l.diagnostics, Icons.health_and_safety_outlined, diagnose),
  ];
  Future<void> prayerDetails(int i, DateTime date) async {
    final p = prayers[i];
    final start = agenda.prayer(p, date),
        mosque = agenda.prayer('mosque$p', date);
    bool enabled = d['alerts'].contains(p);
    int channel = d['channels']?[p] ?? d['channel'] ?? 0;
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
          '${l.mosque} · ${time(mosque)}',
          style: const TextStyle(
            fontSize: 16,
            fontFeatures: [FontFeature.tabularFigures()],
          ),
        ),
        if (start != null) ...[
          toggle(l.alerts, enabled, (v) => set(() => enabled = v)),
          if (enabled) ...[
            choices(channelLabels, channel, (v) => set(() => channel = v)),
            TextButton(
              onPressed: () => testAlert(channel),
              child: Text(l.checkAlert),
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
    });
  }
}
