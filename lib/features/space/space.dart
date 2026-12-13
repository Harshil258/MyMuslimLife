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
            child: Text(l.skip),
          ),
        for (final entry in recent.take(7))
          if (entry.value is int &&
              (entry.value as int) >= 0 &&
              (entry.value as int) < moods.length)
            Text('${entry.key} · ${moods[entry.value as int]}'),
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
          Text(l.journalHint),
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
        TextField(
          controller: journalSearch,
          decoration: InputDecoration(
            labelText: l.searchJournal,
            prefixIcon: const Icon(Icons.search),
          ),
          onChanged: setJournalQuery,
        ),
        btn(l.add, () => go('/space/journal/edit/new')),
        Text(l.journalHint),
      ]),
      if (filtered.isEmpty)
        panel([Text(l.journalEmpty)])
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
          await save((x) {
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
          if (mounted) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (mounted) context.pop();
            });
          }
        },
        onDelete: existing == null
            ? null
            : () async {
                if (!await confirm(
                  l.remove,
                  existing['title'] as String? ?? existing['date'] as String?,
                )) {
                  return;
                }
                await save((x) {
                  (x['journal'] as List).removeWhere(
                    (row) => row['id'] == existing['id'],
                  );
                });
                if (mounted) {
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    if (mounted) context.pop();
                  });
                }
              },
      ),
    ];
  }

  List<Widget> quietTimer() => [QuietTimer(reducedMotion: d['motion'] == true)];
}

class JournalEditor extends StatefulWidget {
  final Data? existing;
  final String dateText;
  final Future<void> Function(String title, String body) onSave;
  final Future<void> Function()? onDelete;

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
  bool saved = false;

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
      canPop: saved || !dirty,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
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
                onPressed: () => Navigator.pop(c, true),
                child: Text(l.next),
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
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.lock_outline, size: 18),
                      const SizedBox(width: 8),
                      Expanded(child: Text(widget.dateText)),
                      Text(
                        '${bodyController.text.trim().length}',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: titleController,
                    onChanged: (_) => setState(() {}),
                    decoration: InputDecoration(labelText: l.title),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: bodyController,
                    onChanged: (_) => setState(() {}),
                    minLines: 5,
                    maxLines: 12,
                    decoration: InputDecoration(labelText: l.entryText),
                  ),
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: saving || bodyController.text.trim().isEmpty
                        ? null
                        : () async {
                            setState(() {
                              saving = true;
                              saved = true;
                            });
                            try {
                              await widget.onSave(
                                titleController.text.trim(),
                                bodyController.text.trim(),
                              );
                            } catch (_) {
                              if (mounted) setState(() => saved = false);
                              rethrow;
                            } finally {
                              if (mounted) setState(() => saving = false);
                            }
                          },
                    child: Text(l.save),
                  ),
                  if (widget.onDelete != null) ...[
                    const SizedBox(height: 8),
                    OutlinedButton(
                      onPressed: saving ? null : widget.onDelete,
                      child: Text(l.remove),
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
        if (hapticCue && !widget.reducedMotion) HapticFeedback.mediumImpact();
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
    final circleSize = widget.reducedMotion ? 176.0 : (inhale ? 204.0 : 164.0);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Semantics(
                liveRegion: true,
                label: '$mins:$secs',
                child: AnimatedContainer(
                  duration: widget.reducedMotion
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
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            '$mins:$secs',
                            style: const TextStyle(
                              fontFamily: 'Editorial',
                              fontSize: 34,
                            ),
                          ),
                          if (running)
                            Text(inhale ? l.breatheIn : l.breatheOut),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 8,
              children: [
                for (final p in presets)
                  ChoiceChip(
                    label: Text('$p ${l.mins}'),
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
                const SizedBox(width: 12),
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
