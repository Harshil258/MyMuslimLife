part of '../../main.dart';

extension AdhkarUi on Home {
  static const duaKeywords = <int, List<String>>{
    27: [
      'morning',
      'evening',
      'subah',
      'shaam',
      'gratitude',
      'shukr',
      'صبح',
      'شام',
      'شکر',
      'सुबह',
      'शाम',
      'शुक्र',
    ],
    28: [
      'sleep',
      'night',
      'neend',
      'sona',
      'raat',
      'نیند',
      'سونا',
      'रात',
      'नींद',
    ],
    1: ['wake', 'waking', 'subah', 'uthna', 'जागना', 'उठना'],
    10: ['leave', 'exit', 'home', 'ghar', 'سفر', 'निकलना'],
    11: ['enter', 'home', 'ghar', 'داخل', 'घर'],
    13: ['mosque', 'masjid', 'مسجد', 'मस्जिद'],
    14: ['mosque', 'masjid', 'مسجد', 'मस्जिद'],
    25: ['after prayer', 'salah', 'namaz', 'نماز', 'नमाज़'],
    26: [
      'istikhara',
      'guidance',
      'decision',
      'marriage',
      'nikah',
      'job',
      'استخارہ',
      'مشورہ',
      'نکاح',
      'शादी',
      'निर्णय',
      'फ़ैसला',
    ],
    34: [
      'anxiety',
      'worry',
      'grief',
      'stress',
      'loss',
      'exam',
      'job',
      'fikr',
      'gham',
      'pareshani',
      'imtihan',
      'فکر',
      'غم',
      'پریشانی',
      'امتحان',
      'चिंता',
      'परीक्षा',
      'तनाव',
    ],
    35: [
      'hardship',
      'anguish',
      'illness',
      'pain',
      'sickness',
      'mushkil',
      'takleef',
      'bimari',
      'shifa',
      'مشکل',
      'تکلیف',
      'بیماری',
      'شفا',
      'कठिनाई',
      'बीमारी',
    ],
    96: ['travel', 'journey', 'safar', 'سفر', 'सफर', 'यात्रा'],
    129: [
      'forgiveness',
      'repentance',
      'istighfar',
      'taubah',
      'loss',
      'توبہ',
      'استغفار',
      'माफी',
      'क्षमा',
    ],
    130: [
      'dhikr',
      'remembrance',
      'tasbih',
      'gratitude',
      'shukr',
      'ذکر',
      'شکر',
      'ज़िक्र',
    ],
  };

  static List<AdhkarChapter> searchAdhkarChapters(
    List<AdhkarChapter> chapters,
    String query,
  ) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return chapters;
    return chapters.where((c) {
      if (c.title.toLowerCase().contains(q)) return true;
      final tags = duaKeywords[c.id] ?? const [];
      return tags.any((tag) => tag.contains(q) || q.contains(tag));
    }).toList();
  }

  List<Widget> adhkarList() {
    final personal = List<Map<String, dynamic>>.from(
      ((d['personalDuas'] as List?) ?? const []).map(
        (e) => Map<String, dynamic>.from(e as Map),
      ),
    );
    Future<void> addPersonalDua() async {
      var title = '';
      var note = '';
      var folder = 'Family';
      const folders = ['Family', 'Rizq', 'Guidance', 'Gratitude'];
      final ok = await dialog<bool>(
        'Personal dua',
        (c, update) => stack([
          choices(
            folders,
            folders.indexOf(folder),
            (i) => update(() => folder = folders[i]),
          ),
          LifeField(label: 'Title', onChanged: (v) => title = v),
          LifeField(
            label: 'Private note / supplication (on-device)',
            maxLines: 3,
            onChanged: (v) => note = v,
          ),
          btn(l.save, () => Navigator.pop(c, true)),
        ]),
      );
      if (ok != true || title.trim().isEmpty || !mounted) return;
      await save((x) {
        final list = (x['personalDuas'] ??= <dynamic>[]) as List;
        list.add({
          'id': const Uuid().v4(),
          'folder': folder,
          'title': title.trim(),
          'note': note.trim(),
          'archived': false,
        });
      }, 'Personal dua saved');
    }

    return [
      _AdhkarHubView(
        personalDuas: personal,
        onOpenChapter: (id) => go('/tools/adhkar/$id'),
        onAddPersonal: addPersonalDua,
        onToggleArchive: (id) => save(
          (x) {
            final list = (x['personalDuas'] as List? ?? const []);
            for (final item in list) {
              if (item is Map && item['id'] == id) {
                item['archived'] = !(item['archived'] == true);
              }
            }
          },
          null,
          false,
        ),
        onDeletePersonal: (id, title) async {
          if (!await confirm(l.remove, title) || !mounted) return;
          await save((x) {
            (x['personalDuas'] as List?)?.removeWhere(
              (item) => item is Map && item['id'] == id,
            );
          });
        },
      ),
    ];
  }

  List<Widget> adhkarReader(int chapterId) => [
    _AdhkarChapterView(
      chapterId: chapterId,
      onShareCard: shareOfflineCard,
      onCompleted: () => save(
        (x) => EngagementEngine.recordEvent(
          x,
          type: FunnelEventType.completed,
          topic: chapterId == 27 && now.hour >= 15
              ? LearningTopic.adhkarEvening
              : LearningTopic.adhkarMorning,
          at: now,
          ref: 'adhkar:$chapterId',
        ),
        null,
        false,
      ),
      onCopy: (text) async {
        await Clipboard.setData(ClipboardData(text: text));
        await save(
          (x) => EngagementEngine.recordEvent(
            x,
            type: FunnelEventType.reactedShared,
            topic: chapterId == 27 && now.hour >= 15
                ? LearningTopic.adhkarEvening
                : LearningTopic.adhkarMorning,
            at: now,
            ref: 'adhkar:$chapterId',
          ),
          null,
          false,
        );
        if (mounted) msg(l.copied);
      },
    ),
  ];
}

