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
  runApp(
    const MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        backgroundColor: Color(0xff0f3d2e),
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.mosque_outlined, size: 64, color: Color(0xffe9c46a)),
              SizedBox(height: 16),
              Text(
                'My Muslim Life',
                style: TextStyle(
                  fontFamily: 'Manrope',
                  fontWeight: FontWeight.w800,
                  fontSize: 26,
                  color: Colors.white,
                ),
              ),
              SizedBox(height: 24),
              SizedBox(
                width: 112,
                child: LinearProgressIndicator(color: Color(0xffe9c46a)),
              ),
            ],
          ),
        ),
      ),
    ),
  );
  await WidgetsBinding.instance.endOfFrame;
  try {
    initializeTimeZones();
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

// Design tokens (60/30/10): warm cream ground, deep emerald anchor,
// gold accent used sparingly (<=5% of dense UI). Contrast-checked AA.
const green = Color(0xff14532d), cream = Color(0xfff7f3e9);
const gold = Color(0xff7a5e14), goldOnDark = Color(0xffe9c46a);
const ink = Color(0xff14231c), mutedInk = Color(0xff5b6b62);
const darkGround = Color(0xff0b241c), darkSurface = Color(0xff123129);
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
          primary: dark ? const Color(0xff9cc5ae) : green,
          onPrimary: dark ? darkGround : const Color(0xfff7f3e9),
          primaryContainer: dark
              ? const Color(0xff1b4332)
              : const Color(0xffdcebe0),
          onPrimaryContainer: dark
              ? const Color(0xfff3eadb)
              : const Color(0xff0f3d2e),
          secondary: dark ? goldOnDark : gold,
          onSecondary: dark ? darkGround : const Color(0xfff7f3e9),
          secondaryContainer: dark
              ? const Color(0xff3a3222)
              : const Color(0xfff5ead2),
          onSecondaryContainer: dark
              ? const Color(0xfff3eadb)
              : const Color(0xff5c4710),
          surface: dark ? darkSurface : const Color(0xfffffdf7),
          onSurface: dark ? const Color(0xfff3eadb) : ink,
          onSurfaceVariant: dark ? const Color(0xffa7c4b5) : mutedInk,
          outlineVariant: dark
              ? const Color(0xff2a453a)
              : const Color(0xffe3dccb),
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
        floatingActionButtonTheme: FloatingActionButtonThemeData(
          backgroundColor: scheme.primary,
          foregroundColor: scheme.onPrimary,
          shape: const CircleBorder(),
          elevation: 2,
        ),
        outlinedButtonTheme: OutlinedButtonThemeData(
          style: ButtonStyle(
            minimumSize: const WidgetStatePropertyAll(Size(48, 48)),
            shape: WidgetStatePropertyAll(
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            ),
          ),
        ),
        textButtonTheme: const TextButtonThemeData(
          style: ButtonStyle(minimumSize: WidgetStatePropertyAll(Size(48, 48))),
        ),
        iconButtonTheme: const IconButtonThemeData(
          style: ButtonStyle(minimumSize: WidgetStatePropertyAll(Size(48, 48))),
        ),
        navigationBarTheme: NavigationBarThemeData(
          height: 80,
          elevation: 0,
          backgroundColor: scheme.surface,
          labelTextStyle: const WidgetStatePropertyAll(
            TextStyle(
              fontFamily: 'Manrope',
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
          indicatorColor: dark
              ? const Color(0xff1b4332)
              : const Color(0xffdcebe0),
        ),
        colorScheme: scheme,
        scaffoldBackgroundColor: dark ? darkGround : cream,
        cardTheme: CardThemeData(
          color: scheme.surface,
          elevation: 0,
          margin: EdgeInsets.zero,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(color: scheme.outlineVariant),
          ),
        ),
        dialogTheme: DialogThemeData(
          backgroundColor: scheme.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
        ),
        snackBarTheme: SnackBarThemeData(
          backgroundColor: dark ? const Color(0xff1b4332) : ink,
          contentTextStyle: const TextStyle(
            fontFamily: 'Manrope',
            color: Color(0xfff3eadb),
          ),
          actionTextColor: goldOnDark,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          behavior: SnackBarBehavior.floating,
        ),
        dividerTheme: DividerThemeData(color: scheme.outlineVariant),
        textTheme: TextTheme(
          headlineMedium: TextStyle(
            fontSize: 28,
            fontWeight: FontWeight.w800,
            letterSpacing: -.6,
            height: 1.15,
            color: scheme.onSurface,
          ),
          titleLarge: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w800,
            letterSpacing: -.4,
            height: 1.2,
            color: scheme.onSurface,
          ),
          titleMedium: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            height: 1.3,
            color: scheme.onSurface,
          ),
          bodyLarge: TextStyle(
            fontSize: 16,
            height: 1.5,
            color: scheme.onSurface,
          ),
          bodyMedium: TextStyle(
            fontSize: 14,
            height: 1.45,
            color: scheme.onSurface,
          ),
          bodySmall: TextStyle(
            fontSize: 12,
            height: 1.4,
            color: scheme.onSurfaceVariant,
          ),
          labelLarge: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w700,
          ),
        ),
        listTileTheme: ListTileThemeData(
          iconColor: scheme.primary,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
        progressIndicatorTheme: ProgressIndicatorThemeData(
          color: scheme.primary,
          linearTrackColor: scheme.primaryContainer,
          borderRadius: BorderRadius.circular(8),
        ),
        bottomSheetTheme: BottomSheetThemeData(
          backgroundColor: scheme.surface,
          showDragHandle: true,
        ),
        chipTheme: ChipThemeData(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
          shape: const StadiumBorder(),
          selectedColor: dark
              ? const Color(0xff1b4332)
              : const Color(0xffdcebe0),
          side: BorderSide(color: scheme.outlineVariant),
        ),
        inputDecorationTheme: InputDecorationTheme(
          fillColor: scheme.surface,
          enabledBorder: OutlineInputBorder(
            borderSide: BorderSide(color: scheme.outlineVariant),
            borderRadius: BorderRadius.circular(16),
          ),
          filled: true,
          focusedBorder: OutlineInputBorder(
            borderSide: BorderSide(color: scheme.primary, width: 2),
            borderRadius: BorderRadius.circular(16),
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.all(Radius.circular(16)),
          ),
        ),
        filledButtonTheme: const FilledButtonThemeData(
          style: ButtonStyle(
            textStyle: WidgetStatePropertyAll(
              TextStyle(
                fontFamily: 'Manrope',
                fontWeight: FontWeight.w800,
                fontSize: 15,
              ),
            ),
            shape: WidgetStatePropertyAll(StadiumBorder()),
            minimumSize: WidgetStatePropertyAll(Size(48, 52)),
          ),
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
  Agenda? _agenda;
  int _agendaRevision = -1;
  Agenda get agenda {
    if (_agenda == null || _agendaRevision != life.revision) {
      _agenda = Agenda(d);
      _agendaRevision = life.revision;
    }
    return _agenda!;
  }

  tz.TZDateTime get now => tz.TZDateTime.from(life.clock(), agenda.zone);
  DateTime get today => civil(now);
  bool authPending = false;
  // Per-second clock for countdowns only; listening widgets rebuild
  // alone instead of the whole page every second.
  final tick = ValueNotifier<int>(0);
  int? _expiryHandledFor;
  final List<int> tasbihUndo = [];
  final journalSearch = TextEditingController();
  bool journalUnlocked = false;
  int circleFilter = 0;
  int? planCategory;
  Timer? _journalDebounce;
  void setJournalQuery(String _) {
    _journalDebounce?.cancel();
    _journalDebounce = Timer(const Duration(milliseconds: 250), () {
      if (mounted) setState(() {});
    });
  }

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
  static final _stampFormats = <String, DateFormat>{};
  String stamp(DateTime dt) =>
      (_stampFormats[lang] ??= DateFormat.yMMMEd(lang)).format(dt);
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
    if (!mounted || ModalRoute.of(context)?.isCurrent != true) return;
    tick.value++;
    // Whole-page rebuild only when the minute changes (prayer times,
    // dates, task visibility). Second-level countdowns listen to
    // [tick] and rebuild just their own subtree.
    final end = d['end'];
    if (end is int &&
        now.millisecondsSinceEpoch >= end &&
        _expiryHandledFor != end) {
      _expiryHandledFor = end;
      setState(() {});
    } else if (now.second == 0 &&
        const {
          '/today',
          '/plan/day',
          '/plan/review',
          '/plan/focus',
          '/tools',
          '/tools/prayer',
          '/tools/ramadan',
          '/child/today',
        }.contains(widget.path)) {
      setState(() {});
    }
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
    _journalDebounce?.cancel();
    journalSearch.dispose();
    WidgetsBinding.instance.removeObserver(this);
    ticker.cancel();
    tick.dispose();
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

  Future<bool> save(
    void Function(Data) fn, [
    String? feedback,
    bool syncAlarms = true,
  ]) async {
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
    if (syncAlarms) await sync();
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
        ? [0xff1b4332, 0xff3a3222, 0xff2a352e, 0xff1e3a32]
        : [0xffdcebe0, 0xfff5ead2, 0xffe8e2d2, 0xffdde8e2])[n % 4],
  );
  Widget heading(String s) => Text(
    s,
    style: const TextStyle(
      fontWeight: FontWeight.w800,
      letterSpacing: -.55,
      fontSize: 22,
      height: 1.2,
    ),
  );
  Widget panel(List<Widget> items, [int? tint]) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(16),
      border: Border.all(
        color: Theme.of(context).colorScheme.onSurface.withValues(alpha: .065),
      ),
      boxShadow: const [
        BoxShadow(
          color: Color(0x0d14231c),
          blurRadius: 18,
          offset: Offset(0, 5),
        ),
      ],
      color: tint == null ? Theme.of(context).colorScheme.surface : tone(tint),
    ),
    child: Material(type: MaterialType.transparency, child: stack(items)),
  );
  Widget shortcut(String title, IconData icon, String route, int n) {
    final ink = dark
        ? Colors.white
        : [green, gold, const Color(0xff3d5a45), const Color(0xff8a5a2b)][n %
              4];
    return Material(
      color: Theme.of(context).colorScheme.surface,
      borderRadius: BorderRadius.circular(16),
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
          leading: CircleAvatar(
            radius: 18,
            backgroundColor: tone(0),
            foregroundColor: Theme.of(context).colorScheme.primary,
            child: Icon(icon, size: 20),
          ),
          title: Text(
            label,
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
          subtitle: sub == null
              ? null
              : Text(
                  sub,
                  style: TextStyle(
                    fontSize: 13,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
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
  Widget largeNavigation(int index) {
    final labels = tabs;
    final colors = Theme.of(context).colorScheme;
    return Material(
      color: colors.surface,
      child: SafeArea(
        top: false,
        minimum: const EdgeInsets.all(8),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(context).height * .4,
          ),
          child: SingleChildScrollView(
            primary: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final start in [0, 2])
                  Row(
                    children: [
                      for (final i in [start, start + 1])
                        Expanded(
                          child: Semantics(
                            selected: i == index,
                            child: TextButton(
                              style: TextButton.styleFrom(
                                backgroundColor: i == index ? tone(0) : null,
                                foregroundColor: i == index
                                    ? colors.primary
                                    : colors.onSurface,
                                minimumSize: const Size(48, 52),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 4,
                                  vertical: 6,
                                ),
                              ),
                              onPressed: () => go(paths[i]),
                              child: Wrap(
                                spacing: 6,
                                alignment: WrapAlignment.center,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  Icon(icons[i], size: 22),
                                  Text(labels[i], textAlign: TextAlign.center),
                                ],
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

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
            (i) => NavigationDestination(
              icon: Icon(icons[i]),
              selectedIcon: Icon(
                const [
                  Icons.wb_sunny,
                  Icons.calendar_month,
                  Icons.people,
                  Icons.widgets,
                ][i],
              ),
              label: tabs[i],
            ),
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
                labelType: NavigationRailLabelType.all,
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
                    key: ValueKey((path, d['stage'])),
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
                    child: _Arrival(
                      child: stack([
                        if (!child &&
                            !welcome &&
                            routes.indexOf(path) < titles.length)
                          Row(
                            children: [
                              if (!root)
                                BackButton(
                                  onPressed: () => context.canPop()
                                      ? Navigator.of(context).maybePop()
                                      : context.go('/today'),
                                ),
                              Expanded(
                                child: Semantics(
                                  header: true,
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
                                      fontSize: 31,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: -.85,
                                      height: 1.12,
                                    ),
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
                              const SizedBox(width: 16),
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
      bottomNavigationBar: welcome && !child && d['stage'] == 0
          ? SafeArea(
              top: false,
              minimum: const EdgeInsets.fromLTRB(16, 8, 16, 12),
              child: btn(l.next, () => save((x) => x['stage'] = 1)),
            )
          : root && !wide
          ? MediaQuery.textScalerOf(context).scale(14) > 18
                ? largeNavigation(index)
                : NavigationBar(
                    labelBehavior:
                        NavigationDestinationLabelBehavior.alwaysShow,
                    selectedIndex: index,
                    destinations: nav!,
                    onDestinationSelected: (i) => go(paths[i]),
                  )
          : null,
    );
  }

  Widget language() => panel([
    heading(l.language),
    Column(
      children: [
        for (final entry in <String?, String>{
          null: l.deviceLanguage,
          ...languages,
        }.entries)
          Material(
            color: Colors.transparent,
            child: ListTile(
              minTileHeight: 48,
              selected: d['lang'] == entry.key,
              selectedTileColor: tone(0),
              leading: Icon(
                d['lang'] == entry.key
                    ? Icons.radio_button_checked
                    : Icons.radio_button_unchecked,
              ),
              title: Text(
                entry.value,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              onTap: () => save((x) {
                if (entry.key == null) {
                  x.remove('lang');
                } else {
                  x['lang'] = entry.key;
                }
              }),
            ),
          ),
      ],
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
      if (stage != 0) const SizedBox(height: 16),
      ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: RepaintBoundary(
          child: CustomPaint(
            painter: Horizon(Directionality.of(context) == TextDirection.rtl),
            child: const SizedBox(height: 136),
          ),
        ),
      ),
      Center(
        child: Semantics(
          header: true,
          child: const Text(
            'My Muslim Life',
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.w800,
              letterSpacing: -.8,
            ),
          ),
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
      if (stage != 0 && stage != 2)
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
    prayerGuide(),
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

class _Arrival extends StatelessWidget {
  const _Arrival({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) return child;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOutCubic,
      builder: (_, value, content) => Transform.translate(
        offset: Offset(0, 14 * (1 - value)),
        child: content,
      ),
      child: child,
    );
  }
}
