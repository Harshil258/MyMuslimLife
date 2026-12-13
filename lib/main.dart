import 'package:flutter/foundation.dart' show kDebugMode;
import 'core/lookup.dart';
import 'package:flutter/services.dart'
    show EventChannel, Clipboard, ClipboardData, HapticFeedback;
import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart' show DateFormat, NumberFormat;
import 'package:timezone/data/latest_all.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:uuid/uuid.dart';
import 'package:crypto/crypto.dart';

import 'core/domain.dart';
import 'core/horizon.dart';
import 'core/store.dart';
import 'l10n/app_localizations.dart';
part 'features/planner/planner.dart';
part 'features/planner/adaptation.dart';
part 'features/planner/calendar.dart';
part 'features/prayer/tools.dart';
part 'features/prayer/compass.dart';
part 'features/settings/privacy.dart';
part 'features/household/family.dart';
part 'features/household/circles.dart';
part 'features/space/space.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  initializeTimeZones();
  try {
    final life = await Life.open();
    runApp(
      ProviderScope(
        overrides: [provider.overrideWith((_) => life)],
        child: const App(),
      ),
    );
  } catch (_) {
    runApp(
      MaterialApp(
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: const [
          AppLocalizations.delegate,
          ...GlobalMaterialLocalizations.delegates,
        ],
        home: Scaffold(
          body: Center(
            child: FilledButton(
              onPressed: main,
              child: Builder(
                builder: (c) => Text(AppLocalizations.of(c)!.retry),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

const green = Color(0xff16493f), cream = Color(0xfff8f8f4);
const languages = {
  'en': 'English',
  'ar': 'العربية',
  'hi': 'हिन्दी',
  'ur': 'اردو',
  'bn': 'বাংলা',
};
const paths = ['/today', '/plan/day', '/circle', '/tools'];
const routes = [
  ...paths,
  '/settings',
  '/plan/lists',
  '/plan/focus',
  '/tools/prayer',
  '/tools/qibla',
  '/tools/hijri',
  '/tools/ramadan',
  '/tools/tasbih',
  '/space',
  '/space/journal',
  '/space/quiet',
  '/circle/new',
  '/circle/invite',
  '/circle/report',
  '/account/sign-in',
  '/account',
  '/account/plus',
  '/today/edit',
  '/today/adapt',
  '/plan/review',
  '/welcome',
  '/child/today',
];

class App extends ConsumerStatefulWidget {
  const App({super.key});
  @override
  ConsumerState<App> createState() => _App();
}

class _App extends ConsumerState<App> {
  late final life = ref.read(provider);
  late final router = GoRouter(
    initialLocation: paths.first,
    refreshListenable: life,
    redirect: (c, s) {
      final d = life.data;
      final path = s.uri.path;
      if (d['kid'] != null)
        return path == '/child/today' ? null : '/child/today';
      if (d['stage'] < 8) return path == '/welcome' ? null : '/welcome';
      if ((!routes.contains(path) &&
              !path.startsWith('/space/journal/edit/') &&
              !path.startsWith('/circle/')) ||
          path == '/welcome' ||
          path == '/child/today')
        return paths.first;
      return null;
    },
    routes: [
      for (final path in routes)
        GoRoute(path: path, builder: (c, s) => PageViewLife(path)),
      GoRoute(
        path: '/space/journal/edit/:id',
        builder: (c, s) =>
            PageViewLife('/space/journal/edit', itemId: s.pathParameters['id']),
      ),
      GoRoute(
        path: '/circle/:id/calendar',
        builder: (c, s) =>
            PageViewLife('/circle/calendar', circleId: s.pathParameters['id']),
      ),
      GoRoute(
        path: '/circle/:id/lists',
        builder: (c, s) =>
            PageViewLife('/circle/lists', circleId: s.pathParameters['id']),
      ),
      GoRoute(
        path: '/circle/:id/members',
        builder: (c, s) =>
            PageViewLife('/circle/members', circleId: s.pathParameters['id']),
      ),
      GoRoute(
        path: '/circle/:id/item/:item',
        builder: (c, s) => PageViewLife(
          '/circle/item',
          circleId: s.pathParameters['id'],
          itemId: s.pathParameters['item'],
        ),
      ),
    ],
  );
  @override
  void dispose() {
    router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final d = ref.watch(provider).data;
    final dark =
        d['dark'] ??
        MediaQuery.platformBrightnessOf(context) == Brightness.dark;
    final scheme =
        ColorScheme.fromSeed(
          contrastLevel:
              d['contrast'] == true || MediaQuery.highContrastOf(context)
              ? 1
              : 0,
          seedColor: green,
          brightness: dark ? Brightness.dark : Brightness.light,
        ).copyWith(
          primary: dark ? const Color(0xffcbe4c7) : green,
          surface: dark ? const Color(0xff192b26) : Colors.white,
          onSurface: dark ? const Color(0xfff4f6ef) : const Color(0xff172f2a),
        );
    return MaterialApp.router(
      title: 'My Muslim Life: Prayer Times',
      debugShowCheckedModeBanner: false,
      routerConfig: router,
      locale: d['lang'] == null ? null : Locale(d['lang']),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        ...GlobalMaterialLocalizations.delegates,
      ],
      theme: ThemeData(
        fontFamily: "Manrope",
        floatingActionButtonTheme: const FloatingActionButtonThemeData(
          backgroundColor: green,
          foregroundColor: Colors.white,
          shape: CircleBorder(),
          elevation: 2,
        ),
        navigationBarTheme: NavigationBarThemeData(
          backgroundColor: scheme.surface,
          indicatorColor: dark
              ? const Color(0xff294339)
              : const Color(0xffe4ebd8),
        ),
        colorScheme: scheme,
        scaffoldBackgroundColor: dark ? const Color(0xff101e1b) : cream,
        inputDecorationTheme: const InputDecorationTheme(
          filled: true,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.all(Radius.circular(16)),
          ),
        ),
        filledButtonTheme: const FilledButtonThemeData(
          style: ButtonStyle(minimumSize: WidgetStatePropertyAll(Size(48, 52))),
        ),
      ),
      builder: (c, w) => MediaQuery(
        data: MediaQuery.of(c).copyWith(
          highContrast: MediaQuery.highContrastOf(c) || d['contrast'] == true,
          disableAnimations:
              MediaQuery.disableAnimationsOf(c) || d['motion'] == true,
          textScaler: MediaQuery.textScalerOf(c).clamp(
            minScaleFactor: math.max(
              d['style'] == 0 ? 1.25 : 1.0,
              [1.0, 1.25, 1.5, 2.0][d['size'] ?? 0],
            ),
          ),
        ),
        child: PrivacyShield(enabled: d['appLock'] == true, child: w!),
      ),
    );
  }
}

class PageViewLife extends ConsumerStatefulWidget {
  final String path;
  final String? itemId;
  final String? circleId;
  const PageViewLife(this.path, {this.itemId, this.circleId, super.key});
  @override
  ConsumerState<PageViewLife> createState() => Home();
}

class Home extends ConsumerState<PageViewLife> with WidgetsBindingObserver {
  late final Life life = ref.read(provider);
  Data get d => life.data;
  Agenda get agenda => Agenda(d);
  tz.TZDateTime get now => tz.TZDateTime.from(life.clock(), agenda.zone);
  DateTime get today => civil(now);
  bool authPending = false;
  final List<int> tasbihUndo = [];
  final journalSearch = TextEditingController();
  bool journalUnlocked = false;
  int circleFilter = 0;
  int? planCategory;
  void setJournalQuery(String _) => setState(() {});
  void unlockJournal() => setState(() => journalUnlocked = true);
  void setCircleFilter(int f) => setState(() => circleFilter = f);
  void setPlanCategory(int? c) => setState(() => planCategory = c);
  DateTime? selected;
  int calendarView = 1;
  void switchCalendar(int i) => setState(() => calendarView = i);
  void choose(DateTime v) {
    if (v.year >= 1900 && v.year <= 2199) setState(() => selected = v);
  }

  DateTime get day {
    if (selected != null) return selected!;
    if (widget.path == '/tools/prayer') {
      final raw = GoRouterState.of(context).uri.queryParameters['date'];
      if (raw != null && RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(raw)) {
        final v = DateTime.tryParse('${raw}T00:00:00Z');
        if (v != null && v.year >= 1900 && v.year <= 2199) return v;
      }
    }
    return today;
  }

  AppLocalizations get l => AppLocalizations.of(context)!;
  String get lang => Localizations.localeOf(context).languageCode;
  bool get dark => Theme.of(context).brightness == Brightness.dark;
  String stamp(DateTime dt) => DateFormat.yMMMEd(lang).format(dt);
  String time(DateTime? t) =>
      t == null ? l.unavailable : TimeOfDay.fromDateTime(t).format(context);
  late final ticker = Timer.periodic(const Duration(seconds: 1), (_) {
    if (mounted &&
        life.tripExpired &&
        !life.writing &&
        ModalRoute.of(context)?.isCurrent == true) {
      save(returnHome);
      return;
    }
    if (mounted &&
        ModalRoute.of(context)?.isCurrent == true &&
        (widget.path == '/plan/focus' ||
            widget.path == '/today' ||
            now.second == 0))
      setState(() {});
  });
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    ticker;
    sync();
  }

  @override
  void dispose() {
    journalSearch.dispose();
    WidgetsBinding.instance.removeObserver(this);
    ticker.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState s) {
    if (s == AppLifecycleState.resumed) {
      setState(() {});
      if (ModalRoute.of(context)?.isCurrent == true) refreshZone();
    }
  }

  Future<void> refreshZone() async {
    if (life.tripExpired && !life.writing) {
      await save(returnHome);
      return;
    }
    if (life.vault != null && d['city'] == null) {
      try {
        final zone = await native.invokeMethod<String>('zone');
        if (zone != null &&
            zone != d['zone'] &&
            tz.timeZoneDatabase.locations.containsKey(zone)) {
          await save((x) => x['zone'] = zone);
          return;
        }
      } catch (_) {
        if (mounted) msg(l.error);
      }
    }
    await sync();
  }

  void msg(String t, [VoidCallback? undo]) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          content: Text(t),
          action: undo == null
              ? null
              : SnackBarAction(label: l.undo, onPressed: undo),
        ),
      );
  }

  Future<void> sync() async {
    try {
      if (!await life.alarms() && mounted) msg(l.denied);
    } catch (_) {
      if (mounted) msg(l.error);
    }
  }

  Future<bool> save(void Function(Data) fn, [String? feedback]) async {
    final before = d;
    try {
      await life.commit(fn);
    } catch (_) {
      if (mounted) msg(l.error);
      return false;
    }
    final rev = life.revision;
    if (mounted && feedback != null)
      msg(feedback, () {
        if (life.revision == rev) {
          save(
            (x) => x
              ..clear()
              ..addAll(before),
          );
        } else {
          msg(l.error);
        }
      });
    await sync();
    return true;
  }

  void go(String path) {
    if (paths.contains(path)) {
      context.go(path);
    } else {
      context.push(path);
    }
  }

  Color tone(int n) => Color(
    (dark
        ? [0xff294339, 0xff493f30, 0xff393548, 0xff293e49]
        : [0xffe4ebd8, 0xfff1e4ce, 0xffe9e4f2, 0xffe3edf2])[n % 4],
  );
  Widget heading(String s) => Text(
    s,
    style: const TextStyle(fontFamily: "Editorial", fontSize: 25, height: 1.2),
  );
  Widget panel(List<Widget> items, [int? tint]) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(24),
      color: tint == null ? Theme.of(context).colorScheme.surface : tone(tint),
    ),
    child: Material(type: MaterialType.transparency, child: stack(items)),
  );
  Widget shortcut(String title, IconData icon, String route, int n) {
    final ink = dark
        ? Colors.white
        : [
            green,
            const Color(0xff94511e),
            const Color(0xff594781),
            const Color(0xff29576e),
          ][n % 4];
    return Material(
      color: Theme.of(context).colorScheme.surface,
      borderRadius: BorderRadius.circular(22),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => go(route),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: stack([
            Row(
              children: [
                CircleAvatar(
                  radius: 22,
                  backgroundColor: tone(n),
                  foregroundColor: ink,
                  child: Icon(icon),
                ),
                const Spacer(),
                Icon(Icons.arrow_outward_rounded, size: 18, color: ink),
              ],
            ),
            Text(
              title,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
            ),
          ]),
        ),
      ),
    );
  }

  Widget tiles(List<Widget> children) => LayoutBuilder(
    builder: (c, box) {
      final count = box.maxWidth >= 620
          ? 3
          : box.maxWidth >= 260 && MediaQuery.textScalerOf(c).scale(14) < 24
          ? 2
          : 1;
      return Wrap(
        spacing: 12,
        runSpacing: 12,
        children: [
          for (final w in children)
            SizedBox(
              width: (box.maxWidth - 12 * (count - 1)) / count,
              child: w,
            ),
        ],
      );
    },
  );
  Widget stack(List<Widget> items) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: 12,
    children: items,
  );
  Widget row(List<Widget> items) => Wrap(
    spacing: 8,
    runSpacing: 6,
    crossAxisAlignment: WrapCrossAlignment.center,
    children: items,
  );
  Widget btn(String text, VoidCallback action) => FilledButton(
    onPressed: action,
    child: Text(text, textAlign: TextAlign.center),
  );
  Widget link(String label, IconData icon, VoidCallback tap, [String? sub]) =>
      Material(
        color: Colors.transparent,
        child: ListTile(
          contentPadding: EdgeInsets.zero,
          leading: Icon(icon),
          title: Text(label),
          subtitle: sub == null ? null : Text(sub),
          onTap: tap,
        ),
      );
  Widget toggle(String s, bool v, ValueChanged<bool> f) => SwitchListTile(
    contentPadding: EdgeInsets.zero,
    title: Text(s),
    value: v,
    onChanged: f,
  );
  Widget choices(List<String> names, int index, ValueChanged<int> action) =>
      row([
        for (final (i, s) in names.indexed)
          ChoiceChip(
            label: Text(s),
            selected: i == index,
            onSelected: (_) => action(i),
          ),
      ]);
  Future<T?> dialog<T>(
    String title,
    Widget Function(BuildContext, StateSetter) content, {
    bool Function()? dirty,
  }) => showDialog<T>(
    context: context,
    barrierDismissible: dirty == null,
    builder: (c) {
      var asking = false;
      Future<void> cancel() async {
        if (asking) return;
        asking = true;
        final discard = dirty == null || !dirty() || await confirm(l.discard);
        asking = false;
        if (discard && c.mounted) Navigator.pop(c);
      }

      return PopScope<T>(
        canPop: dirty == null,
        onPopInvokedWithResult: (popped, _) {
          if (!popped) cancel();
        },
        child: StatefulBuilder(
          builder: (c, set) => AlertDialog(
            insetPadding: const EdgeInsets.all(12),
            scrollable: true,
            title: Text(
              title,
              style: const TextStyle(fontFamily: 'Editorial', fontSize: 25),
            ),
            content: SizedBox(width: 440, child: content(c, set)),
            actions: [TextButton(onPressed: cancel, child: Text(l.cancel))],
          ),
        ),
      );
    },
  );
  Future<bool> confirm(String title, [String? body]) async =>
      await dialog<bool>(
        title,
        (c, _) => stack([
          if (body != null) Text(body),
          btn(l.next, () => Navigator.pop(c, true)),
        ]),
      ) ??
      false;
  Future<String?> input(
    String label, [
    String initial = '',
    bool secret = false,
  ]) async {
    var value = initial;
    return dialog<String>(
      label,
      (c, set) => stack([
        TextFormField(
          initialValue: initial,
          autofocus: true,
          obscureText: secret,
          enableIMEPersonalizedLearning: !secret,
          enableSuggestions: !secret,
          autocorrect: !secret,
          maxLength: secret ? 32 : 120,
          keyboardType: secret ? TextInputType.number : null,
          onChanged: (s) => set(() => value = s),
        ),
        if (secret
            ? RegExp(r'^\d{6,32}$').hasMatch(value)
            : value.trim().isNotEmpty)
          btn(l.save, () => Navigator.pop(c, value.trim())),
      ]),
    );
  }

  Future<DateTime?> pick(DateTime current) async {
    final value = await showDatePicker(
      context: context,
      initialDate: current,
      firstDate: DateTime(1900),
      lastDate: DateTime(2199, 12, 31),
    );
    return value == null ? null : civil(value);
  }

  Widget bar() => row([
    IconButton(
      tooltip: MaterialLocalizations.of(context).previousPageTooltip,
      onPressed: () => choose(day.subtract(const Duration(days: 1))),
      icon: const Icon(Icons.chevron_left),
    ),
    TextButton(
      onPressed: () async {
        final date = await pick(day);
        if (date != null && mounted) setState(() => selected = date);
      },
      child: Text(stamp(day)),
    ),
    IconButton(
      tooltip: MaterialLocalizations.of(context).nextPageTooltip,
      onPressed: () => choose(day.add(const Duration(days: 1))),
      icon: const Icon(Icons.chevron_right),
    ),
    if (selected != null)
      TextButton(
        onPressed: () => setState(() => selected = null),
        child: Text(l.today),
      ),
  ]);
  List<String> get tabs => [l.today, l.plan, l.circle, l.tools];
  static const icons = [
    Icons.wb_sunny_outlined,
    Icons.calendar_month_outlined,
    Icons.people_outline,
    Icons.widgets_outlined,
  ];
  @override
  Widget build(BuildContext context) {
    ref.watch(provider);
    final path = widget.path;
    final index = paths.indexOf(path);
    final wide = MediaQuery.sizeOf(context).width >= 600;
    final split =
        path == '/plan/day' && MediaQuery.sizeOf(context).width >= 840;
    final child = d['kid'] != null;
    final welcome = d['stage'] < 8;
    final root = index >= 0 && !child && !welcome;
    final titles = [
      ...tabs,
      l.settings,
      l.lists,
      l.focus,
      l.prayer,
      l.qibla,
      l.calendar,
      l.ramadan,
      l.tasbih,
      l.mySpace,
      l.journal,
      l.quietTimer,
      l.createCircle,
      l.invite,
      l.report,
      l.signIn,
      l.account,
      l.plus,
      l.edit,
      l.adjust,
      l.review,
    ];
    final items = child
        ? familyChild()
        : welcome
        ? onboard()
        : switch (path) {
            '/today' => dashboard(),
            '/plan/day' => planner(),
            '/tools' => tools(),
            '/circle' => family(),
            '/settings' => settings(),
            '/plan/lists' => lists(),
            '/plan/focus' => focus(),
            '/tools/prayer' => timetable(),
            '/tools/qibla' => qibla(),
            '/tools/hijri' => calendar(false),
            '/tools/ramadan' => calendar(true),
            '/tools/tasbih' => tasbih(),
            '/space' => space(),
            '/space/journal' => journalList(),
            '/space/journal/edit' => journalEditor(widget.itemId ?? 'new'),
            '/space/quiet' => quietTimer(),
            '/circle/new' => createCircle(),
            '/circle/invite' => circleInvite(),
            '/circle/report' => circleReport(),
            '/circle/calendar' => circleCalendar(widget.circleId ?? ''),
            '/circle/lists' => circleLists(widget.circleId ?? ''),
            '/circle/members' => circleMembers(widget.circleId ?? ''),
            '/circle/item' => circleItem(
              widget.circleId ?? '',
              widget.itemId ?? '',
            ),
            '/account/sign-in' => accountSignIn(),
            '/account' => accountHub(),
            '/account/plus' => accountPlus(),
            '/today/edit' => cards(),
            '/today/adapt' => adapt(),
            '/plan/review' => planner(review: true),
            _ => <Widget>[],
          };
    final nav = root
        ? List.generate(
            4,
            (i) => NavigationDestination(icon: Icon(icons[i]), label: tabs[i]),
          )
        : null;
    return Scaffold(
      body: SafeArea(
        child: Row(
          children: [
            if (root && wide)
              NavigationRail(
                selectedIndex: index,
                onDestinationSelected: (i) => go(paths[i]),
                labelType: NavigationRailLabelType.none,
                destinations: [
                  for (final n in nav!)
                    NavigationRailDestination(
                      icon: n.icon,
                      label: Text(n.label),
                    ),
                ],
              ),
            Expanded(
              child: Align(
                alignment: Alignment.topCenter,
                child: ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: split ? 1100 : 780),
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(20, 20, 20, 100),
                    child: stack([
                      if (!child &&
                          !welcome &&
                          routes.indexOf(path) < titles.length)
                        Row(
                          children: [
                            if (!root)
                              BackButton(
                                onPressed: () => context.canPop()
                                    ? context.pop()
                                    : context.go('/today'),
                              ),
                            Expanded(
                              child: Text(
                                switch (path) {
                                  '/space/journal/edit' => l.journal,
                                  '/circle/calendar' => l.plan,
                                  '/circle/lists' => l.lists,
                                  '/circle/members' => l.members,
                                  '/circle/item' => l.circle,
                                  _ => titles[routes.indexOf(path)],
                                },
                                style: const TextStyle(
                                  fontSize: 38,
                                  fontFamily: "Editorial",
                                  height: 1.12,
                                ),
                              ),
                            ),
                            if (root && index == 1 && calendarView == 2) ...[
                              IconButton.filled(
                                tooltip: l.add,
                                onPressed: () => editor(),
                                icon: const Icon(Icons.add),
                                style: IconButton.styleFrom(
                                  minimumSize: const Size(48, 48),
                                ),
                              ),
                              const SizedBox(width: 8),
                            ],
                            if (root)
                              IconButton.filledTonal(
                                tooltip: l.settings,
                                onPressed: () => go('/settings'),
                                icon: const Icon(Icons.person_outline),
                                style: IconButton.styleFrom(
                                  backgroundColor: tone(0),
                                  minimumSize: const Size(48, 48),
                                ),
                              ),
                          ],
                        ),
                      if (split && root)
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: panel([
                                heading(l.weekly),
                                for (int i = 0; i < 7; i++)
                                  Builder(
                                    builder: (_) {
                                      final v = day.add(
                                        Duration(days: i - day.weekday + 1),
                                      );
                                      return link(
                                        stamp(v),
                                        day == v
                                            ? Icons.check_circle
                                            : Icons.calendar_today,
                                        () => choose(v),
                                        agenda
                                            .on(v)
                                            .map((e) => e.task['title'])
                                            .join(' · '),
                                      );
                                    },
                                  ),
                              ]),
                            ),
                            const SizedBox(width: 20),
                            Expanded(child: stack(items)),
                          ],
                        )
                      else
                        ...items,
                    ]),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
      floatingActionButton:
          root && (index == 0 || index == 1 && calendarView != 2)
          ? FloatingActionButton(
              tooltip: l.add,
              onPressed: () => editor(),
              child: const Icon(Icons.add),
            )
          : null,
      bottomNavigationBar: root && !wide
          ? NavigationBar(
              labelBehavior: MediaQuery.textScalerOf(context).scale(14) > 18
                  ? NavigationDestinationLabelBehavior.alwaysHide
                  : NavigationDestinationLabelBehavior.alwaysShow,
              selectedIndex: index,
              destinations: nav!,
              onDestinationSelected: (i) => go(paths[i]),
            )
          : null,
    );
  }

  Widget language() => panel([
    heading(l.language),
    link(
      l.deviceLanguage,
      d['lang'] == null ? Icons.check_circle : Icons.language,
      () => save((x) => x.remove('lang')),
    ),
    for (final e in languages.entries)
      link(
        e.value,
        e.key == d['lang'] ? Icons.check_circle : Icons.circle_outlined,
        () => save((x) => x['lang'] = e.key),
      ),
  ]);
  Widget style() => panel([
    heading(l.style),
    choices(
      [l.simple, l.standard, l.expressive],
      d['style'],
      (i) => save((x) => x['style'] = i),
    ),
    toggle(l.dark, dark, (b) => save((x) => x['dark'] = b)),
    Text(l.textSize),
    choices(
      ['100%', '125%', '150%', '200%'],
      d['size'] ?? 0,
      (i) => save((x) => x['size'] = i),
    ),
    toggle(
      l.contrast,
      d['contrast'] == true,
      (b) => save((x) => x['contrast'] = b),
    ),
    toggle(l.motion, d['motion'] == true, (b) => save((x) => x['motion'] = b)),
    Text(l.speechRate),
    choices(
      ['0.75×', '1×', '1.25×', '1.5×'],
      d['speed'] ?? 1,
      (i) => save((x) => x['speed'] = i),
    ),
    TextButton(
      onPressed: () async {
        if (await confirm(l.reset, l.style))
          await save((x) {
            x['style'] = 1;
            for (final k in ['dark', 'size', 'motion', 'contrast', 'speed']) {
              x.remove(k);
            }
          });
      },
      child: Text(l.reset),
    ),
  ]);
  List<Widget> onboard() {
    final int stage = d['stage'];
    void next() => save((x) => x['stage'] = stage + 1);
    return [
      if (stage > 0)
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: BackButton(
            onPressed: () => save((x) => x['stage'] = stage - 1),
          ),
        ),
      LinearProgressIndicator(value: (stage + 1) / 8),
      const SizedBox(height: 20),
      ClipRRect(
        borderRadius: BorderRadius.circular(28),
        child: CustomPaint(
          painter: Horizon(Directionality.of(context) == TextDirection.rtl),
          child: const SizedBox(height: 135),
        ),
      ),
      const Center(
        child: Text(
          'My Muslim Life',
          style: TextStyle(fontSize: 32, fontFamily: 'Editorial'),
        ),
      ),
      ...switch (stage) {
        0 => [language()],
        1 => [heading(l.welcome), Text(l.local)],
        2 => [
          heading(l.age),
          for (final a in ['adult', 'teen'])
            btn(
              a == 'adult' ? l.adult : l.teen,
              () => save(
                (x) => x
                  ..['age'] = a
                  ..['stage'] = 3,
              ),
            ),
          btn(l.child, () => newChild(first: true)),
        ],
        3 => [
          heading(l.priority),
          ...cardSwitches(),
          familyPriority(),
          TextButton(
            onPressed: () => save((x) {
              x['hidden'] = [];
              x.remove('familyPin');
              x['stage'] = 4;
            }),
            child: Text(l.skip),
          ),
        ],
        4 => [location()],
        5 => [style()],
        6 => [notifications()],
        _ => [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final s in [l.starterWalk, l.starterRead, l.starterFamily])
                ActionChip(
                  label: Text(s),
                  onPressed: () => editor(first: true, initialTitle: s),
                ),
            ],
          ),
          btn(l.add, () => editor(first: true)),
        ],
      },
      if (stage != 2)
        btn(
          stage == 1
              ? l.guest
              : stage == 7
              ? l.skip
              : l.next,
          next,
        ),
    ];
  }

  List<Widget> settings() => [
    Text(l.local),
    if (d['age'] == 'adult') lockSetting(),
    link(l.account, Icons.account_circle_outlined, () => go('/account')),
    link(l.circle, Icons.groups_outlined, () => go('/circle')),
    link(l.prayer, Icons.mosque_outlined, () => go('/tools/prayer'), source),
    link(
      l.helpPrivacy,
      Icons.help_outline,
      () => dialog<void>(
        l.helpPrivacy,
        (c, _) => stack([
          Text(l.privacyInfo),
          heading(l.alerts),
          Text(l.delay),
          Text(l.exactInfo),
          heading(l.prayer),
          Text(source),
          if (kDebugMode && d['age'] == 'adult') ...[
            Text(l.shareCity),
            Text(l.unreviewed),
          ],
          heading(l.calendar),
          Text(l.estimate),
          btn(l.diagnostics, diagnose),
        ]),
      ),
    ),
    link(l.clearAlerts, Icons.notifications_off_outlined, () async {
      if (!await confirm(l.clearAlerts, l.clearInfo)) return;
      try {
        await native.invokeMethod('clearAlerts');
      } catch (_) {
        if (mounted) msg(l.error);
      }
    }),
    language(),
    style(),
    location(),
    notifications(),
    link(l.adjust, Icons.tune, () => go('/today/adapt')),
    link(l.edit, Icons.dashboard_customize, () => go('/today/edit')),
    link(l.pinClock, Icons.widgets_outlined, clockSettings),
    if (d['age'] == 'adult')
      link(l.exportData, Icons.save_alt, () async {
        var tasks = false, lists = false, details = false;
        final ok = await dialog<bool>(
          l.exportData,
          (c, set) => stack([
            Text(l.warning),
            toggle(
              l.task,
              tasks,
              (v) => set(() {
                tasks = v;
                if (!v) details = false;
              }),
            ),
            if (tasks)
              toggle(l.privateFields, details, (v) => set(() => details = v)),
            toggle(l.lists, lists, (v) => set(() => lists = v)),
            if (tasks || lists) btn(l.next, () => Navigator.pop(c, true)),
          ]),
        );
        if (ok != true || !mounted) return;
        try {
          final revision = life.revision;
          if (!await confirm(
                l.exportData,
                [
                  if (tasks) details ? l.privateFields : l.titlesOnly,
                  if (lists) l.lists,
                  l.warning,
                ].join('\n'),
              ) ||
              !mounted)
            return;
          validateRevision(revision, life.revision);
          await native.invokeMethod(
            'export',
            jsonEncode(
              exportScope(d, tasks: tasks, lists: lists, details: details),
            ),
          );
        } catch (_) {
          if (mounted) msg(l.error);
        }
      }),
    link(l.erase, Icons.delete_outline, () async {
      if (await confirm(l.erase)) {
        final messenger = ScaffoldMessenger.of(context);
        final message = l.error;
        messenger.clearSnackBars();
        try {
          await life.reset();
        } catch (_) {
          if (messenger.mounted)
            messenger.showSnackBar(SnackBar(content: Text(message)));
        }
      }
    }),
  ];
}
