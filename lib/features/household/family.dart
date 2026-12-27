part of '../../main.dart';

extension Family on Home {
  Future<bool> gate({bool replace = false}) async {
    if (authPending) return false;
    authPending = true;
    try {
      return await verifyGuardian(replace);
    } finally {
      authPending = false;
    }
  }

  Future<bool> verifyGuardian(bool replace) async {
    if ((d['lock'] ?? 0) > now.millisecondsSinceEpoch) {
      msg(l.unavailable);
      return false;
    }
    final pin = await input(l.guardian, '', true);
    if (pin == null) return false;
    final salt = replace ? const Uuid().v4() : d['salt'] ?? const Uuid().v4();
    final legacy = d['pinVersion'] == null && d['pin'] != null && !replace;
    final old = legacy
        ? sha256.convert(utf8.encode('$salt:$pin')).toString()
        : null;
    String? digest;
    try {
      digest = await native.invokeMethod<String>('pinDigest', {
        'salt': salt,
        'pin': pin,
      });
    } catch (_) {}
    if (!mounted) return false;
    if (digest == null) {
      msg(l.unavailable);
      return false;
    }
    if (d['pin'] == null || replace) {
      if (await input(l.guardian, '', true) != pin) {
        if (mounted) msg(l.invalid);
        return false;
      }
      return save(
        (x) => x
          ..['pinVersion'] = 2
          ..['pin'] = digest
          ..['salt'] = salt,
      );
    }
    if ((old ?? digest) != d['pin']) {
      await save((x) {
        final n = (x['failed'] ?? 0) + 1;
        x['failed'] = n;
        x['lock'] =
            now.millisecondsSinceEpoch +
            1000 * math.min(300, 1 << math.min(9, n.toInt()));
      });
      if (mounted) msg(l.invalid);
      return false;
    }
    return save(
      (x) => x
        ..['pinVersion'] = 2
        ..['pin'] = digest
        ..remove('failed')
        ..remove('lock'),
    );
  }

  Future<void> newChild({bool first = false}) async {
    if (!await gate()) return;
    final name = await input(l.nickname);
    if (name == null) return;
    final chore = await input(l.chores);
    if (chore == null) return;
    await save((x) {
      x['kids'].add({
        'name': name,
        'items': [
          {'title': chore, 'done': false},
        ],
      });
      if (first) {
        x['kid'] = x['kids'].length - 1;
        x['stage'] = 2;
      }
    });
  }

