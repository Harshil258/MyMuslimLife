part of '../../main.dart';

/// Offline Hifz revision tracker (Sabaq / Sabqi / Manzil).
/// Pain solved (research §1, §7, §8): forgetting & revision scheduling,
/// with zero harsh streak penalties.
extension HifzUi on Home {
  List<Widget> hifzPlanner() {
    final entries = List<Data>.from(
      ((d['hifz'] as List?) ?? const []).map(
        (e) => Map<String, dynamic>.from(e as Map),
      ),
    );
    const stages = ['Sabaq (New)', 'Sabqi (Recent)', 'Manzil (Cycle)'];

    Future<void> addEntry() async {
      String label = '';
      String note = '';
      int stage = 0;
      final ok = await dialog<bool>(
        'Add revision block',
        (c, update) => stack([
          LifeField(
            label: 'Surah / Juz / Ayah range',
            hintText: 'e.g. Al-Mulk 1–10',
            onChanged: (v) => label = v.trim(),
          ),
          choices(stages, stage, (i) => update(() => stage = i)),
          LifeField(
            label: 'Notes (mistakes / focus)',
            maxLines: 3,
            onChanged: (v) => note = v.trim(),
          ),
          btn(l.save, () {
            if (label.isNotEmpty) Navigator.pop(c, true);
          }),
        ]),
      );
      if (ok != true || label.isEmpty) return;
      await save((x) {
        final list = (x['hifz'] ??= <dynamic>[]) as List;
        list.add({
          'id': const Uuid().v4(),
          'label': label,
          'stage': stage,
          'note': note,
          'reviews': 0,
          'lastReviewed': null,
        });
      });
    }

    return [
      ReadingPanel(
        tone: tone(0),
        child: stack([
          heading('Hifz revision'),
          Text(
            'Track Sabaq (new), Sabqi (recent), and Manzil (cycle) privately on your device. Revision comes before adding new lines.',
            style: LifeTheme.of(context).text.bodySmall,
          ),
          btn('Add revision block', addEntry),
        ], gap: AppSpace.sm),
      ),
      if (entries.isEmpty)
        emptyState(
          icon: LifeIconId.menuBook,
          title: 'No revision blocks yet',
          message: 'Start small — one short Surah or half a page.',
          actionLabel: 'Add revision block',
          onAction: addEntry,
        )
      else
        for (final (idx, item) in entries.indexed)
          ReadingPanel(
            child: stack([
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item['label'] as String? ?? '',
                          style: const TextStyle(
                            fontSize: AppType.title,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          '${stages[((item['stage'] as int?) ?? 0).clamp(0, 2)]} · Reviewed ${item['reviews'] ?? 0}×'
                          '${item['lastReviewed'] != null ? ' · ${item['lastReviewed']}' : ''}',
                          style: LifeTheme.of(context).text.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  LifeIconButton(
                    tooltip: l.remove,
                    icon: LifeIconId.delete,
                    color: colors.error,
                    onPressed: () async {
                      if (!await confirm(l.remove, item['label'] as String?)) {
                        return;
                      }
                      await save((x) => (x['hifz'] as List).removeAt(idx));
                    },
                  ),
                ],
              ),
              if ((item['note'] as String? ?? '').isNotEmpty)
                Text(
                  item['note'] as String,
                  style: TextStyle(color: colors.onSurfaceVariant),
                ),
              LifeButton(
                label: item['lastReviewed'] == iso(today)
                    ? 'Reviewed today'
                    : 'Mark reviewed today',
                kind: item['lastReviewed'] == iso(today)
                    ? LifeButtonKind.secondary
                    : LifeButtonKind.primary,
                icon: item['lastReviewed'] == iso(today)
                    ? LifeIconId.checkCircleFilled
                    : LifeIconId.check,
                onPressed: () => save(
                  (x) {
                    final list = List<dynamic>.from(
                      (x['hifz'] as List?) ?? const [],
                    );
                    final row = Map<String, dynamic>.from(list[idx] as Map);
                    final alreadyToday = row['lastReviewed'] == iso(today);
                    row['lastReviewed'] = iso(today);
                    row['reviews'] = ((row['reviews'] as int?) ?? 0) + 1;
                    list[idx] = row;
                    x['hifz'] = list;
                    if (!alreadyToday) {
                      EngagementEngine.recordEvent(
                        x,
                        type: FunnelEventType.completed,
                        topic: LearningTopic.hifzReview,
                        at: now,
                        ref: row['id'] as String?,
                      );
                    }
                  },
                  null,
                  false,
                ),
              ),
            ], gap: AppSpace.sm),
          ),
    ];
  }
}
