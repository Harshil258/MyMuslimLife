part of '../../main.dart';

extension QuranUi on Home {
  List<Widget> quranIndex() {
    final qPlan = recalculateQuranPlan(d, life.clock());
    return [
      ReadingPanel(
        child: stack([
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: AppSpace.sm,
            children: [
              const Text(
                'Flexible reading plan',
                style: TextStyle(fontWeight: FontWeight.w800),
              ),
              Text(
                '~${qPlan.dailyTargetPages} pages/day (${qPlan.daysLeft}d left)',
                style: textStyles.bodySmall.copyWith(color: colors.primary),
              ),
            ],
          ),
          Text(
            'Recalculates from Mushaf page ${qPlan.pagesRead}/${qPlan.totalPages} — missed days adjust gently with zero backlog pressure.',
            style: textStyles.bodySmall,
          ),
          Wrap(
            spacing: AppSpace.xs,
            runSpacing: AppSpace.xs,
            children: [
              for (final days in const [30, 60, 90])
                LifeChip(
                  label: '${days}d pace',
                  selected: qPlan.targetDays == days,
                  onTap: () => save(
                    (x) {
                      x['quranPlan'] = {
                        'totalPages': 604,
                        'targetDays': days,
                        'startIso': iso(life.clock()),
                      };
                    },
                    '${days}d Qur’an plan',
                    false,
                  ),
                ),
              LifeButton(
                label: 'Recalculate from today',
                kind: LifeButtonKind.text,
                onPressed: () => save(
                  (x) {
                    x['quranPlan'] = {
                      'totalPages': 604,
                      'targetDays': qPlan.targetDays,
                      'startIso': iso(life.clock()),
                    };
                  },
                  'Plan refreshed calmly',
                  false,
                ),
              ),
            ],
          ),
        ], gap: AppSpace.xs),
      ),
      _QuranIndexView(
        lastRead: d['quranLastRead'] as Data?,
        bookmarks: ((d['quranBookmarks'] as List?) ?? const []).cast<String>(),
        mushafPage: ((d['mushafPage'] as int?) ?? 1).clamp(1, 604),
        onMushafPageChanged: (page) =>
            save((x) => x['mushafPage'] = page.clamp(1, 604), null, false),
        defaultLang: switch (lang) {
          'ur' => 'ur',
          'hi' => 'hi',
          'bn' => 'bn',
          _ => 'en',
        },
        onOpenSurah: (number, [ayah]) {
          final suffix = ayah != null ? '?ayah=$ayah' : '';
          go('/tools/quran/$number$suffix');
        },
      ),
    ];
  }

  List<Widget> quranReader(int surahNumber) {
    final safeNum = surahNumber.clamp(1, 114);
    final rawAyah = GoRouterState.of(context).uri.queryParameters['ayah'];
    final initialAyah = int.tryParse(rawAyah ?? '');
    final defaultTrans =
        (d['quranTrans'] as String?) ??
        switch (lang) {
          'ur' => 'ur',
          'hi' => 'hi',
          'bn' => 'bn',
          _ => 'en',
        };
    final script = (d['quranScript'] as String?) ?? 'uthmani';
    final sleepTimerMin = (d['quranSleepTimer'] as int?) ?? 0;
    final fontSize = ((d['quranFont'] as num?)?.toDouble()) ?? 26.0;
    final bookmarks = ((d['quranBookmarks'] as List?) ?? const [])
        .cast<String>();
    final notes = Map<String, String>.from(
      ((d['quranNotes'] as Map?) ?? const {}).map(
        (k, v) => MapEntry(k.toString(), v.toString()),
      ),
    );

    return [
      _QuranReaderView(
        surahNumber: safeNum,
        initialAyah: initialAyah,
        initialTranslation: defaultTrans,
        initialScript: script,
        initialSleepTimer: sleepTimerMin,
        initialFontSize: fontSize,
        lastRead: d['quranLastRead'] as Data?,
        bookmarks: bookmarks,
        notes: notes,
        onTranslationChanged: (code) =>
            save((x) => x['quranTrans'] = code, null, false),
        onScriptChanged: (s) => save((x) => x['quranScript'] = s, null, false),
        onSleepTimerChanged: (mins) =>
            save((x) => x['quranSleepTimer'] = mins, null, false),
        onFontSizeChanged: (sz) =>
            save((x) => x['quranFont'] = sz, null, false),
        onEditNote: (key) async {
          final updated = await input('Note ($key)', notes[key] ?? '');
          if (updated == null || !mounted) return;
          await save(
            (x) {
              final map = Map<String, dynamic>.from(
                (x['quranNotes'] as Map?) ?? const {},
              );
              if (updated.trim().isEmpty) {
                map.remove(key);
              } else {
                map[key] = updated.trim();
              }
              x['quranNotes'] = map;
            },
            updated.trim().isEmpty ? null : 'Saved note $key',
            false,
          );
        },
        onMarkLastRead: (surah, ayah, name) => save(
          (x) {
            x['quranLastRead'] = {
              'surah': surah,
              'ayah': ayah,
              'name': name,
              'updated': now.millisecondsSinceEpoch,
            };
            EngagementEngine.recordEvent(
              x,
              type: FunnelEventType.opened,
              topic: LearningTopic.quranAyah,
              at: now,
              ref: '$surah:$ayah',
            );
          },
          '$name · $surah:$ayah',
          false,
        ),
        onToggleBookmark: (key, label) => save(
          (x) {
            final list = List<dynamic>.from(
              (x['quranBookmarks'] as List?) ?? const [],
            );
            if (list.contains(key)) {
              list.remove(key);
            } else {
              list.add(key);
              EngagementEngine.recordEvent(
                x,
                type: FunnelEventType.reactedSaved,
                topic: LearningTopic.quranAyah,
                at: now,
                ref: key,
              );
            }
            x['quranBookmarks'] = list;
          },
          label,
          false,
        ),
        onCopy: (text) async {
          await Clipboard.setData(ClipboardData(text: text));
          await save(
            (x) => EngagementEngine.recordEvent(
              x,
              type: FunnelEventType.reactedShared,
              topic: LearningTopic.quranAyah,
              at: now,
              ref: '$safeNum',
            ),
            null,
            false,
          );
          if (mounted) msg(l.copied);
        },
        onOpenSurah: (num) => context.replace('/tools/quran/$num'),
      ),
    ];
  }
}

