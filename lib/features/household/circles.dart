part of '../../main.dart';

extension Circles on Home {
  List<Data> get _circles => List<Data>.from(
    (d['circles'] as List? ?? const []).map(
      (e) => Map<String, dynamic>.from(e),
    ),
  );

  Data? _findCircle(String id) {
    for (final c in _circles) {
      if (c['id'] == id) return c;
    }
    return null;
  }

  void _queueOutbox(
    Data state,
    String circleId,
    String itemId,
    int version,
    Data payload,
  ) {
    final outbox = (state['outbox'] ??= <dynamic>[]) as List;
    outbox.add({
      'opId': const Uuid().v4(),
      'circleId': circleId,
      'itemId': itemId,
      'expectedVersion': version,
      'payload': payload,
      'state': 'pending',
      'retryCount': 0,
    });
  }

  List<Widget> circleHubExtras() {
    final circles = _circles;
    final outboxCount = (d['outbox'] as List? ?? const []).length;
    return [
      if (d['age'] == 'adult') ...[
        panel([
          heading(l.circle),
          Text(
            outboxCount == 0
                ? l.offlineSync
                : '${l.offlineSync} (${NumberFormat.decimalPattern(lang).format(outboxCount)})',
            style: const TextStyle(
              fontFeatures: [FontFeature.tabularFigures()],
            ),
          ),
          link(
            l.createCircle,
            Icons.group_add_outlined,
            () => go('/circle/new'),
          ),
          link(l.invite, Icons.mail_outline, () => go('/circle/invite')),
          link(l.report, Icons.report_outlined, () => go('/circle/report')),
        ]),
        if (circles.isEmpty)
          panel([
            Center(
              child: CircleAvatar(
                radius: 24,
                backgroundColor: tone(0),
                child: const Icon(Icons.groups_outlined),
              ),
            ),
            Center(child: heading(l.circle)),
            Text(l.local, textAlign: TextAlign.center),
            btn(l.createCircle, () => go('/circle/new')),
          ]),
        for (final c in circles)
          panel([
            heading(c['name'] as String? ?? ''),
            if ((c['purpose'] as String? ?? '').isNotEmpty)
              Text(c['purpose'] as String),
            link(
              l.plan,
              Icons.calendar_today_outlined,
              () => go('/circle/${c['id']}/calendar'),
            ),
            link(
              l.lists,
              Icons.checklist,
              () => go('/circle/${c['id']}/lists'),
            ),
            link(
              l.members,
              Icons.people_outline,
              () => go('/circle/${c['id']}/members'),
            ),
          ]),
      ],
    ];
  }

  List<Widget> createCircle() => [
    _CreateCircleForm(
      onCreate: (name, purpose) async {
        final id = const Uuid().v4();
        final created = await save((x) {
          final list = (x['circles'] ??= <dynamic>[]) as List;
          list.add({
            'id': id,
            'name': name,
            'purpose': purpose,
            'members': [
              {'id': 'local-owner', 'name': l.adult, 'role': 'owner'},
            ],
            'events': <dynamic>[],
            'items': <dynamic>[],
            'invites': <dynamic>[],
          });
          _queueOutbox(x, id, id, 1, {'type': 'create_circle', 'name': name});
        });
        if (created && mounted) go('/circle/$id/members');
      },
    ),
  ];

