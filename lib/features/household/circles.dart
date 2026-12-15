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
                : '${l.offlineSync} (${outboxCount})',
          ),
          link(
            l.createCircle,
            Icons.group_add_outlined,
            () => go('/circle/new'),
          ),
          link(l.invite, Icons.mail_outline, () => go('/circle/invite')),
          link(l.report, Icons.report_outlined, () => go('/circle/report')),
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
          btn(l.createCircle, () => go('/circle/new'))
        else
          for (final c in circles) ...[
            heading(c['name'] as String? ?? ''),
            btn('${l.invite} · ${c['name']}', () async {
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
            }),
            for (final inv in (c['invites'] as List? ?? const []))
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(inv['token'] as String? ?? ''),
                subtitle: Text(
                  inv['used'] == true ? l.unavailable : l.offlineSync,
                ),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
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
        panel([Text(l.unavailable)]),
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
        Text(l.offlineSync),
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
        panel([Text(l.empty)])
      else
        for (final ev in events)
          panel([
            link(
              ev['title'] as String? ?? '',
              Icons.event_outlined,
              () => go('/circle/$circleId/item/${ev['id']}'),
              '${ev['date']} · ${ev['zone']} · ${ev['status']}',
            ),
          ]),
    ];
  }

  List<Widget> circleLists(String circleId) {
    final c = _findCircle(circleId);
    if (c == null)
      return [
        panel([Text(l.unavailable)]),
      ];
    final items = (c['items'] as List? ?? const []);
    final members = (c['members'] as List? ?? const []);
    return [
      panel([
        heading(c['name'] as String? ?? ''),
        Text(l.offlineSync),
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
        panel([Text(l.empty)])
      else
        for (final (idx, item) in items.indexed)
          panel([
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              value: item['done'] == true,
              title: Text(item['title'] as String? ?? ''),
              subtitle: Text(
                'v${item['version'] ?? 1}${item['assignee'] != null ? ' · ${item['assignee']}' : ''} · ${l.offlineSync}',
              ),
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
        panel([Text(l.unavailable)]),
      ];
    final members = (c['members'] as List? ?? const []);
    final ownerCount = members.where((m) => m['role'] == 'owner').length;
    return [
      panel([
        heading(c['name'] as String? ?? ''),
        Text(l.offlineSync),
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
              await save((x) {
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
            },
            trailing: m['role'] == 'owner' && ownerCount <= 1
                ? null
                : IconButton(
                    tooltip: l.block,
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
          ),
        OutlinedButton(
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
        panel([Text(l.unavailable)]),
      ];
    final ev = (c['events'] as List? ?? const []).cast<Data?>().firstWhere(
      (e) => e?['id'] == itemId,
      orElse: () => null,
    );
    if (ev == null)
      return [
        panel([Text(l.unavailable)]),
      ];
    return [
      panel([
        heading(ev['title'] as String? ?? ''),
        Text('${ev['date']} · ${ev['zone']}'),
        Text('${ev['status']} · v${ev['version'] ?? 1}'),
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
            const SizedBox(width: 12),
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
            const SizedBox(width: 12),
            Expanded(
              child: OutlinedButton(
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
        for (final r in reports)
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.shield_outlined),
            title: Text(r['reason'] as String? ?? ''),
            subtitle: Text(l.offlineSync),
          ),
      ]),
    ];
  }

  List<Widget> accountSignIn() => [
    panel([
      heading(l.signIn),
      Text(l.local),
      Text(l.offlineSync),
      btn(l.guest, () => go('/account')),
    ]),
  ];

  List<Widget> accountHub() {
    final outboxCount = (d['outbox'] as List? ?? const []).length;
    return [
      panel([
        heading(l.account),
        Text(l.local),
        Text(
          outboxCount == 0 ? l.offlineSync : '${l.offlineSync} ($outboxCount)',
        ),
        link(l.signIn, Icons.login, () => go('/account/sign-in')),
        link(
          l.plus,
          Icons.workspace_premium_outlined,
          () => go('/account/plus'),
        ),
        link(l.exportData, Icons.download_outlined, () => go('/settings')),
      ]),
    ];
  }

  List<Widget> accountPlus() => [
    panel([heading(l.plus), Text(l.unavailable), Text(l.offlineSync)]),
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
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(l.offlineSync),
            const SizedBox(height: 12),
            TextField(
              controller: name,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(labelText: l.title),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: purpose,
              decoration: InputDecoration(labelText: l.circlePurpose),
            ),
            const SizedBox(height: 16),
            FilledButton(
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
          ],
        ),
      ),
    );
  }
}
