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
        const SizedBox(height: AppSpace.xs),
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SectionLabel(l.circle),
            ReadingPanel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    outboxCount > 0
                        ? '${l.offlineSync} (${NumberFormat.decimalPattern(lang).format(outboxCount)})'
                        : 'Organize household calendars, meals, and checklists privately on your device.',
                    style: outboxCount > 0
                        ? textStyles.bodySmall.copyWith(
                            fontFeatures: const [FontFeature.tabularFigures()],
                          )
                        : textStyles.bodySmall,
                  ),
                  const SizedBox(height: AppSpace.sm),
                  link(l.lists, LifeIconId.list, () => go('/plan/lists')),
                  const LifeDivider(height: AppSpace.md),
                  link(
                    l.createCircle,
                    LifeIconId.groupAdd,
                    () => go('/circle/new'),
                  ),
                  const LifeDivider(height: AppSpace.md),
                  link(l.invite, LifeIconId.mail, () => go('/circle/invite')),
                  const LifeDivider(height: AppSpace.md),
                  link(l.report, LifeIconId.report, () => go('/circle/report')),
                ],
              ),
            ),
          ],
        ),
        for (final c in circles)
          panel([
            heading(c['name'] as String? ?? ''),
            if ((c['purpose'] as String? ?? '').isNotEmpty)
              Text(c['purpose'] as String),
            link(
              l.plan,
              LifeIconId.calendarToday,
              () => go('/circle/${c['id']}/calendar'),
            ),
            link(
              l.lists,
              LifeIconId.checklist,
              () => go('/circle/${c['id']}/lists'),
            ),
            link(
              l.members,
              LifeIconId.people,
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
          LifeButton(
            label: l.createCircle,
            kind: LifeButtonKind.secondary,
            onPressed: () => go('/circle/new'),
          )
        else
          for (final c in circles) ...[
            heading(c['name'] as String? ?? ''),
            LifeButton(
              label: '${l.invite} · ${c['name']}',
              kind: LifeButtonKind.secondary,
              icon: LifeIconId.mail,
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
              LifeRow(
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
                    LifeIconButton(
                      tooltip: l.copied,
                      icon: LifeIconId.copy,
                      onPressed: () {
                        Clipboard.setData(
                          ClipboardData(text: inv['token'] as String? ?? ''),
                        );
                        msg(l.copied);
                      },
                    ),
                    LifeIconButton(
                      tooltip: l.remove,
                      color: colors.error,
                      icon: LifeIconId.delete,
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
          LifeButton(
            label: l.circle,
            kind: LifeButtonKind.secondary,
            onPressed: () => go('/circle'),
          ),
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
            child: LifeAvatar(
              radius: 24,
              backgroundColor: tone(0),
              child: LifeIcon(LifeIconId.event, color: colors.primary),
            ),
          ),
          Center(child: heading(l.empty)),
        ])
      else
        for (final ev in events)
          panel([
            link(
              ev['title'] as String? ?? '',
              LifeIconId.event,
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
          LifeButton(
            label: l.circle,
            kind: LifeButtonKind.secondary,
            onPressed: () => go('/circle'),
          ),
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
            child: LifeAvatar(
              radius: 24,
              backgroundColor: tone(0),
              child: LifeIcon(LifeIconId.checklist, color: colors.primary),
            ),
          ),
          Center(child: heading(l.empty)),
        ])
      else
        for (final (idx, item) in items.indexed)
          panel([
            LifeCheckboxRow(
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
            LifeButton(
              label: l.edit,
              kind: LifeButtonKind.text,
              icon: LifeIconId.edit,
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
                        link(n, LifeIconId.person, () => Navigator.pop(cx, n)),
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
          LifeButton(
            label: l.circle,
            kind: LifeButtonKind.secondary,
            onPressed: () => go('/circle'),
          ),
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
          LifeRow(
            contentPadding: EdgeInsets.zero,
            leading: LifeIcon(LifeIconId.person, color: colors.primary),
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
              )) {
                return;
              }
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
                LifeIcon(LifeIconId.swapHoriz, color: colors.onSurfaceVariant),
                if (!(m['role'] == 'owner' && ownerCount <= 1))
                  LifeIconButton(
                    tooltip: l.block,
                    color: colors.error,
                    icon: LifeIconId.block,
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
        LifeButton(
          label: l.leave,
          kind: LifeButtonKind.secondary,
          destructive: true,
          onPressed: () async {
            if (!await confirm(l.leave, c['name'] as String?)) return;
            await save((x) {
              (x['circles'] as List).removeWhere((e) => e['id'] == circleId);
              _queueOutbox(x, circleId, circleId, 1, {'type': 'leave_circle'});
            });
            if (mounted) go('/circle');
          },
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
          LifeButton(
            label: l.circle,
            kind: LifeButtonKind.secondary,
            onPressed: () => go('/circle'),
          ),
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
          LifeButton(
            label: l.circle,
            kind: LifeButtonKind.secondary,
            onPressed: () => go('/circle'),
          ),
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
            color: LifeTheme.of(context).palette.onSurfaceVariant,
          ),
        ),
        Row(
          children: [
            Expanded(
              child: LifeButton(
                label: l.accept,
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
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: LifeButton(
                label: l.decline,
                kind: LifeButtonKind.secondary,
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
              ),
            ),
          ],
        ),
        Row(
          children: [
            Expanded(
              child: LifeButton(
                label: l.edit,
                kind: LifeButtonKind.secondary,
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
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: LifeButton(
                label: l.remove,
                kind: LifeButtonKind.secondary,
                destructive: true,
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
          LifeRow(
            contentPadding: EdgeInsets.zero,
            leading: LifeIcon(LifeIconId.shield, color: colors.primary),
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
        child: LifeAvatar(
          radius: 24,
          backgroundColor: tone(0),
          child: LifeIcon(LifeIconId.shield, color: colors.primary),
        ),
      ),
      Center(child: heading('No account required')),
      Text(l.privacyInfo, textAlign: TextAlign.center),
      Text(
        'Your prayers, Qur’an bookmarks, and journal stay encrypted on this device.',
        textAlign: TextAlign.center,
        style: TextStyle(
          fontWeight: FontWeight.w600,
          color: LifeTheme.of(context).palette.onSurfaceVariant,
        ),
      ),
      btn(l.today, () => go('/today')),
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
        if (outboxCount > 0)
          Text(
            '${l.offlineSync} (${NumberFormat.decimalPattern(lang).format(outboxCount)})',
            style: const TextStyle(
              fontFeatures: [FontFeature.tabularFigures()],
            ),
          ),
        link(l.signIn, LifeIconId.login, () => go('/account/sign-in'), l.local),
        link(l.circle, LifeIconId.groups, () => go('/circle')),
        link(l.exportData, LifeIconId.download, () => go('/settings')),
        link(
          l.plus,
          LifeIconId.workspacePremium,
          () => go('/account/plus'),
          'Worship basics free forever · Utility ads only',
        ),
      ]),
    ];
  }

  List<Widget> accountPlus() {
    final nowUtc = life.clock();
    final snap = EntitlementEngine.resolve(d, nowUtc);
    final canReward = AdPlacementGuard.canOfferRewardedAd(
      state: d,
      nowUtc: nowUtc,
    );
    final statusHeadline = switch (snap.status) {
      EntitlementStatus.lifetime => 'Founding Lifetime active',
      EntitlementStatus.paid =>
        '${snap.activeSku?.label ?? "Premium"} active · Ads removed',
      EntitlementStatus.grace => 'Premium offline grace active · Ads removed',
      EntitlementStatus.trial =>
        '4-day no-card trial active (${snap.expiresAtUtc == null ? "" : stamp(snap.expiresAtUtc!)})',
      EntitlementStatus.rewarded =>
        'Rewarded 24h pass active (${snap.bankedRewardHours}h banked)',
      EntitlementStatus.free =>
        'Basics free forever · Light ads strictly outside worship',
    };

    return [
      panel([
        Center(
          child: LifeAvatar(
            radius: 24,
            backgroundColor: tone(1),
            child: LifeIcon(
              LifeIconId.workspacePremium,
              color: colors.secondary,
            ),
          ),
        ),
        Center(child: heading('Remove ads · Support the project')),
        Center(
          child: Text(
            statusHeadline,
            style: textStyles.labelMedium.copyWith(color: colors.primary),
            textAlign: TextAlign.center,
          ),
        ),
        Text(
          'Every prayer, Qur’an, Adhkar, Qibla, Tasbih, Ramadan, and Zakat feature stays free forever. Choose a low-cost plan or watch one short rewarded ad for 24 hours without ads.',
          textAlign: TextAlign.center,
          style: textStyles.bodySmall,
        ),
        if (snap.trialEligible)
          btn('Start 4-day free trial (No card needed)', () async {
            final started = EntitlementEngine.startNoCardTrial(d, nowUtc);
            if (!started) return;
            await save((x) => EntitlementEngine.startNoCardTrial(x, nowUtc));
            if (mounted) msg('4-day free trial activated');
          }),
        LifeButton(
          label: canReward
              ? 'Watch 1 short ad -> 24h without ads (${snap.weeklyRewardClaimsRemaining}/3 left this wk)'
              : snap.bankedRewardHours >= EntitlementEngine.maxRewardBankHours
              ? 'Reward bank full (${snap.bankedRewardHours}h / 48h max)'
              : 'Rewarded 24h unlock (${snap.weeklyRewardClaimsUsed}/3 this wk)',
          kind: LifeButtonKind.secondary,
          icon: LifeIconId.workspacePremium,
          onPressed: canReward
              ? () async {
                  await save(
                    (x) => EntitlementEngine.claimRewardedDay(x, nowUtc),
                  );
                  if (mounted) msg('24h unlock without ads added');
                }
              : null,
        ),
      ]),
      panel([
        heading('Optional plans'),
        for (final sku in PlanSku.values)
          ReadingPanel(
            tone: sku == PlanSku.yearly159 ? tone(1) : null,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: AppSpace.xs,
              children: [
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: AppSpace.sm,
                  children: [
                    Text(sku.label, style: textStyles.titleMedium),
                    Text(
                      sku.priceDisplay,
                      style: textStyles.titleMedium.copyWith(
                        color: colors.primary,
                      ),
                    ),
                  ],
                ),
                Text(sku.equivalentMonthly, style: textStyles.bodySmall),
                LifeButton(
                  label: snap.activeSku == sku
                      ? 'Current plan'
                      : 'Choose ${sku.priceDisplay}',
                  kind: sku == PlanSku.yearly159
                      ? LifeButtonKind.primary
                      : LifeButtonKind.secondary,
                  onPressed: snap.activeSku == sku
                      ? null
                      : () => dialog<void>(
                          sku.label,
                          (c, _) => stack([
                            Text(
                              sku.priceDisplay,
                              style: textStyles.titleLarge,
                            ),
                            Text(sku.equivalentMonthly),
                            Text(
                              sku.isRecurring
                                  ? 'Billed via Google Play when Play Billing is live (P1-22). Auto-renews at period end; cancel anytime in Play Store.'
                                  : 'Billed once via Google Play when Play Billing is live (P1-22). No automatic renewal.',
                              style: textStyles.bodySmall,
                            ),
                            btn('Close', () => Navigator.pop(c)),
                          ]),
                        ),
                ),
              ],
            ),
          ),
        LifeButton(
          label: 'Restore purchases',
          kind: LifeButtonKind.text,
          onPressed: () =>
              msg('Local entitlement checked (${snap.status.name})'),
        ),
        Text(
          'Subscription terms: Monthly (₹59/mo) & Yearly (₹159/yr) renew automatically unless cancelled in Google Play Subscriptions ≥24h before renewal. Weekly (₹39/wk) & Founding Lifetime (₹259 once) do not auto-renew.',
          style: textStyles.bodySmall,
        ),
      ]),
      panel([
        heading('Always free for every user'),
        for (final f in [
          l.prayer,
          "Qur'an (Offline)",
          l.qibla,
          l.tasbih,
          l.calendar,
          l.ramadan,
          l.zakat,
          l.journal,
          l.circle,
          l.focus,
          l.review,
        ])
          Row(
            children: [
              LifeIcon(LifeIconId.checkCircleFilled, color: colors.primary),
              const SizedBox(width: AppSpace.md),
              Expanded(child: Text(f)),
            ],
          ),
      ]),
    ];
  }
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
    return ReadingPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l.createCircle,
            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 16),
          LifeField(
            controller: name,
            onChanged: (_) => setState(() {}),
            label: l.title,
          ),
          const SizedBox(height: 16),
          LifeField(controller: purpose, label: l.circlePurpose),
          const SizedBox(height: 24),
          LifeButton(
            label: l.save,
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
          ),
          if (name.text.trim().isEmpty) ...[
            const SizedBox(height: 8),
            Text(
              '${l.title} · ${l.invalid}',
              style: TextStyle(
                color: LifeTheme.of(context).palette.onSurfaceVariant,
              ),
            ),
          ],
          const SizedBox(height: 16),
          Text(l.offlineSync),
        ],
      ),
    );
  }
}
