part of '../../main.dart';

extension DailyAyahUi on Home {
  Widget dailyAyahCard() {
    final offset = (d['dailyAyahOffset'] as int?) ?? 0;
    final ref = dailyAyahFor(today, offset: offset);
    final key = '${ref.$1}:${ref.$2}';
    final readToday =
        d['dailyAyahReadDate'] == iso(today) && d['dailyAyahReadKey'] == key;
    final bookmarked = ((d['quranBookmarks'] as List?) ?? const []).contains(
      key,
    );
    final transLang =
        (d['quranTrans'] as String?) ??
        switch (lang) {
          'ur' => 'ur',
          'hi' => 'hi',
          'bn' => 'bn',
          _ => 'en',
        };
    return _DailyAyahCard(
      surah: ref.$1,
      ayah: ref.$2,
      transLang: transLang,
      readToday: readToday,
      bookmarked: bookmarked,
      onNext: () => save((x) => x['dailyAyahOffset'] = offset + 1, null, false),
      onReadSurah: () {
        save(
          (x) => EngagementEngine.recordEvent(
            x,
            type: FunnelEventType.opened,
            topic: LearningTopic.quranAyah,
            at: now,
            ref: key,
          ),
          null,
          false,
        );
        go('/tools/quran/${ref.$1}?ayah=${ref.$2}');
      },
      onToggleBookmark: (name) => save(
        (x) {
          final list = (x['quranBookmarks'] ??= <dynamic>[]) as List;
          final adding = !list.contains(key);
          if (adding) {
            list.add(key);
            EngagementEngine.recordEvent(
              x,
              type: FunnelEventType.reactedSaved,
              topic: LearningTopic.quranAyah,
              at: now,
              ref: key,
            );
          } else {
            list.remove(key);
          }
        },
        bookmarked ? 'Removed bookmark $key' : 'Saved $name $key',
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
            ref: key,
          ),
          null,
          false,
        );
        if (mounted) msg(l.copied);
      },
      onMarkRead: (name) {
        if (readToday) return;
        HapticFeedback.lightImpact();
        save(
          (x) {
            x['dailyAyahReadDate'] = iso(today);
            x['dailyAyahReadKey'] = key;
            EngagementEngine.recordEvent(
              x,
              type: FunnelEventType.completed,
              topic: LearningTopic.quranAyah,
              at: now,
              ref: key,
            );
          },
          'Read · $name $key',
          false,
        );
      },
    );
  }
}

class _DailyAyahCard extends StatefulWidget {
  const _DailyAyahCard({
    required this.surah,
    required this.ayah,
    required this.transLang,
    required this.readToday,
    required this.bookmarked,
    required this.onNext,
    required this.onReadSurah,
    required this.onToggleBookmark,
    required this.onCopy,
    required this.onMarkRead,
  });

  final int surah;
  final int ayah;
  final String transLang;
  final bool readToday;
  final bool bookmarked;
  final VoidCallback onNext;
  final VoidCallback onReadSurah;
  final ValueChanged<String> onToggleBookmark;
  final ValueChanged<String> onCopy;
  final ValueChanged<String> onMarkRead;

  @override
  State<_DailyAyahCard> createState() => _DailyAyahCardState();
}

class _DailyAyahCardState extends State<_DailyAyahCard> {
  late Future<(SurahMeta, String, String?)> _future = _load();