class _AdhkarHubView extends StatefulWidget {
  const _AdhkarHubView({
    required this.personalDuas,
    required this.onOpenChapter,
    required this.onAddPersonal,
    required this.onToggleArchive,
    required this.onDeletePersonal,
  });

  final List<Map<String, dynamic>> personalDuas;
  final ValueChanged<int> onOpenChapter;
  final VoidCallback onAddPersonal;
  final ValueChanged<String> onToggleArchive;
  final void Function(String id, String title) onDeletePersonal;

  @override
  State<_AdhkarHubView> createState() => _AdhkarHubViewState();
}

class _AdhkarHubViewState extends State<_AdhkarHubView> {
  final _search = TextEditingController();
  String _folder = 'All';
  late Future<List<AdhkarChapter>> _future = AdhkarRepository.loadChapters();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = LifeTheme.of(context);
    final colors = theme.palette;

    return FutureBuilder<List<AdhkarChapter>>(
      future: _future,
      builder: (context, snap) {
        if (snap.hasError) {
          return ReadingPanel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: AppSpace.md,
              children: [
                const Text('Unable to load offline Adhkar.'),
                LifeButton(
                  label: 'Retry',
                  onPressed: () =>
                      setState(() => _future = AdhkarRepository.loadChapters()),
                ),
              ],
            ),
          );
        }
        final chapters = snap.data;
        if (chapters == null) {
          return const Padding(
            padding: EdgeInsets.symmetric(vertical: AppSpace.xl),
            child: LifeProgress(value: 0.4, semanticLabel: 'Loading Adhkar'),
          );
        }
        final q = _search.text.trim();
        final filtered = AdhkarUi.searchAdhkarChapters(chapters, q);
        const folders = [
          'All',
          'Family',
          'Rizq',
          'Guidance',
          'Gratitude',
          'Archived',
        ];
        final visiblePersonal = widget.personalDuas.where((item) {
          final isArch = item['archived'] == true;
          if (_folder == 'Archived') return isArch;
          if (isArch) return false;
          if (_folder == 'All') return true;
          return item['folder'] == _folder;
        }).toList();

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpace.md,
          children: [
            LifeField(
              controller: _search,
              label: 'Dua finder (English, Urdu, Roman, Hindi)',
              hintText: 'safar, gham, exam, sleep, चिंता, سفر…',
              prefixIcon: LifeIconId.search,
              onChanged: (_) => setState(() {}),
            ),
            Wrap(
              spacing: AppSpace.sm,
              runSpacing: AppSpace.xs,
              children: [
                for (final quick in [
                  'anxiety',
                  'travel',
                  'illness',
                  'sleep',
                  'istikhara',
                ])
                  LifeChip(
                    label: quick,
                    onTap: () {
                      _search.text = quick;
                      setState(() {});
                    },
                  ),
              ],
            ),
            ReadingPanel(
              inset: AppSpace.md,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (q.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(bottom: AppSpace.sm),
                      child: Text(
                        'Showing verified Hisn al-Muslim chapters only. Additional topic duas await licensed corpus (§7.8).',
                        style: theme.text.bodySmall,
                      ),
                    ),
                  if (filtered.isEmpty)
                    Text(
                      'No matching verified chapter yet for "$q" (§7.8 content gate — no invented text).',
                      style: TextStyle(color: colors.onSurfaceVariant),
                    ),
                  for (final (i, ch) in filtered.indexed) ...[
                    if (i > 0) const LifeDivider(height: 12),
                    LifeRow(
                      contentPadding: const EdgeInsets.symmetric(vertical: 4),
                      leading: ArchIcon(
                        const {27, 28, 1, 25}.contains(ch.id)
                            ? LifeIconId.wbTwilight
                            : LifeIconId.menuBook,
                        color: colors.secondary,
                        background: colors.secondaryContainer,
                      ),
                      title: Text(
                        ch.title,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      subtitle: Text(
                        '${ch.items.length} supplications · Source: ${ch.source}',
                        style: theme.text.bodySmall,
                      ),
                      trailing: LifeIcon(
                        LifeIconId.chevronRight,
                        color: colors.onSurfaceVariant,
                      ),
                      onTap: () => widget.onOpenChapter(ch.id),
                    ),
                  ],
                ],
              ),
            ),
            ReadingPanel(
              inset: AppSpace.md,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: AppSpace.sm,
                children: [
                  Text(
                    'Personal dua list (on-device)',
                    style: theme.text.headlineSmall,
                  ),
                  Wrap(
                    spacing: AppSpace.xs,
                    runSpacing: AppSpace.xs,
                    children: [
                      for (final f in folders)
                        LifeChip(
                          label: f,
                          selected: _folder == f,
                          onTap: () => setState(() => _folder = f),
                        ),
                    ],
                  ),
                  LifeButton(
                    label: 'Add personal dua',
                    kind: LifeButtonKind.secondary,
                    icon: LifeIconId.add,
                    onPressed: widget.onAddPersonal,
                  ),
                  if (visiblePersonal.isEmpty)
                    Text(
                      'No personal duas in "$_folder". Notes stay encrypted on this device.',
                      style: theme.text.bodySmall,
                    )
                  else
                    for (final item in visiblePersonal)
                      LifeRow(
                        contentPadding: const EdgeInsets.symmetric(vertical: 4),
                        title: Text(
                          '${item['title']} (${item['folder']})',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        subtitle: (item['note'] as String? ?? '').isEmpty
                            ? null
                            : Text(
                                item['note'] as String,
                                style: theme.text.bodySmall,
                              ),
                        trailing: Wrap(
                          spacing: 4,
                          children: [
                            LifeIconButton(
                              tooltip: item['archived'] == true
                                  ? 'Restore'
                                  : 'Archive',
                              icon: item['archived'] == true
                                  ? LifeIconId.refresh
                                  : LifeIconId.checklist,
                              onPressed: () =>
                                  widget.onToggleArchive(item['id'] as String),
                            ),
                            LifeIconButton(
                              tooltip: 'Delete',
                              icon: LifeIconId.removeCircle,
                              onPressed: () => widget.onDeletePersonal(
                                item['id'] as String,
                                item['title'] as String? ?? '',
                              ),
                            ),
                          ],
                        ),
                      ),
                ],
              ),
            ),
            Text(
              'Source: ${AdhkarRepository.collectionName} (${AdhkarRepository.collectionSource}). Bundled verbatim offline.',
              style: theme.text.bodySmall,
              textAlign: TextAlign.center,
            ),
          ],
        );
      },
    );
  }
}

