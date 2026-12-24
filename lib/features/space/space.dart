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
          OutlinedButton(
            onPressed: () => save((x) {
              x.remove('checkin');
              final map = Map<String, dynamic>.from(
                (x['checkins'] as Map?) ?? const {},
              )..remove(iso(today));
              x['checkins'] = map;
            }),
            child: Text(l.remove),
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
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
      ]),
      panel([
        link(
          l.journal,
          Icons.lock_outline,
          () => go('/space/journal'),
          l.journalHint,
        ),
        link(l.quietTimer, Icons.air, () => go('/space/quiet')),
        link(l.appLock, Icons.shield_outlined, () => go('/settings')),
      ]),
    ];
  }

  List<Widget> journalList() {
    if (d['appLock'] == true && !journalUnlocked) {
      return [
        panel([
          const Center(child: Icon(Icons.lock_outline, size: 48)),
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
          TextField(
            controller: journalSearch,
            decoration: InputDecoration(
              labelText: l.searchJournal,
              prefixIcon: const Icon(Icons.search),
            ),
            onChanged: setJournalQuery,
          ),
        if (entries.isNotEmpty) btn(l.add, () => go('/space/journal/edit/new')),
        Text(
          l.journalHint,
          style: TextStyle(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
      ]),
      if (filtered.isEmpty && entries.isEmpty)
        panel([
          Center(
            child: CircleAvatar(
              radius: 24,
              backgroundColor: tone(0),
              child: const Icon(Icons.lock_outline),
            ),
          ),
          Center(child: heading(l.journalEmpty)),
          btn(l.add, () => go('/space/journal/edit/new')),
        ])
      else if (filtered.isEmpty)
        panel([
          Center(
            child: CircleAvatar(
              radius: 24,
              backgroundColor: tone(1),
              child: const Icon(Icons.search_off_outlined),
            ),
          ),
          Center(
            child: heading('${l.searchJournal}: ${journalSearch.text.trim()}'),
          ),
          OutlinedButton(
            style: OutlinedButton.styleFrom(minimumSize: const Size(48, 48)),
            onPressed: () {
              journalSearch.clear();
              setJournalQuery('');
            },
            child: Text(l.cancel),
          ),
        ])
      else
        for (final e in filtered)
          panel([
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.lock_outline),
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
              trailing: IconButton(
                tooltip: l.remove,
                color: Theme.of(context).colorScheme.error,
                constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                icon: const Icon(Icons.delete_outline),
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
        final discard = await showDialog<bool>(
          context: context,
          builder: (c) => AlertDialog(
            title: Text(l.discard),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(c, false),
                child: Text(l.cancel),
              ),
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: Theme.of(c).colorScheme.error,
                  foregroundColor: Theme.of(c).colorScheme.onError,
                ),
                onPressed: () => Navigator.pop(c, true),
                child: Text(l.discard),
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
          Card(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.lock_outline, size: 18),
                      const SizedBox(width: 8),
                      Expanded(child: Text(widget.dateText)),
                      Semantics(
                        label:
                            '${l.entryText}: ${bodyController.text.trim().length}',
                        child: ExcludeSemantics(
                          child: Text(
                            '${bodyController.text.trim().length}',
                            style: Theme.of(context).textTheme.bodySmall
                                ?.copyWith(
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: titleController,
                    readOnly: saving,
                    onChanged: (_) => setState(() {}),
                    decoration: InputDecoration(labelText: l.title),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: bodyController,
                    readOnly: saving,
                    onChanged: (_) => setState(() {}),
                    minLines: 5,
                    maxLines: 12,
                    decoration: InputDecoration(labelText: l.entryText),
                  ),
                  const SizedBox(height: 24),
                  FilledButton(
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(48, 48),
                    ),
                    onPressed: saving || bodyController.text.trim().isEmpty
                        ? null
                        : () => submit(
                            () => widget.onSave(
                              titleController.text.trim(),
                              bodyController.text.trim(),
                            ),
                          ),
                    child: Text(l.save),
                  ),
                  if (bodyController.text.trim().isEmpty) ...[
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Icon(
                          Icons.info_outline,
                          size: 18,
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            '${l.entryText} · ${l.invalid}',
                            style: TextStyle(
                              color: Theme.of(
                                context,
                              ).colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                  if (widget.onDelete != null) ...[
                    const SizedBox(height: 24),
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Theme.of(context).colorScheme.error,
                        side: BorderSide(
                          color: Theme.of(context).colorScheme.error,
                        ),
                        minimumSize: const Size(48, 48),
                      ),
                      onPressed: saving ? null : () => submit(widget.onDelete!),
                      icon: const Icon(Icons.delete_outline),
                      label: Text(l.remove),
                    ),
                  ],
                ],
              ),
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

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Semantics(
                liveRegion: true,
                label: '$mins:$secs',
                // Fixed 204dp footprint: the breathing circle scales
                // inside it, so nothing below reflows each breath.
                child: SizedBox(
                  width: 204,
                  height: 204,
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
                          color: Theme.of(context).colorScheme.primary,
                          width: 2.5,
                        ),
                      ),
                      alignment: Alignment.center,
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: ExcludeSemantics(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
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
                              if (running)
                                Text(
                                  inhale ? l.breatheIn : l.breatheOut,
                                  textAlign: TextAlign.center,
                                )
                              else if (remaining == 0)
                                Text(l.empty, textAlign: TextAlign.center),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final p in presets)
                  ChoiceChip(
                    label: Text(p == 1 ? l.oneMinute : '$p ${l.mins}'),
                    selected: minutes == p,
                    onSelected: (_) => selectMinutes(p),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              value: hapticCue,
              title: Text(l.haptics),
              onChanged: (v) => setState(() => hapticCue = v),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: FilledButton(
                    onPressed: toggleRun,
                    child: Text(running ? l.pause : l.start),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => selectMinutes(minutes),
                    child: Text(l.stop),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