class _QuranIndexView extends StatefulWidget {
  const _QuranIndexView({
    required this.lastRead,
    required this.bookmarks,
    required this.mushafPage,
    required this.onMushafPageChanged,
    required this.defaultLang,
    required this.onOpenSurah,
  });

  final Data? lastRead;
  final List<String> bookmarks;
  final int mushafPage;
  final ValueChanged<int> onMushafPageChanged;
  final String defaultLang;
  final void Function(int surah, [int? ayah]) onOpenSurah;

  @override
  State<_QuranIndexView> createState() => _QuranIndexViewState();
}

class _QuranIndexViewState extends State<_QuranIndexView> {
  final _search = TextEditingController();
  int _filter = 0; // 0 All, 1 Meccan, 2 Medinan, 3 Bookmarks
  late Future<List<SurahMeta>> _metaFuture = QuranRepository.loadMeta();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = LifeTheme.of(context);
    final colors = theme.palette;
    final last = widget.lastRead;

    return FutureBuilder<List<SurahMeta>>(
      future: _metaFuture,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return ReadingPanel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: AppSpace.md,
              children: [
                Text(
                  'Could not load offline Quran data.',
                  style: theme.text.titleMedium,
                ),
                LifeButton(
                  label: 'Retry',
                  onPressed: () =>
                      setState(() => _metaFuture = QuranRepository.loadMeta()),
                ),
              ],
            ),
          );
        }
        final all = snapshot.data;
        if (all == null) {
          return const Padding(
            padding: EdgeInsets.symmetric(vertical: AppSpace.xl),
            child: LifeProgress(value: 0.4, semanticLabel: 'Loading Quran'),
          );
        }

        final q = _search.text.trim().toLowerCase();
        final bookmarkedSurahs = {
          for (final b in widget.bookmarks)
            int.tryParse(b.split(':').first) ?? -1,
        };
        final filtered = all.where((s) {
          if (_filter == 1 && s.revelationType != 'Meccan') return false;
          if (_filter == 2 && s.revelationType != 'Medinan') return false;
          if (_filter == 3 && !bookmarkedSurahs.contains(s.number))
            return false;
          if (q.isEmpty) return true;
          return s.number.toString() == q ||
              s.englishName.toLowerCase().contains(q) ||
              s.translationName.toLowerCase().contains(q) ||
              s.arabicName.contains(q);
        }).toList();

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpace.md,
          children: [
            // Resume reading card — promoted above discovery per Before/After case 7.
            if (last != null)
              ReadingPanel(
                tone: colors.primaryContainer,
                inset: AppSpace.md,
                child: LifeRow(
                  contentPadding: EdgeInsets.zero,
                  leading: ArchIcon(
                    LifeIconId.menuBook,
                    color: colors.onPrimaryContainer,
                    background: colors.surface,
                  ),
                  title: Text(
                    'Continue · ${last['name'] ?? 'Surah ${last['surah']}'}',
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      color: colors.onPrimaryContainer,
                    ),
                  ),
                  subtitle: Text(
                    'Ayah ${last['ayah'] ?? 1}',
                    style: TextStyle(color: colors.onPrimaryContainer),
                  ),
                  trailing: LifeIcon(
                    LifeIconId.chevronRight,
                    color: colors.onPrimaryContainer,
                  ),
                  onTap: () => widget.onOpenSurah(
                    (last['surah'] as int?) ?? 1,
                    (last['ayah'] as int?) ?? 1,
                  ),
                ),
              ),

            LifeField(
              controller: _search,
              label: 'Search Surah',
              hintText: 'Al-Fatihah, 36, Yaseen…',
              prefixIcon: LifeIconId.search,
              onChanged: (_) => setState(() {}),
            ),

            ChoiceRow(
              options: const ['All', 'Meccan', 'Medinan', 'Bookmarks'],
              index: _filter,
              select: (i) => setState(() => _filter = i),
            ),

            // Physical Mushaf page tracker + bundled offline pack summary.
            ReadingPanel(
              inset: AppSpace.md,
              child: Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: AppSpace.sm,
                runSpacing: AppSpace.xs,
                children: [
                  Text(
                    'Physical mushaf · Page ${widget.mushafPage} / 604',
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontFeatures: [FontFeature.tabularFigures()],
                    ),
                  ),
                  Wrap(
                    spacing: AppSpace.xs,
                    children: [
                      LifeButton(
                        label: '−1',
                        kind: LifeButtonKind.secondary,
                        onPressed: widget.mushafPage > 1
                            ? () => widget.onMushafPageChanged(
                                widget.mushafPage - 1,
                              )
                            : null,
                      ),
                      LifeButton(
                        label: '+1',
                        kind: LifeButtonKind.secondary,
                        onPressed: widget.mushafPage < 604
                            ? () => widget.onMushafPageChanged(
                                widget.mushafPage + 1,
                              )
                            : null,
                      ),
                    ],
                  ),
                ],
              ),
            ),

            // Single shared surface for open surah rows (low surface cost).
            if (filtered.isEmpty)
              ReadingPanel(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: AppSpace.sm,
                  children: [
                    Text(
                      _filter == 3
                          ? 'No bookmarked Surahs yet. Tap a bookmark icon inside any Surah.'
                          : 'No matching Surahs.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: colors.onSurfaceVariant),
                    ),
                    LifeButton(
                      label: 'Show all 114',
                      kind: LifeButtonKind.secondary,
                      onPressed: () {
                        _search.clear();
                        setState(() => _filter = 0);
                      },
                    ),
                  ],
                ),
              )
            else
              ReadingPanel(
                inset: AppSpace.md,
                child: Column(
                  children: [
                    for (final (idx, s) in filtered.indexed) ...[
                      if (idx > 0) const LifeDivider(height: 12),
                      LifeRow(
                        contentPadding: const EdgeInsets.symmetric(vertical: 4),
                        leading: LifeAvatar(
                          radius: 19,
                          backgroundColor: colors.primaryContainer,
                          child: Text(
                            '${s.number}',
                            style: TextStyle(
                              fontSize: AppType.label,
                              fontWeight: FontWeight.w800,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                              color: colors.onPrimaryContainer,
                            ),
                          ),
                        ),
                        title: Text(
                          s.englishName,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        subtitle: Text(
                          '${s.translationName} · ${s.revelationType} · ${s.ayahCount} ayahs',
                          style: theme.text.bodySmall,
                        ),
                        trailing: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 108),
                          child: Text(
                            s.arabicName,
                            textDirection: TextDirection.rtl,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontFamily: 'Noto Naskh Arabic',
                              fontSize: 18,
                              height: 1.4,
                              color: colors.primary,
                            ),
                          ),
                        ),
                        onTap: () => widget.onOpenSurah(s.number),
                      ),
                    ],
                  ],
                ),
              ),

            // Provenance footer
            Text(
              'Offline text: Tanzil Uthmani Arabic · Saheeh Int. (EN) · Jalandhry (UR) · Nadwi (HI) · Muhiuddin Khan (BN). Verify recitation with a qualified teacher.',
              style: theme.text.bodySmall,
              textAlign: TextAlign.center,
            ),
          ],
        );
      },
    );
  }
}