  List<Widget> circleInvite() {
    final circles = _circles;
    return [
      panel([
        Text(l.offlineSync),
        btn('${l.accept} · ${l.invite}', () async {
          final code = await input(l.invite);
          if (code == null || !mounted) return;
          final normalized = code.trim().toUpperCase();
          Data? matchedCircle;
          Data? matchedInvite;
          for (final c in _circles) {
            for (final inv in (c['invites'] as List? ?? const [])) {
              if ((inv['token'] as String? ?? '').toUpperCase() == normalized &&
                  inv['used'] != true &&
                  ((inv['expiresAt'] as int?) ?? 0) >
                      now.millisecondsSinceEpoch) {
                matchedCircle = c;
                matchedInvite = Map<String, dynamic>.from(inv);
                break;
              }
            }
          }
          if (matchedCircle == null || matchedInvite == null) {
            msg(l.invalid);
            return;
          }
          if (!await confirm(
            matchedCircle['name'] as String? ?? l.circle,
            '${l.invite}: $normalized',
          )) {
            return;
          }
          await save((x) {
            final target = (x['circles'] as List).firstWhere(
              (e) => e['id'] == matchedCircle!['id'],
            );
            final inv = (target['invites'] as List).firstWhere(
              (e) => e['token'] == matchedInvite!['token'],
            );
            inv['used'] = true;
            _queueOutbox(x, matchedCircle!['id'] as String, normalized, 1, {
              'type': 'redeem_invite',
              'token': normalized,
            });
          });
        }),
        if (circles.isEmpty)
          OutlinedButton(
            onPressed: () => go('/circle/new'),
            child: Text(l.createCircle),
          )
        else
          for (final c in circles) ...[
            heading(c['name'] as String? ?? ''),
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(minimumSize: const Size(48, 48)),
              icon: const Icon(Icons.mail_outline),
              label: Text('${l.invite} · ${c['name']}'),
              onPressed: () async {
                final token = const Uuid().v4().substring(0, 8).toUpperCase();
                await save((x) {
                  final list = x['circles'] as List;
                  final target = list.firstWhere((e) => e['id'] == c['id']);
                  final invites = (target['invites'] ??= <dynamic>[]) as List;
                  invites.add({
                    'token': token,
                    'expiresAt': now
                        .add(const Duration(days: 2))
                        .millisecondsSinceEpoch,
                    'used': false,
                  });
                  _queueOutbox(x, c['id'] as String, token, 1, {
                    'type': 'create_invite',
                    'token': token,
                  });
                });
              },
            ),
            for (final inv in (c['invites'] as List? ?? const []))
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(
                  inv['token'] as String? ?? '',
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.2,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                ),
                subtitle: Text(
                  inv['used'] == true
                      ? l.unavailable
                      : '${l.until} · ${stamp(DateTime.fromMillisecondsSinceEpoch((inv['expiresAt'] as int?) ?? 0))}',
                ),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  spacing: 8,
                  children: [
                    IconButton(
                      tooltip: MaterialLocalizations.of(
                        context,
                      ).copyButtonLabel,
                      icon: const Icon(Icons.copy_outlined),
                      onPressed: () {
                        Clipboard.setData(
                          ClipboardData(text: inv['token'] as String? ?? ''),
                        );
                        msg(l.copied);
                      },
                    ),
                    IconButton(
                      tooltip: l.remove,
                      color: Theme.of(context).colorScheme.error,
                      constraints: const BoxConstraints(
                        minWidth: 48,
                        minHeight: 48,
                      ),
                      icon: const Icon(Icons.delete_outline),
                      onPressed: () => save((x) {
                        final list = x['circles'] as List;
                        final target = list.firstWhere(
                          (e) => e['id'] == c['id'],
                        );
                        (target['invites'] as List).removeWhere(
                          (e) => e['token'] == inv['token'],
                        );
                      }),
                    ),
                  ],
                ),
              ),
          ],
      ]),
    ];
  }

  List<Widget> circleCalendar(String circleId) {
    final c = _findCircle(circleId);
    if (c == null)
      return [
        panel([
          Center(child: heading(l.unavailable)),
          Text(l.local, textAlign: TextAlign.center),
          OutlinedButton(onPressed: () => go('/circle'), child: Text(l.circle)),
        ]),
      ];
    final allEvents = (c['events'] as List? ?? const []);
    const statuses = ['', 'pending', 'accepted', 'declined'];
    final filterStatus = statuses[circleFilter.clamp(0, statuses.length - 1)];
    final events = filterStatus.isEmpty
        ? allEvents
        : allEvents.where((e) => e['status'] == filterStatus).toList();
    return [
      panel([
        heading(c['name'] as String? ?? ''),
        choices(
          [l.all, l.savedTime, l.accept, l.decline],
          circleFilter,
          setCircleFilter,
        ),
        btn(l.add, () async {
          final title = await input(l.title);
          if (title == null) return;
          final itemId = const Uuid().v4();
          await save((x) {
            final target = (x['circles'] as List).firstWhere(
              (e) => e['id'] == circleId,
            );
            final ev = (target['events'] ??= <dynamic>[]) as List;
            ev.add({
              'id': itemId,
              'title': title,
              'date': iso(today),
              'zone': agenda.zone.name,
              'status': 'pending',
              'version': 1,
            });
            _queueOutbox(x, circleId, itemId, 1, {
              'type': 'create_event',
              'title': title,
            });
          });
        }),
      ]),
      if (events.isEmpty)
        panel([
          Center(
            child: CircleAvatar(
              radius: 24,
              backgroundColor: tone(0),
              child: const Icon(Icons.event_outlined),
            ),
          ),
          Center(child: heading(l.empty)),
        ])
      else
        for (final ev in events)
          panel([
            link(
              ev['title'] as String? ?? '',
              Icons.event_outlined,
              () => go('/circle/$circleId/item/${ev['id']}'),
              '${stamp(date(ev['date'] as String))} · ${ev['zone']} · ${ev['status'] == 'accepted'
                  ? l.accept
                  : ev['status'] == 'declined'
                  ? l.decline
                  : l.savedTime}',
            ),
          ]),
    ];
  }

  List<Widget> circleLists(String circleId) {
    final c = _findCircle(circleId);
    if (c == null)
      return [
        panel([
          Center(child: heading(l.unavailable)),
          Text(l.local, textAlign: TextAlign.center),
          OutlinedButton(onPressed: () => go('/circle'), child: Text(l.circle)),
        ]),
      ];
    final items = (c['items'] as List? ?? const []);
    final members = (c['members'] as List? ?? const []);
    return [
      panel([
        heading(c['name'] as String? ?? ''),
        btn(l.add, () async {
          final title = await input(l.title);
          if (title == null) return;
          final itemId = const Uuid().v4();
          await save((x) {
            final target = (x['circles'] as List).firstWhere(
              (e) => e['id'] == circleId,
            );
            final list = (target['items'] ??= <dynamic>[]) as List;
            list.add({
              'id': itemId,
              'title': title,
              'done': false,
              'version': 1,
            });
            _queueOutbox(x, circleId, itemId, 1, {
              'type': 'add_item',
              'title': title,
            });
          });
        }),
      ]),
      if (items.isEmpty)
        panel([
          Center(
            child: CircleAvatar(
              radius: 24,
              backgroundColor: tone(0),
              child: const Icon(Icons.checklist_outlined),
            ),
          ),
          Center(child: heading(l.empty)),
        ])
      else
        for (final (idx, item) in items.indexed)
          panel([
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              value: item['done'] == true,
              title: Text(item['title'] as String? ?? ''),
              subtitle: item['assignee'] == null
                  ? null
                  : Text(item['assignee'] as String),
              onChanged: (v) => save((x) {
                final target = (x['circles'] as List).firstWhere(
                  (e) => e['id'] == circleId,
                );
                final row = (target['items'] as List)[idx];
                row['done'] = v == true;
                row['version'] = ((row['version'] as int?) ?? 1) + 1;
                _queueOutbox(
                  x,
                  circleId,
                  row['id'] as String,
                  row['version'] as int,
                  {'type': 'toggle_item', 'done': row['done']},
                );
              }),
            ),
            TextButton.icon(
              label: Text(l.edit),
              icon: const Icon(Icons.edit_outlined),
              onPressed: () async {
                final nextTitle = await input(
                  l.title,
                  item['title'] as String? ?? '',
                );
                if (nextTitle == null || !mounted) return;
                final names = [
                  for (final m in members) m['name'] as String? ?? '',
                ].where((n) => n.isNotEmpty).toList();
                var chosenAssignee = item['assignee'] as String?;
                if (names.isNotEmpty) {
                  final picked = await dialog<String>(l.members, (cx, _) {
                    return stack([
                      for (final n in names)
                        link(
                          n,
                          Icons.person_outline,
                          () => Navigator.pop(cx, n),
                        ),
                      btn(l.save, () => Navigator.pop(cx, '')),
                    ]);
                  });
                  if (picked == null || !mounted) return;
                  if (picked.isNotEmpty) chosenAssignee = picked;
                }
                await save((x) {
                  final target = (x['circles'] as List).firstWhere(
                    (e) => e['id'] == circleId,
                  );
                  final row = (target['items'] as List)[idx];
                  row['title'] = nextTitle;
                  if (chosenAssignee != null) row['assignee'] = chosenAssignee;
                  row['version'] = ((row['version'] as int?) ?? 1) + 1;
                  _queueOutbox(
                    x,
                    circleId,
                    row['id'] as String,
                    row['version'] as int,
                    {
                      'type': 'edit_item',
                      'title': nextTitle,
                      'assignee': row['assignee'],
                    },
                  );
                });
              },
            ),
          ]),
    ];
  }

  List<Widget> circleMembers(String circleId) {
    final c = _findCircle(circleId);
    if (c == null)
      return [
        panel([
          Center(child: heading(l.unavailable)),
          Text(l.local, textAlign: TextAlign.center),
          OutlinedButton(onPressed: () => go('/circle'), child: Text(l.circle)),
        ]),
      ];
    final members = (c['members'] as List? ?? const []);
    final ownerCount = members.where((m) => m['role'] == 'owner').length;
    return [
      panel([
        heading(c['name'] as String? ?? ''),
        btn(l.add, () async {
          final name = await input(l.nickname);
          if (name == null) return;
          final memberId = const Uuid().v4();
          await save((x) {
            final target = (x['circles'] as List).firstWhere(
              (e) => e['id'] == circleId,
            );
            final list = (target['members'] ??= <dynamic>[]) as List;
            list.add({'id': memberId, 'name': name, 'role': 'member'});
            _queueOutbox(x, circleId, memberId, 1, {
              'type': 'add_member',
              'name': name,
            });
          });
        }),
        for (final (idx, m) in members.indexed)
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.person_outline),
            title: Text(m['name'] as String? ?? ''),
            subtitle: Text(m['role'] as String? ?? ''),
            onTap: () async {
              final nextRole = m['role'] == 'owner' ? 'member' : 'owner';
              if (m['role'] == 'owner' && ownerCount <= 1) {
                msg(l.unavailable);
                return;
              }
              if (!await confirm(
                l.members,
                '${m['name']} · ${m['role']} → $nextRole',
              ))
                return;
              final saved = await save((x) {
                final target = (x['circles'] as List).firstWhere(
                  (e) => e['id'] == circleId,
                );
                final row = (target['members'] as List)[idx];
                row['role'] = nextRole;
                _queueOutbox(x, circleId, row['id'] as String, 1, {
                  'type': 'role_change',
                  'role': nextRole,
                });
              });
              if (saved && mounted) msg('${m['name']} · $nextRole');
            },
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              spacing: 8,
              children: [
                const Icon(Icons.swap_horiz_outlined),
                if (!(m['role'] == 'owner' && ownerCount <= 1))
                  IconButton(
                    tooltip: l.block,
                    color: Theme.of(context).colorScheme.error,
                    constraints: const BoxConstraints(
                      minWidth: 48,
                      minHeight: 48,
                    ),
                    icon: const Icon(Icons.block),
                    onPressed: () async {
                      if (!await confirm(l.block, m['name'] as String?)) return;
                      await save((x) {
                        final target = (x['circles'] as List).firstWhere(
                          (e) => e['id'] == circleId,
                        );
                        (target['members'] as List).removeAt(idx);
                        _queueOutbox(x, circleId, m['id'] as String, 1, {
                          'type': 'block_member',
                        });
                      });
                    },
                  ),
              ],
            ),
          ),
        const SizedBox(height: 8),
        OutlinedButton(
          style: OutlinedButton.styleFrom(
            foregroundColor: Theme.of(context).colorScheme.error,
            side: BorderSide(color: Theme.of(context).colorScheme.error),
            minimumSize: const Size(48, 48),
          ),
          onPressed: () async {
            if (!await confirm(l.leave, c['name'] as String?)) return;
            await save((x) {
              (x['circles'] as List).removeWhere((e) => e['id'] == circleId);
              _queueOutbox(x, circleId, circleId, 1, {'type': 'leave_circle'});
            });
            if (mounted) go('/circle');
          },
          child: Text(l.leave),
        ),
      ]),
    ];
  }

  List<Widget> circleItem(String circleId, String itemId) {
    final c = _findCircle(circleId);
    if (c == null)
      return [
        panel([
          Center(child: heading(l.unavailable)),
          Text(l.local, textAlign: TextAlign.center),
          OutlinedButton(onPressed: () => go('/circle'), child: Text(l.circle)),
        ]),
      ];
    final ev = (c['events'] as List? ?? const []).cast<Data?>().firstWhere(
      (e) => e?['id'] == itemId,
      orElse: () => null,
    );
    if (ev == null)
      return [
        panel([
          Center(child: heading(l.unavailable)),
          Text(l.local, textAlign: TextAlign.center),
          OutlinedButton(onPressed: () => go('/circle'), child: Text(l.circle)),
        ]),
      ];
    return [
      panel([
        heading(ev['title'] as String? ?? ''),
        Text('${stamp(date(ev['date'] as String))} · ${ev['zone']}'),
        Text(
          ev['status'] == 'accepted'
              ? l.accept
              : ev['status'] == 'declined'
              ? l.decline
              : l.savedTime,
          style: TextStyle(
            fontWeight: FontWeight.w700,
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
        Row(
          children: [
            Expanded(
              child: FilledButton(
                onPressed: () => save((x) {
                  final target = (x['circles'] as List).firstWhere(
                    (e) => e['id'] == circleId,
                  );
                  final row = (target['events'] as List).firstWhere(
                    (e) => e['id'] == itemId,
                  );
                  row['status'] = 'accepted';
                  row['version'] = ((row['version'] as int?) ?? 1) + 1;
                  _queueOutbox(x, circleId, itemId, row['version'] as int, {
                    'type': 'accept_event',
                  });
                }),
                child: Text(l.accept),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: OutlinedButton(
                onPressed: () => save((x) {
                  final target = (x['circles'] as List).firstWhere(
                    (e) => e['id'] == circleId,
                  );
                  final row = (target['events'] as List).firstWhere(
                    (e) => e['id'] == itemId,
                  );
                  row['status'] = 'declined';
                  row['version'] = ((row['version'] as int?) ?? 1) + 1;
                  _queueOutbox(x, circleId, itemId, row['version'] as int, {
                    'type': 'decline_event',
                  });
                }),
                child: Text(l.decline),
              ),
            ),
          ],
        ),
        Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: () async {
                  final nextTitle = await input(
                    l.title,
                    ev['title'] as String? ?? '',
                  );
                  if (nextTitle == null) return;
                  await save((x) {
                    final target = (x['circles'] as List).firstWhere(
                      (e) => e['id'] == circleId,
                    );
                    final row = (target['events'] as List).firstWhere(
                      (e) => e['id'] == itemId,
                    );
                    row['title'] = nextTitle;
                    row['version'] = ((row['version'] as int?) ?? 1) + 1;
                    _queueOutbox(x, circleId, itemId, row['version'] as int, {
                      'type': 'edit_event',
                      'title': nextTitle,
                    });
                  });
                },
                child: Text(l.edit),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: OutlinedButton(
                style: OutlinedButton.styleFrom(
                  foregroundColor: Theme.of(context).colorScheme.error,
                  side: BorderSide(color: Theme.of(context).colorScheme.error),
                  minimumSize: const Size(48, 48),
                ),
                onPressed: () async {
                  if (!await confirm(l.remove, ev['title'] as String?)) return;
                  final deleted = await save((x) {
                    final target = (x['circles'] as List).firstWhere(
                      (e) => e['id'] == circleId,
                    );
                    (target['events'] as List).removeWhere(
                      (e) => e['id'] == itemId,
                    );
                    _queueOutbox(x, circleId, itemId, 1, {
                      'type': 'delete_event',
                    });
                  });
                  if (deleted && mounted) {
                    WidgetsBinding.instance.addPostFrameCallback((_) {
                      if (mounted) context.pop();
                    });
                  }
                },
                child: Text(l.remove),
              ),
            ),
          ],
        ),
      ]),
    ];
  }

  List<Widget> circleReport() {
    final reports = (d['reports'] as List? ?? const []);
    return [
      panel([
        heading(l.report),
        Text(l.offlineSync),
        btn(l.report, () async {
          final reason = await input(l.report);
          if (reason == null) return;
          final id = const Uuid().v4();
          await save((x) {
            final list = (x['reports'] ??= <dynamic>[]) as List;
            list.add({
              'id': id,
              'reason': reason,
              'created': now.millisecondsSinceEpoch,
            });
            _queueOutbox(x, 'safety', id, 1, {
              'type': 'report',
              'reason': reason,
            });
          });
        }),
        if (reports.isEmpty) Text(l.empty),
        for (final r in reports)
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.shield_outlined),
            title: Text(r['reason'] as String? ?? ''),
            subtitle: Text(
              stamp(
                DateTime.fromMillisecondsSinceEpoch(
                  (r['created'] as int?) ?? 0,
                ),
              ),
            ),
          ),
      ]),
    ];
  }

  List<Widget> accountSignIn() => [
    panel([
      Center(
        child: CircleAvatar(
          radius: 24,
          backgroundColor: tone(0),
          child: const Icon(Icons.person_outline),
        ),
      ),
      Center(child: heading(l.guest)),
      Text(l.local, textAlign: TextAlign.center),
      Text(l.privacyInfo),
      Text(
        '${l.signIn} · ${l.unavailable}',
        textAlign: TextAlign.center,
        style: TextStyle(
          fontWeight: FontWeight.w700,
          color: Theme.of(context).colorScheme.onSurfaceVariant,
        ),
      ),
      btn(l.guest, () => go('/today')),
    ]),
  ];

  List<Widget> accountHub() {
    final outboxCount = (d['outbox'] as List? ?? const []).length;
    return [
      panel([
        heading(l.account),
        Text(
          l.local,
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
        ),
        Text(l.privacyInfo),
        Text(
          outboxCount == 0
              ? l.offlineSync
              : '${l.offlineSync} (${NumberFormat.decimalPattern(lang).format(outboxCount)})',
          style: const TextStyle(fontFeatures: [FontFeature.tabularFigures()]),
        ),
        link(
          l.signIn,
          Icons.login,
          () => go('/account/sign-in'),
          '${l.guest} · ${l.local}',
        ),
        link(l.exportData, Icons.download_outlined, () => go('/settings')),
        // Habit first: membership is a quiet secondary entry, never
        // in front of prayer/Qur'an basics (free forever, see plus).
        link(
          l.plus,
          Icons.workspace_premium_outlined,
          () => go('/account/plus'),
          l.local,
        ),
      ]),
    ];
  }

  List<Widget> accountPlus() => [
    panel([
      Center(
        child: CircleAvatar(
          radius: 24,
          backgroundColor: tone(1),
          child: const Icon(Icons.workspace_premium_outlined),
        ),
      ),
      Center(child: heading(l.plus)),
      // Honest shell: basics stay free forever, premium not yet sold.
      // No checkout affordance until real Play billing exists.
      for (final f in [l.prayer, l.qibla, l.tasbih, l.calendar, l.ramadan])
        ListTile(
          dense: true,
          leading: const Icon(Icons.check_circle_outline),
          title: Text(f),
          trailing: Text(l.local),
        ),
      const Divider(),
      for (final f in [l.journal, l.circle, l.focus, l.review])
        ListTile(
          dense: true,
          leading: const Icon(Icons.workspace_premium_outlined),
          title: Text(f),
          trailing: Text(l.plus),
        ),
      Text(l.unavailable, textAlign: TextAlign.center),
      btn(l.guest, () => go('/today')),
    ]),
  ];
}

