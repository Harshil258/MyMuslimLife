part of '../../main.dart';

extension Space on Home {
  List<Widget> space() {
    final moods = [l.calm, l.steady, l.tired, l.grateful];
    final current = d['checkin'] as Data?;
    final currentDate = current?['date'] == iso(today);
    final selected = currentDate ? (current?['mood'] as int?) ?? -1 : -1;
    final history = Map<String, dynamic>.from(
      (d['checkins'] as Map?) ?? const {},
    );
    final recent = history.entries.toList()
      ..sort((a, b) => b.key.compareTo(a.key));

    return [
      panel([
        heading(l.checkIn),
        choices(moods, selected, (i) async {
          final key = iso(today);
          await save((x) {
            x['checkin'] = {'date': key, 'mood': i};
            final map = Map<String, dynamic>.from(
              (x['checkins'] as Map?) ?? const {},
            );
            map[key] = i;
            if (map.length > 7) {
              final keys = map.keys.toList()..sort();
              for (final k in keys.take(map.length - 7)) {
                map.remove(k);
              }
            }
            x['checkins'] = map;
          });
        }),
        if (selected >= 0)
          LifeButton(
            label: l.remove,
            kind: LifeButtonKind.secondary,
            onPressed: () => save((x) {
              x.remove('checkin');
              final map = Map<String, dynamic>.from(
                (x['checkins'] as Map?) ?? const {},
              )..remove(iso(today));
              x['checkins'] = map;
            }),
          ),
        for (final entry in recent.take(7))
          if (entry.value is int &&
              (entry.value as int) >= 0 &&
              (entry.value as int) < moods.length)
            Row(
              children: [
                Expanded(child: Text(stamp(date(entry.key)))),
                Text(
                  moods[entry.value as int],
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: LifeTheme.of(context).palette.onSurfaceVariant,
                  ),
                ),
              ],
            ),
        if (selected >= 0 && selected < feelingSupportOptions.length) ...[
          const LifeDivider(),
          Text(
            feelingSupportOptions[selected].gentleNote,
            style: textStyles.bodySmall,
          ),
          LifeButton(
            label: feelingSupportOptions[selected].recommendedActionLabel,
            kind: LifeButtonKind.secondary,
            onPressed: () =>
                go(feelingSupportOptions[selected].recommendedRoute),
          ),
        ],
      ]),
      panel([
        heading('Gratitude & parents care'),
        Text(gratitudePrompts[today.day % gratitudePrompts.length]),
        Wrap(
          spacing: AppSpace.xs,
          runSpacing: AppSpace.xs,
          children: [
            for (final t in parentConnectionTemplates)
              LifeChip(
                label: '+ $t',
                selected: false,
                onTap: () => save((x) {
                  (x['tasks'] as List).add({
                    'id': const Uuid().v4(),
                    'title': t,
                    'mode': 1,
                    'date': iso(today),
                    'minutes': 600,
                    'length': 15,
                    'done': <dynamic>[],
                    'skip': <dynamic>[],
                    'repeat': 0,
                    'interval': 1,
                  });
                }, t),
              ),
          ],
        ),
      ]),
      panel([
        link(
          l.journal,
          LifeIconId.lock,
          () => go('/space/journal'),
          l.journalHint,
        ),
        link(l.quietTimer, LifeIconId.air, () => go('/space/quiet')),
        link(l.appLock, LifeIconId.shield, () => go('/settings')),
      ]),
    ];
  }

  List<Widget> journalList() {
    if (d['appLock'] == true && !journalUnlocked) {
      return [
        panel([
          const Center(child: LifeIcon(LifeIconId.lock, size: 48)),
          Center(child: heading(l.journal)),
          Text(l.journalHint, textAlign: TextAlign.center),
          btn(l.unlock, () async {
            var ok = false;
            try {
              ok = await native.invokeMethod<bool>('auth') == true;
            } catch (_) {}
            if (!mounted) return;
            if (ok) {
              unlockJournal();
            } else {
              msg(l.unavailable);
            }
          }),
        ]),
      ];
    }
    final entries =
        List<Data>.from(
          (d['journal'] as List? ?? const []).map(
            (e) => Map<String, dynamic>.from(e),
          ),
        )..sort(
          (a, b) =>
              (b['updated'] as int? ?? 0).compareTo(a['updated'] as int? ?? 0),
        );
    final q = journalSearch.text.trim().toLowerCase();
    final filtered = q.isEmpty
        ? entries
        : entries.where((e) {
            final t = (e['title'] as String? ?? '').toLowerCase();
            final b = (e['body'] as String? ?? '').toLowerCase();
            final dt = (e['date'] as String? ?? '').toLowerCase();
            return t.contains(q) || b.contains(q) || dt.contains(q);
          }).toList();

    return [
      panel([
        if (entries.isNotEmpty)
          LifeField(
            controller: journalSearch,
            label: l.searchJournal,
            prefixIcon: LifeIconId.search,
            onChanged: setJournalQuery,
          ),
        if (entries.isNotEmpty) btn(l.add, () => go('/space/journal/edit/new')),
        Text(
          l.journalHint,
          style: TextStyle(
            color: LifeTheme.of(context).palette.onSurfaceVariant,
          ),
        ),
      ]),
      if (filtered.isEmpty && entries.isEmpty)
        panel([
          Center(
            child: LifeAvatar(
              radius: 24,
              backgroundColor: tone(0),
              child: LifeIcon(LifeIconId.lock, color: colors.primary),
            ),
          ),
          Center(child: heading(l.journalEmpty)),
          btn(l.add, () => go('/space/journal/edit/new')),
        ])
      else if (filtered.isEmpty)
        panel([
          Center(
            child: LifeAvatar(
              radius: 24,
              backgroundColor: tone(1),
              child: LifeIcon(LifeIconId.searchOff, color: colors.secondary),
            ),
          ),
          Center(child: heading(l.journalEmpty)),
          Text('${l.searchJournal} · ${journalSearch.text.trim()}'),
          LifeButton(
            label: l.cancel,
            kind: LifeButtonKind.secondary,
            onPressed: () {
              journalSearch.clear();
              setJournalQuery('');
            },
          ),
        ])
      else
        for (final e in filtered)
          panel([
            LifeRow(
              contentPadding: EdgeInsets.zero,
              leading: LifeIcon(LifeIconId.lock, color: colors.primary),
              title: Text(
                (e['title'] as String?)?.trim().isNotEmpty == true
                    ? e['title'] as String
                    : (e['date'] as String? ?? ''),
              ),
              subtitle: Text(
                '${e['date'] ?? ''}${(e['body'] as String? ?? '').isNotEmpty ? ' · ${(e['body'] as String).split('\n').first}' : ''}',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              onTap: () => go('/space/journal/edit/${e['id']}'),
              trailing: LifeIconButton(
                tooltip: l.remove,
                color: colors.error,
                icon: LifeIconId.delete,
                onPressed: () async {
                  if (!await confirm(
                    l.remove,
                    e['title'] as String? ?? e['date'] as String?,
                  )) {
                    return;
                  }
                  await save((x) {
                    (x['journal'] as List).removeWhere(
                      (row) => row['id'] == e['id'],
                    );
                  });
                },
              ),
            ),
          ]),
    ];
  }

  List<Widget> journalEditor(String id) {
    final entries = (d['journal'] as List? ?? const []);
    final existing = id == 'new'
        ? null
        : entries.cast<Data?>().firstWhere(
            (e) => e?['id'] == id,
            orElse: () => null,
          );
    return [
      JournalEditor(
        key: ValueKey('journal-$id'),
        existing: existing,
        dateText: existing?['date'] as String? ?? iso(today),
        onSave: (title, body) async {
          final entryId = existing?['id'] as String? ?? const Uuid().v4();
          final dateStr = existing?['date'] as String? ?? iso(today);
          return save((x) {
            final list = (x['journal'] ??= <dynamic>[]) as List;
            final item = <String, dynamic>{
              'id': entryId,
              'title': title,
              'body': body,
              'date': dateStr,
              'updated': now.millisecondsSinceEpoch,
            };
            final idx = list.indexWhere((row) => row['id'] == entryId);
            if (idx >= 0) {
              list[idx] = item;
            } else {
              list.add(item);
            }
          });
        },
        onDelete: existing == null
            ? null
            : () async {
                if (!await confirm(
                  l.remove,
                  existing['title'] as String? ?? existing['date'] as String?,
                )) {
                  return false;
                }
                return save((x) {
                  (x['journal'] as List).removeWhere(
                    (row) => row['id'] == existing['id'],
                  );
                });
              },
      ),
    ];
  }

  List<Widget> quietTimer() => [QuietTimer(reducedMotion: d['motion'] == true)];
}