class _QuranReaderView extends StatefulWidget {
  const _QuranReaderView({
    required this.surahNumber,
    this.initialAyah,
    required this.initialTranslation,
    required this.initialScript,
    required this.initialSleepTimer,
    required this.initialFontSize,
    required this.lastRead,
    required this.bookmarks,
    required this.notes,
    required this.onTranslationChanged,
    required this.onScriptChanged,
    required this.onSleepTimerChanged,
    required this.onFontSizeChanged,
    required this.onMarkLastRead,
    required this.onToggleBookmark,
    required this.onEditNote,
    required this.onCopy,
    required this.onOpenSurah,
  });

  final int surahNumber;
  final int? initialAyah;
  final String initialTranslation;
  final String initialScript;
  final int initialSleepTimer;
  final double initialFontSize;
  final Data? lastRead;
  final List<String> bookmarks;
  final Map<String, String> notes;
  final ValueChanged<String> onTranslationChanged;
  final ValueChanged<String> onScriptChanged;
  final ValueChanged<int> onSleepTimerChanged;
  final ValueChanged<double> onFontSizeChanged;
  final void Function(int surah, int ayah, String name) onMarkLastRead;
  final void Function(String key, String label) onToggleBookmark;
  final ValueChanged<String> onEditNote;
  final ValueChanged<String> onCopy;
  final ValueChanged<int> onOpenSurah;