class _CreateCircleForm extends StatefulWidget {
  final Future<void> Function(String name, String purpose) onCreate;
  const _CreateCircleForm({required this.onCreate});

  @override
  State<_CreateCircleForm> createState() => _CreateCircleFormState();
}

class _CreateCircleFormState extends State<_CreateCircleForm> {
  final name = TextEditingController();
  final purpose = TextEditingController();
  bool busy = false;

  @override
  void dispose() {
    name.dispose();
    purpose.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              l.createCircle,
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: name,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(labelText: l.title),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: purpose,
              decoration: InputDecoration(labelText: l.circlePurpose),
            ),
            const SizedBox(height: 24),
            FilledButton(
              style: FilledButton.styleFrom(minimumSize: const Size(48, 48)),
              onPressed: busy || name.text.trim().isEmpty
                  ? null
                  : () async {
                      setState(() => busy = true);
                      try {
                        await widget.onCreate(
                          name.text.trim(),
                          purpose.text.trim(),
                        );
                      } finally {
                        if (mounted) setState(() => busy = false);
                      }
                    },
              child: Text(l.save),
            ),
            if (name.text.trim().isEmpty) ...[
              const SizedBox(height: 8),
              Text(
                '${l.title} · ${l.invalid}',
                style: TextStyle(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            ],
            const SizedBox(height: 16),
            Text(l.offlineSync),
          ],
        ),
      ),
    );
  }
}