class JournalEditor extends StatefulWidget {
  final Data? existing;
  final String dateText;
  final Future<bool> Function(String title, String body) onSave;
  final Future<bool> Function()? onDelete;

  const JournalEditor({
    required this.existing,
    required this.dateText,
    required this.onSave,
    required this.onDelete,
    super.key,
  });

  @override
  State<JournalEditor> createState() => _JournalEditorState();
}

class _JournalEditorState extends State<JournalEditor> {
  late final titleController = TextEditingController(
    text: widget.existing?['title'] as String? ?? '',
  );
  late final bodyController = TextEditingController(
    text: widget.existing?['body'] as String? ?? '',
  );
  bool saving = false;
  Future<void> submit(Future<bool> Function() operation) async {
    if (saving) return;
    setState(() => saving = true);
    try {
      final completed = await operation();
      if (completed && mounted) {
        // Let the router apply the repository refresh before closing this page.
        await WidgetsBinding.instance.endOfFrame;
        if (mounted && ModalRoute.of(context)?.isCurrent == true) context.pop();
      }
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  @override
  void dispose() {
    titleController.dispose();
    bodyController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final initialTitle = widget.existing?['title'] as String? ?? '';
    final initialBody = widget.existing?['body'] as String? ?? '';
    final dirty =
        titleController.text != initialTitle ||
        bodyController.text != initialBody;

    return PopScope(
      canPop: !saving && !dirty,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop || saving) return;
        final discard = await showLifeDialog<bool>(
          context: context,
          builder: (c) => LifeDialog(
            title: Text(l.discard),
            content: const SizedBox.shrink(),
            actions: [
              LifeButton(
                label: l.cancel,
                kind: LifeButtonKind.text,
                onPressed: () => Navigator.pop(c, false),
              ),
              LifeButton(
                label: l.discard.replaceAll(RegExp(r'[?؟]\s*$'), ''),
                destructive: true,
                onPressed: () => Navigator.pop(c, true),
              ),
            ],
          ),
        );
        if (discard == true && context.mounted) {
          Navigator.of(context).pop();
        }
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ReadingPanel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    const LifeIcon(LifeIconId.lock, size: 18),
                    const SizedBox(width: 8),
                    Expanded(child: Text(widget.dateText)),
                    Semantics(
                      label:
                          '${l.entryText}: ${bodyController.text.trim().length}',
                      child: ExcludeSemantics(
                        child: Text(
                          '${bodyController.text.trim().length}',
                          style: LifeTheme.of(context).text.bodySmall.copyWith(
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                LifeField(
                  controller: titleController,
                  readOnly: saving,
                  onChanged: (_) => setState(() {}),
                  label: l.title,
                ),
                const SizedBox(height: 16),
                LifeField(
                  controller: bodyController,
                  readOnly: saving,
                  onChanged: (_) => setState(() {}),
                  minLines: 5,
                  maxLines: 12,
                  label: l.entryText,
                ),
                const SizedBox(height: 24),
                LifeButton(
                  label: l.save,
                  onPressed: saving || bodyController.text.trim().isEmpty
                      ? null
                      : () => submit(
                          () => widget.onSave(
                            titleController.text.trim(),
                            bodyController.text.trim(),
                          ),
                        ),
                ),
                if (bodyController.text.trim().isEmpty) ...[
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      LifeIcon(
                        LifeIconId.info,
                        size: 18,
                        color: LifeTheme.of(context).palette.onSurfaceVariant,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          '${l.entryText} · ${l.invalid}',
                          style: TextStyle(
                            color: LifeTheme.of(
                              context,
                            ).palette.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
                if (widget.onDelete != null) ...[
                  const SizedBox(height: 24),
                  LifeButton(
                    label: l.remove,
                    kind: LifeButtonKind.secondary,
                    destructive: true,
                    icon: LifeIconId.delete,
                    onPressed: saving ? null : () => submit(widget.onDelete!),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class QuietTimer extends StatefulWidget {
  final bool reducedMotion;
  const QuietTimer({required this.reducedMotion, super.key});

  @override
  State<QuietTimer> createState() => _QuietTimerState();
}

class _QuietTimerState extends State<QuietTimer> {
  static const presets = [1, 3, 5, 10];
  int minutes = 3;
  int remaining = 180;
  bool running = false;
  bool hapticCue = true;
  Timer? timer;

  bool reducedMotionNow() =>
      widget.reducedMotion ||
      (mounted && MediaQuery.disableAnimationsOf(context));

  void selectMinutes(int m) {
    timer?.cancel();
    setState(() {
      minutes = m;
      remaining = m * 60;
      running = false;
    });
  }

  void toggleRun() {
    if (running) {
      timer?.cancel();
      setState(() => running = false);
      return;
    }
    if (remaining <= 0) remaining = minutes * 60;
    setState(() => running = true);
    timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      if (remaining <= 1) {
        timer?.cancel();
        if (hapticCue && !reducedMotionNow()) HapticFeedback.mediumImpact();
        setState(() {
          remaining = 0;
          running = false;
        });
      } else {
        setState(() => remaining--);
      }
    });
  }

  @override
  void dispose() {
    timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final mins = (remaining ~/ 60).toString().padLeft(2, '0');
    final secs = (remaining % 60).toString().padLeft(2, '0');
    final inhale = running && ((remaining % 8) >= 4);
    final reduced =
        widget.reducedMotion || MediaQuery.disableAnimationsOf(context);
    final circleSize = reduced ? 176.0 : (inhale ? 204.0 : 164.0);

    return ReadingPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Stack(
            alignment: Alignment.center,
            children: [
              if (MediaQuery.textScalerOf(context).scale(34) <= 40)
                SizedBox.square(
                  dimension: 204,
                  child: Center(
                    child: AnimatedContainer(
                      duration: reduced
                          ? Duration.zero
                          : const Duration(milliseconds: 900),
                      curve: Curves.easeInOut,
                      width: circleSize,
                      height: circleSize,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: LifeTheme.of(context).palette.primary,
                          width: 2.5,
                        ),
                      ),
                    ),
                  ),
                ),
              Text(
                '$mins:$secs',
                textDirection: TextDirection.ltr,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 34,
                  fontWeight: FontWeight.w800,
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
          if (running)
            Semantics(
              liveRegion: true,
              child: Text(
                inhale ? l.breatheIn : l.breatheOut,
                textAlign: TextAlign.center,
              ),
            ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final p in presets)
                LifeChip(
                  label: p == 1 ? l.oneMinute : '$p ${l.mins}',
                  selected: minutes == p,
                  onTap: () => selectMinutes(p),
                ),
            ],
          ),
          const SizedBox(height: 16),
          LifeSwitchRow(
            contentPadding: EdgeInsets.zero,
            value: hapticCue,
            title: Text(l.haptics),
            onChanged: (v) => setState(() => hapticCue = v),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: LifeButton(
                  label: running ? l.pause : l.start,
                  onPressed: toggleRun,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: LifeButton(
                  label: l.stop,
                  kind: LifeButtonKind.secondary,
                  onPressed: () => selectMinutes(minutes),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