  List<Widget> family() => [
    ReadingPanel(
      tone: tone(0),
      child: stack([
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            LifeIcon(
              LifeIconId.shield,
              color: LifeTheme.of(context).palette.primary,
            ),
            const SizedBox(width: AppSpace.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Family & Child Mode',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 2),
                  Text(l.local, style: textStyles.bodySmall),
                ],
              ),
            ),
          ],
        ),
        Text(l.privacyInfo, style: textStyles.bodySmall),
      ], gap: AppSpace.sm),
    ),
    if (d['age'] != 'adult')
      panel([
        heading(l.teen),
        Text(l.local),
        const Text(
          'Your prayers, Qur’an, and planner stay private on this device. Guardian child profiles and household invites are adult-only controls.',
        ),
        Text(l.privacyInfo),
      ]),
    if (d['age'] == 'adult') ...[
      const SizedBox(height: AppSpace.xs),
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SectionLabel(l.profile),
          if ((d['kids'] as List).isEmpty)
            ReadingPanel(
              child: stack([
                Row(
                  children: [
                    LifeAvatar(
                      radius: 22,
                      backgroundColor: tone(0),
                      child: LifeIcon(
                        LifeIconId.childCare,
                        color: colors.primary,
                      ),
                    ),
                    const SizedBox(width: AppSpace.md),
                    Expanded(
                      child: Text(
                        'Create a PIN-locked profile with simple daily chores for children.',
                        style: textStyles.bodySmall,
                      ),
                    ),
                  ],
                ),
                btn(l.profile, () => newChild()),
              ], gap: AppSpace.md),
            )
          else
            stack([
              for (final (i, k) in (d['kids'] as List).indexed)
                panel([
                  link(k['name'], LifeIconId.edit, () async {
                    if (!await gate() || !mounted) return;
                    final name = await input(l.nickname, k['name']);
                    if (name != null)
                      await save((x) => x['kids'][i]['name'] = name);
                  }),
                  for (final (j, a) in (k['items'] as List).indexed) ...[
                    link(a['title'], LifeIconId.edit, () async {
                      if (!await gate() || !mounted) return;
                      final value = await input(l.chores, a['title']);
                      if (value != null)
                        await save(
                          (x) => x['kids'][i]['items'][j]['title'] = value,
                        );
                    }),
                    LifeButton(
                      label: l.remove,
                      kind: LifeButtonKind.text,
                      destructive: true,
                      icon: LifeIconId.delete,
                      onPressed: () async {
                        if (await gate() &&
                            await confirm(l.remove, a['title'])) {
                          await save((x) => x['kids'][i]['items'].removeAt(j));
                        }
                      },
                    ),
                  ],
                  Row(
                    children: [
                      Expanded(
                        child: LifeButton(
                          label: l.chores,
                          kind: LifeButtonKind.secondary,
                          icon: LifeIconId.add,
                          onPressed: () async {
                            if (!await gate()) return;
                            final v = await input(l.chores);
                            if (v != null) {
                              await save(
                                (x) => x['kids'][i]['items'].add({
                                  'title': v,
                                  'done': false,
                                }),
                              );
                            }
                          },
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: LifeButton(
                          label: l.child,
                          kind: LifeButtonKind.secondary,
                          onPressed: () async {
                            if (await gate()) {
                              if (mounted) clearLifeNotices(context);
                              await save((x) => x['kid'] = i);
                            }
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  LifeButton(
                    label: l.remove,
                    kind: LifeButtonKind.text,
                    destructive: true,
                    icon: LifeIconId.delete,
                    onPressed: () async {
                      if (await gate() && await confirm(l.remove, k['name'])) {
                        await save((x) => x['kids'].removeAt(i));
                      }
                    },
                  ),
                ]),
              if (d['pin'] != null)
                ReadingPanel(
                  child: link(l.newPin, LifeIconId.key, () async {
                    if (await gate() && mounted) await gate(replace: true);
                  }),
                ),
              btn(l.profile, () => newChild(), variant: BtnVariant.secondary),
            ], gap: AppSpace.md),
        ],
      ),
    ],
    ...circleHubExtras(),
  ];
  Future<void> childDetail(int index) async {
    final rev = life.revision;
    final profile = d['kid'];
    if (profile == null) return;
    final item = d['kids'][profile]['items'][index];
    final changed = await dialog<bool>(
      l.task,
      (c, _) => stack([
        LifeIcon(
          item['done'] ? LifeIconId.localFlorist : LifeIconId.grass,
          size: 64,
        ),
        heading(item['title']),
        btn(
          item['done'] ? l.undo : l.completeTask,
          () => Navigator.pop(c, true),
        ),
      ]),
    );
    if (changed == true && mounted && profile == d['kid'])
      await save((x) {
        validateRevision(rev, life.revision);
        x['kids'][profile]['items'][index]['done'] = !item['done'];
      });
  }

  List<Widget> familyChild() {
    final kid = d['kids'][d['kid']];
    final List items = kid['items'];
    final doneCount = items.where((a) => a['done'] == true).length;
    final digits = NumberFormat.decimalPattern(lang);
    return [
      Semantics(header: true, child: heading(kid['name'])),
      if (items.isNotEmpty)
        panel([
          Text(
            '${digits.format(doneCount)} / ${digits.format(items.length)}',
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              fontFeatures: [FontFeature.tabularFigures()],
            ),
          ),
          LifeProgress(value: doneCount / items.length),
        ]),
      for (final (i, item) in items.indexed)
        panel([
          LifeCheckboxRow(
            contentPadding: EdgeInsets.zero,
            title: Row(
              children: [
                AnimatedSwitcher(
                  duration: Duration(
                    milliseconds: MediaQuery.disableAnimationsOf(context)
                        ? 0
                        : 220,
                  ),
                  child: LifeIcon(
                    item['done'] ? LifeIconId.localFlorist : LifeIconId.grass,
                    key: ValueKey(item['done']),
                    color: colors.primary,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(child: Text(item['title'])),
              ],
            ),
            value: item['done'] == true,
            onChanged: (b) =>
                save((x) => x['kids'][x['kid']]['items'][i]['done'] = b),
          ),
          LifeButton(
            label: l.task,
            kind: LifeButtonKind.text,
            icon: LifeIconId.openInNew,
            onPressed: () => childDetail(i),
          ),
        ], 0),
      if (items.isEmpty)
        panel([
          const Center(child: LifeIcon(LifeIconId.grass, size: 48)),
          Center(child: heading(l.chores)),
        ], 0)
      else if (items.every((a) => a['done']))
        panel([
          const Center(child: LifeIcon(LifeIconId.localFlorist, size: 48)),
          Center(child: heading(l.empty)),
          Text(
            '${digits.format(doneCount)} / ${digits.format(items.length)}',
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontWeight: FontWeight.w800,
              fontFeatures: [FontFeature.tabularFigures()],
            ),
          ),
        ], 0),
      LifeButton(
        label: l.exit,
        kind: LifeButtonKind.secondary,
        icon: LifeIconId.logout,
        onPressed: () async {
          if (await gate()) await save((x) => x.remove('kid'));
        },
      ),
    ];
  }
}
