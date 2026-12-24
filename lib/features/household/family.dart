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
    panel([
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
              l.local,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
      Text(l.privacyInfo),
    ]),
    if (d['age'] != 'adult')
      panel([
        heading(l.teen),
        Text(l.local),
        Text(l.privacyInfo),
        Text(l.unavailable),
      ]),
    panel([link(l.lists, Icons.list, () => go('/plan/lists'))], 1),
    if (d['age'] == 'adult') ...[
      heading(l.profile),
      if ((d['kids'] as List).isEmpty)
        panel([
          Center(
            child: CircleAvatar(
              radius: 24,
              backgroundColor: tone(0),
              child: const Icon(Icons.child_care_outlined),
            ),
          ),
          Center(child: heading(l.profile)),
          Text(l.local, textAlign: TextAlign.center),
          btn(l.profile, () => newChild()),
        ])
      else
        btn(l.profile, () => newChild()),
      if (d['pin'] != null)
        link(l.newPin, Icons.key, () async {
          if (await gate() && mounted) await gate(replace: true);
        }),
      for (final (i, k) in (d['kids'] as List).indexed)
        panel([
          link(k['name'], Icons.edit_outlined, () async {
            if (!await gate() || !mounted) return;
            final name = await input(l.nickname, k['name']);
            if (name != null) await save((x) => x['kids'][i]['name'] = name);
          }),
          for (final (j, a) in (k['items'] as List).indexed) ...[
            link(a['title'], Icons.edit_outlined, () async {
              if (!await gate() || !mounted) return;
              final value = await input(l.chores, a['title']);
              if (value != null)
                await save((x) => x['kids'][i]['items'][j]['title'] = value);
            }),
            TextButton.icon(
              style: TextButton.styleFrom(
                foregroundColor: Theme.of(context).colorScheme.error,
                minimumSize: const Size(48, 48),
              ),
              onPressed: () async {
                if (await gate() && await confirm(l.remove, a['title']))
                  await save((x) => x['kids'][i]['items'].removeAt(j));
              },
              icon: const Icon(Icons.delete_outline),
              label: Text(l.remove),
            ),
          ],
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(48, 48),
                  ),
                  onPressed: () async {
                    if (!await gate()) return;
                    final v = await input(l.chores);
                    if (v != null)
                      await save(
                        (x) => x['kids'][i]['items'].add({
                          'title': v,
                          'done': false,
                        }),
                      );
                  },
                  icon: const Icon(Icons.add_rounded),
                  label: Text(l.chores),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(48, 48),
                  ),
                  onPressed: () async {
                    if (await gate()) {
                      if (mounted)
                        ScaffoldMessenger.of(context).removeCurrentSnackBar();
                      await save((x) => x['kid'] = i);
                    }
                  },
                  child: Text(l.child),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          TextButton.icon(
            style: TextButton.styleFrom(
              foregroundColor: Theme.of(context).colorScheme.error,
              minimumSize: const Size(48, 48),
            ),
            onPressed: () async {
              if (await gate() && await confirm(l.remove, k['name']))
                await save((x) => x['kids'].removeAt(i));
            },
            icon: const Icon(Icons.delete_outline),
            label: Text(l.remove),
          ),
        ]),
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
        Icon(item['done'] ? Icons.local_florist : Icons.grass, size: 64),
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
          LinearProgressIndicator(value: doneCount / items.length),
        ]),
      for (final (i, item) in items.indexed)
        panel([
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(item['title']),
            secondary: AnimatedSwitcher(
              duration: Duration(
                milliseconds: MediaQuery.disableAnimationsOf(context) ? 0 : 220,
              ),
              child: Icon(
                item['done'] ? Icons.local_florist : Icons.grass,
                key: ValueKey(item['done']),
              ),
            ),
            value: item['done'],
            onChanged: (b) =>
                save((x) => x['kids'][x['kid']]['items'][i]['done'] = b),
          ),
          TextButton.icon(
            icon: const Icon(Icons.open_in_new),
            onPressed: () => childDetail(i),
            label: Text(l.task),
          ),
        ], 0),
      if (items.isEmpty)
        panel([
          const Center(child: Icon(Icons.grass, size: 48)),
          Center(child: heading(l.chores)),
        ], 0)
      else if (items.every((a) => a['done']))
        panel([
          const Center(child: Icon(Icons.local_florist, size: 48)),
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
      OutlinedButton.icon(
        style: OutlinedButton.styleFrom(minimumSize: const Size(48, 48)),
        onPressed: () async {
          if (await gate()) await save((x) => x.remove('kid'));
        },
        icon: const Icon(Icons.logout_outlined),
        label: Text(l.exit),
      ),
    ];
  }
}