class _AdhkarChapterView extends StatefulWidget {
  const _AdhkarChapterView({
    required this.chapterId,
    required this.onCompleted,
    required this.onCopy,
    required this.onShareCard,
  });
  final int chapterId;
  final VoidCallback onCompleted;
  final ValueChanged<String> onCopy;
  final ValueChanged<OfflineShareCard> onShareCard;

  @override
  State<_AdhkarChapterView> createState() => _AdhkarChapterViewState();
}

class _AdhkarChapterViewState extends State<_AdhkarChapterView> {
  final _counts = <int, int>{};
  bool _shortMode = false;
  late Future<List<AdhkarChapter>> _future = AdhkarRepository.loadChapters();

  @override
  Widget build(BuildContext context) {
    final theme = LifeTheme.of(context);
    final colors = theme.palette;

    return FutureBuilder<List<AdhkarChapter>>(
      future: _future,
      builder: (context, snap) {
        final chapters = snap.data;
        if (chapters == null) {
          return const Padding(
            padding: EdgeInsets.symmetric(vertical: AppSpace.xl),
            child: LifeProgress(value: 0.4),
          );
        }
        final chapter = chapters.firstWhere(
          (c) => c.id == widget.chapterId,
          orElse: () => chapters.first,
        );
        final items = _shortMode && chapter.items.length > 3
            ? chapter.items.take(3).toList()
            : chapter.items;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpace.md,
          children: [
            Text(chapter.title, style: theme.text.headlineSmall),
            if (chapter.items.length > 3)
              Wrap(
                spacing: AppSpace.sm,
                children: [
                  LifeChip(
                    label: 'Full (${chapter.items.length})',
                    selected: !_shortMode,
                    onTap: () => setState(() => _shortMode = false),
                  ),
                  LifeChip(
                    label: 'Short (3)',
                    selected: _shortMode,
                    onTap: () => setState(() => _shortMode = true),
                  ),
                ],
              ),
            for (final (idx, item) in items.indexed)
              Builder(
                builder: (_) {
                  final count = _counts[idx] ?? 0;
                  final done = count >= item.repeat;
                  return ReadingPanel(
                    tone: done ? colors.primaryContainer : colors.surface,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      spacing: AppSpace.sm,
                      children: [
                        if (item.arabic.isNotEmpty)
                          Text(
                            item.arabic,
                            textDirection: TextDirection.rtl,
                            textAlign: TextAlign.right,
                            style: TextStyle(
                              fontFamily: 'Noto Naskh Arabic',
                              fontSize: 22,
                              height: 1.95,
                              color: colors.onSurface,
                            ),
                          ),
                        if (item.transliteration.isNotEmpty)
                          Text(
                            item.transliteration,
                            style: theme.text.bodySmall.copyWith(
                              fontStyle: FontStyle.italic,
                              fontSize: AppType.bodySmall,
                            ),
                          ),
                        if (item.english.isNotEmpty)
                          Text(item.english, style: theme.text.bodyMedium),
                        const LifeDivider(),
                        Wrap(
                          alignment: WrapAlignment.spaceBetween,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          spacing: AppSpace.sm,
                          runSpacing: AppSpace.xs,
                          children: [
                            LifeButton(
                              label: done
                                  ? 'Done · $count/${item.repeat}'
                                  : 'Count · $count/${item.repeat}',
                              kind: done
                                  ? LifeButtonKind.secondary
                                  : LifeButtonKind.primary,
                              icon: done
                                  ? LifeIconId.checkCircleFilled
                                  : LifeIconId.touchApp,
                              onPressed: () {
                                HapticFeedback.lightImpact();
                                final next = done ? 0 : count + 1;
                                setState(() {
                                  _counts[idx] = next;
                                });
                                if (!done && next >= item.repeat) {
                                  widget.onCompleted();
                                }
                              },
                            ),
                            LifeIconButton(
                              tooltip: 'Share Dua card',
                              icon: LifeIconId.share,
                              onPressed: () => widget.onShareCard(
                                buildSourcedDuaCard(
                                  title: chapter.title,
                                  arabic: item.arabic,
                                  translation: item.english.isNotEmpty
                                      ? item.english
                                      : item.transliteration,
                                  reference: chapter.source,
                                ),
                              ),
                            ),
                            LifeIconButton(
                              tooltip: 'Copy',
                              icon: LifeIconId.copy,
                              onPressed: () => widget.onCopy(
                                [
                                  item.arabic,
                                  item.transliteration,
                                  item.english,
                                  '— ${chapter.title} (Hisn al-Muslim)',
                                ].where((s) => s.isNotEmpty).join('\n'),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  );
                },
              ),
            Text(
              'Source: ${chapter.source}',
              style: theme.text.bodySmall,
              textAlign: TextAlign.center,
            ),
          ],
        );
      },
    );
  }
}