  @override
  void didUpdateWidget(_DailyAyahCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.surah != widget.surah ||
        oldWidget.ayah != widget.ayah ||
        oldWidget.transLang != widget.transLang) {
      _future = _load();
    }
  }

  Future<(SurahMeta, String, String?)> _load() async {
    final metas = await QuranRepository.loadMeta();
    final meta = metas[widget.surah - 1];
    final ar = await QuranRepository.loadEdition('ar');
    final arText = ar.ayahsOf(widget.surah)[widget.ayah - 1];
    String? trText;
    if (widget.transLang != 'none') {
      final tr = await QuranRepository.loadEdition(widget.transLang);
      trText = tr.ayahsOf(widget.surah)[widget.ayah - 1];
    }
    return (meta, arText, trText);
  }

  @override
  Widget build(BuildContext context) {
    final theme = LifeTheme.of(context);
    final colors = theme.palette;

    return FutureBuilder<(SurahMeta, String, String?)>(
      future: _future,
      builder: (context, snap) {
        final data = snap.data;
        if (data == null) return const SizedBox.shrink();
        final (meta, arText, trText) = data;
        final trRtl = widget.transLang == 'ur';
        final trFont = switch (widget.transLang) {
          'ur' => 'Noto Naskh Arabic',
          'hi' => 'Noto Sans Devanagari',
          'bn' => 'Noto Sans Bengali',
          _ => 'Manrope',
        };

        return ReadingPanel(
          inset: AppSpace.md,
          tone: widget.readToday ? colors.primaryContainer : colors.surface,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpace.sm,
            children: [
              Row(
                children: [
                  LifeIcon(
                    LifeIconId.menuBook,
                    size: 18,
                    color: colors.secondary,
                  ),
                  const SizedBox(width: AppSpace.xs),
                  Expanded(
                    child: Text(
                      'Daily Ayah · ${meta.englishName} ${widget.surah}:${widget.ayah}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.text.labelLarge.copyWith(
                        color: colors.secondary,
                      ),
                    ),
                  ),
                  LifeIconButton(
                    tooltip: widget.bookmarked
                        ? 'Remove bookmark'
                        : 'Save ayah',
                    icon: widget.bookmarked
                        ? LifeIconId.checkCircleFilled
                        : LifeIconId.pushPin,
                    size: 20,
                    color: widget.bookmarked
                        ? colors.secondary
                        : colors.onSurfaceVariant,
                    onPressed: () => widget.onToggleBookmark(meta.englishName),
                  ),
                  LifeIconButton(
                    tooltip: 'Next ayah',
                    icon: LifeIconId.refresh,
                    size: 20,
                    color: colors.onSurfaceVariant,
                    onPressed: widget.onNext,
                  ),
                ],
              ),
              Text(
                arText,
                textDirection: TextDirection.rtl,
                textAlign: TextAlign.right,
                maxLines: 4,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontFamily: 'Noto Naskh Arabic',
                  fontSize: 21,
                  height: 1.9,
                  color: widget.readToday
                      ? colors.onPrimaryContainer
                      : colors.onSurface,
                ),
              ),
              if (trText != null)
                Text(
                  trText,
                  textDirection: trRtl ? TextDirection.rtl : TextDirection.ltr,
                  textAlign: trRtl ? TextAlign.right : TextAlign.left,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: trFont,
                    fontFamilyFallback: LifeTextStyles.fallbackFamilies,
                    fontSize: AppType.bodySmall,
                    height: trRtl ? 1.85 : 1.5,
                    color: widget.readToday
                        ? colors.onPrimaryContainer
                        : colors.onSurfaceVariant,
                  ),
                ),
              Wrap(
                spacing: AppSpace.xs,
                runSpacing: AppSpace.sm,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  LifeButton(
                    label: widget.readToday ? 'Read today' : 'Mark read',
                    kind: widget.readToday
                        ? LifeButtonKind.secondary
                        : LifeButtonKind.primary,
                    minHeight: 48,
                    icon: widget.readToday
                        ? LifeIconId.checkCircleFilled
                        : LifeIconId.check,
                    onPressed: () => widget.onMarkRead(meta.englishName),
                  ),
                  LifeButton(
                    label: 'Read Surah',
                    kind: LifeButtonKind.text,
                    minHeight: 48,
                    onPressed: widget.onReadSurah,
                  ),
                  LifeIconButton(
                    tooltip: 'Copy ayah',
                    icon: LifeIconId.copy,
                    size: 20,
                    color: colors.onSurfaceVariant,
                    onPressed: () {
                      final key = '${widget.surah}:${widget.ayah}';
                      final buf = StringBuffer()..writeln(arText);
                      if (trText != null) buf.writeln(trText);
                      buf.writeln('— ${meta.englishName} $key');
                      widget.onCopy(buf.toString().trim());
                    },
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}