  @override
  State<_QuranReaderView> createState() => _QuranReaderViewState();
}

class _QuranReaderViewState extends State<_QuranReaderView> {
  late String _trans = widget.initialTranslation;
  late String _script = widget.initialScript;
  late int _sleepTimer = widget.initialSleepTimer;
  late double _fontSize = widget.initialFontSize;
  bool _showOptions = false;
  final _targetAyahKey = GlobalKey();
  bool _didScrollToTarget = false;
  late Future<(SurahMeta, QuranEdition, QuranEdition?)> _loadFuture;

  @override
  void initState() {
    super.initState();
    _loadFuture = _load();
  }

  @override
  void didUpdateWidget(_QuranReaderView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.surahNumber != widget.surahNumber) {
      _didScrollToTarget = false;
      _loadFuture = _load();
    }
  }

  Future<(SurahMeta, QuranEdition, QuranEdition?)> _load() async {
    final metas = await QuranRepository.loadMeta();
    final meta = metas[widget.surahNumber - 1];
    final ar = await QuranRepository.loadEdition('ar');
    final tr = _trans == 'none'
        ? null
        : await QuranRepository.loadEdition(_trans);
    return (meta, ar, tr);
  }

  void _setTranslation(String code) {
    setState(() {
      _trans = code;
      _loadFuture = _load();
    });
    widget.onTranslationChanged(code);
  }

  void _setFontSize(double sz) {
    setState(() => _fontSize = sz);
    widget.onFontSizeChanged(sz);
  }

  void _setScript(String script) {
    setState(() {
      _script = script;
      _didScrollToTarget = false;
    });
    widget.onScriptChanged(script);
  }

  static const _bismillah = 'بِسْمِ ٱللَّهِ ٱلرَّحْمَٰنِ ٱلرَّحِيمِ';

  @override
  Widget build(BuildContext context) {
    final theme = LifeTheme.of(context);
    final colors = theme.palette;

    return FutureBuilder<(SurahMeta, QuranEdition, QuranEdition?)>(
      future: _loadFuture,
      builder: (context, snap) {
        if (snap.hasError) {
          return ReadingPanel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: AppSpace.md,
              children: [
                const Text('Unable to open this Surah offline.'),
                LifeButton(
                  label: 'Retry',
                  onPressed: () => setState(() => _loadFuture = _load()),
                ),
              ],
            ),
          );
        }
        final data = snap.data;
        if (data == null) {
          return const Padding(
            padding: EdgeInsets.symmetric(vertical: AppSpace.xl),
            child: LifeProgress(value: 0.5, semanticLabel: 'Loading Surah'),
          );
        }
        final (meta, arEd, trEd) = data;
        final arAyahs = arEd.ayahsOf(meta.number);
        final trAyahs = trEd?.ayahsOf(meta.number);
        final showBismillah = meta.number != 1 && meta.number != 9;
        final transKeys = QuranRepository.supportedTranslations.keys.toList();
        final fontOptions = [22.0, 26.0, 30.0, 36.0];
        if (widget.initialAyah != null && !_didScrollToTarget) {
          _didScrollToTarget = true;
          WidgetsBinding.instance.addPostFrameCallback((_) {
            final ctx = _targetAyahKey.currentContext;
            if (ctx != null && mounted) {
              Scrollable.ensureVisible(
                ctx,
                duration: const Duration(milliseconds: 280),
                alignment: 0.15,
              );
            }
          });
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpace.md,
          children: [
            // Surah header panel
            ReadingPanel(
              tone: colors.primaryContainer,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                spacing: AppSpace.xs,
                children: [
                  Text(
                    meta.arabicName,
                    textDirection: TextDirection.rtl,
                    style: TextStyle(
                      fontFamily: 'Noto Naskh Arabic',
                      fontSize: 30,
                      height: 1.6,
                      color: colors.onPrimaryContainer,
                    ),
                  ),
                  Text(
                    '${meta.number}. ${meta.englishName} · ${meta.translationName}',
                    style: theme.text.titleMedium.copyWith(
                      color: colors.onPrimaryContainer,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  Text(
                    '${meta.revelationType} · ${meta.ayahCount} ayahs · Juz ${meta.juz}',
                    style: theme.text.bodySmall.copyWith(
                      color: colors.onPrimaryContainer,
                    ),
                  ),
                ],
              ),
            ),

            // Compact reader options toggle so Ayahs appear above the fold!
            ReadingPanel(
              inset: 0,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  LifeRow(
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: AppSpace.md,
                      vertical: 4,
                    ),
                    leading: LifeIcon(
                      LifeIconId.tune,
                      size: 20,
                      color: colors.primary,
                    ),
                    title: Text(
                      '${QuranRepository.supportedTranslations[_trans] ?? _trans} · ${_fontSize.toInt()}pt',
                      style: const TextStyle(
                        fontSize: AppType.bodySmall,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    trailing: LifeIcon(
                      _showOptions
                          ? LifeIconId.arrowUpward
                          : LifeIconId.expandMore,
                      size: 20,
                      color: colors.onSurfaceVariant,
                    ),
                    onTap: () => setState(() => _showOptions = !_showOptions),
                  ),
                  if (_showOptions)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(
                        AppSpace.md,
                        0,
                        AppSpace.md,
                        AppSpace.md,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        spacing: AppSpace.sm,
                        children: [
                          Text('Translation', style: theme.text.labelLarge),
                          ChoiceRow(
                            options: QuranRepository
                                .supportedTranslations
                                .values
                                .toList(),
                            index: transKeys
                                .indexOf(_trans)
                                .clamp(0, transKeys.length - 1),
                            select: (i) => _setTranslation(transKeys[i]),
                          ),
                          Text('Arabic script', style: theme.text.labelLarge),
                          ChoiceRow(
                            options: const ['Uthmani', 'IndoPak layout'],
                            index: _script == 'indopak' ? 1 : 0,
                            select: (i) =>
                                _setScript(i == 1 ? 'indopak' : 'uthmani'),
                          ),
                          if (_script == 'indopak')
                            Text(
                              'Uses looser line height for South Asian reading while awaiting dedicated IndoPak glyph/font corpus (§7.8).',
                              style: theme.text.bodySmall,
                            ),
                          Text(
                            'Audio sleep timer (for Phase 4 packs)',
                            style: theme.text.labelLarge,
                          ),
                          ChoiceRow(
                            options: const ['Off', '15m', '30m', '45m'],
                            index: const [
                              0,
                              15,
                              30,
                              45,
                            ].indexOf(_sleepTimer).clamp(0, 3),
                            select: (i) {
                              final mins = const [0, 15, 30, 45][i];
                              setState(() => _sleepTimer = mins);
                              widget.onSleepTimerChanged(mins);
                            },
                          ),
                          Text('Arabic size', style: theme.text.labelLarge),
                          ChoiceRow(
                            options: const ['22', '26', '30', '36'],
                            index: fontOptions.indexOf(_fontSize).clamp(0, 3),
                            select: (i) => _setFontSize(fontOptions[i]),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),

            if (showBismillah)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: AppSpace.sm),
                child: Text(
                  _bismillah,
                  textDirection: TextDirection.rtl,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: 'Noto Naskh Arabic',
                    fontSize: _fontSize,
                    height: 1.9,
                    color: colors.onSurface,
                  ),
                ),
              ),

            // Ayahs on one calm shared surface (zero per-ayah card tax).
            ReadingPanel(
              inset: AppSpace.md,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (var i = 0; i < arAyahs.length; i++) ...[
                    if (i > 0) const LifeDivider(height: AppSpace.lg),
                    Builder(
                      builder: (_) {
                        final ayahNum = i + 1;
                        final key = '${meta.number}:$ayahNum';
                        final isBookmarked = widget.bookmarks.contains(key);
                        final isLastRead =
                            widget.lastRead?['surah'] == meta.number &&
                            widget.lastRead?['ayah'] == ayahNum;
                        final isTargetAyah = widget.initialAyah == ayahNum;
                        final arabicText = arAyahs[i];
                        final transText = trAyahs != null && i < trAyahs.length
                            ? trAyahs[i]
                            : null;
                        final transRtl = _trans == 'ur';
                        final transFont = switch (_trans) {
                          'ur' => 'Noto Naskh Arabic',
                          'hi' => 'Noto Sans Devanagari',
                          'bn' => 'Noto Sans Bengali',
                          _ => 'Manrope',
                        };

                        return Container(
                          key: isTargetAyah ? _targetAyahKey : null,
                          padding: isTargetAyah
                              ? const EdgeInsets.all(AppSpace.sm)
                              : EdgeInsets.zero,
                          decoration: isTargetAyah
                              ? BoxDecoration(
                                  color: colors.secondaryContainer,
                                  borderRadius: BorderRadius.circular(
                                    AppRadius.sm,
                                  ),
                                )
                              : null,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            spacing: AppSpace.sm,
                            children: [
                              // Arabic ayah text
                              Text(
                                arabicText,
                                textDirection: TextDirection.rtl,
                                textAlign: TextAlign.right,
                                style: TextStyle(
                                  fontFamily: 'Noto Naskh Arabic',
                                  fontSize: _fontSize,
                                  height: _script == 'indopak' ? 2.25 : 2.05,
                                  color: colors.onSurface,
                                ),
                              ),
                              if ((widget.notes[key] ?? '').isNotEmpty)
                                Text(
                                  'Note: ${widget.notes[key]}',
                                  style: theme.text.bodySmall.copyWith(
                                    color: colors.primary,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              if (transText != null)
                                Text(
                                  transText,
                                  textDirection: transRtl
                                      ? TextDirection.rtl
                                      : TextDirection.ltr,
                                  textAlign: transRtl
                                      ? TextAlign.right
                                      : TextAlign.left,
                                  style: TextStyle(
                                    fontFamily: transFont,
                                    fontFamilyFallback:
                                        LifeTextStyles.fallbackFamilies,
                                    fontSize: AppType.body,
                                    height: _trans == 'ur' ? 1.95 : 1.6,
                                    color: colors.onSurfaceVariant,
                                  ),
                                ),
                              // Compact action row per ayah (32dp visual circle inside 48dp hit target!)
                              Row(
                                children: [
                                  LifePressable(
                                    onTap: () => widget.onMarkLastRead(
                                      meta.number,
                                      ayahNum,
                                      meta.englishName,
                                    ),
                                    semanticLabel: isLastRead
                                        ? 'Last read ayah $ayahNum'
                                        : 'Mark ayah $ayahNum as last read',
                                    semanticSelected: isLastRead,
                                    borderRadius: BorderRadius.circular(24),
                                    child: SizedBox(
                                      width: 48,
                                      height: 48,
                                      child: Center(
                                        child: Container(
                                          width: 32,
                                          height: 32,
                                          decoration: BoxDecoration(
                                            shape: BoxShape.circle,
                                            color: isLastRead
                                                ? colors.primaryContainer
                                                : colors.surface,
                                            border: Border.all(
                                              color: isLastRead
                                                  ? colors.primary
                                                  : colors.outlineVariant,
                                            ),
                                          ),
                                          alignment: Alignment.center,
                                          child: Text(
                                            '$ayahNum',
                                            style: TextStyle(
                                              fontSize: AppType.label,
                                              fontWeight: FontWeight.w700,
                                              fontFeatures: const [
                                                FontFeature.tabularFigures(),
                                              ],
                                              color: isLastRead
                                                  ? colors.onPrimaryContainer
                                                  : colors.onSurfaceVariant,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                  const Spacer(),
                                  LifeIconButton(
                                    tooltip: isBookmarked
                                        ? 'Remove bookmark'
                                        : 'Bookmark ayah $ayahNum',
                                    icon: isBookmarked
                                        ? LifeIconId.checkCircleFilled
                                        : LifeIconId.pushPin,
                                    color: isBookmarked
                                        ? colors.secondary
                                        : colors.onSurfaceVariant,
                                    onPressed: () => widget.onToggleBookmark(
                                      key,
                                      isBookmarked
                                          ? 'Removed bookmark $key'
                                          : 'Bookmarked $key',
                                    ),
                                  ),
                                  LifeIconButton(
                                    tooltip: 'Note for ayah $ayahNum',
                                    icon: LifeIconId.edit,
                                    color: (widget.notes[key] ?? '').isNotEmpty
                                        ? colors.primary
                                        : colors.onSurfaceVariant,
                                    onPressed: () => widget.onEditNote(key),
                                  ),
                                  LifeIconButton(
                                    tooltip: 'Copy ayah $ayahNum',
                                    icon: LifeIconId.copy,
                                    color: colors.onSurfaceVariant,
                                    onPressed: () {
                                      final citation = trEd != null
                                          ? '${meta.englishName} $key (${arEd.name} / ${trEd.name})'
                                          : '${meta.englishName} $key (${arEd.name})';
                                      final buf = StringBuffer()
                                        ..writeln(arabicText)
                                        ..writeln(transText ?? '')
                                        ..writeln('— $citation');
                                      widget.onCopy(buf.toString().trim());
                                    },
                                  ),
                                ],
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

            // Prev / Next Surah navigation
            Row(
              children: [
                if (meta.number > 1)
                  Expanded(
                    child: LifeButton(
                      label: 'Prev (${meta.number - 1})',
                      kind: LifeButtonKind.secondary,
                      icon: LifeIconId.chevronLeft,
                      onPressed: () => widget.onOpenSurah(meta.number - 1),
                    ),
                  ),
                if (meta.number > 1 && meta.number < 114)
                  const SizedBox(width: AppSpace.sm),
                if (meta.number < 114)
                  Expanded(
                    child: LifeButton(
                      label: 'Next (${meta.number + 1})',
                      icon: LifeIconId.chevronRight,
                      onPressed: () => widget.onOpenSurah(meta.number + 1),
                    ),
                  ),
              ],
            ),

            // Honest attribution footer
            Text(
              'Arabic: ${arEd.name} (${arEd.identifier})${trEd != null ? ' · Translation: ${trEd.name}' : ''}\nOffline verified asset. Confirm recitation and meanings with a qualified teacher.',
              style: theme.text.bodySmall,
              textAlign: TextAlign.center,
            ),
          ],
        );
      },
    );
  }
}
