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
import 'core/habit.dart';
import 'core/horizon.dart';
import 'core/store.dart';
import 'core/tokens.dart';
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
part 'features/habit/habit.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(
    const MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        backgroundColor: emeraldDeep,
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.mosque_outlined, size: 64, color: goldOnDark),
              SizedBox(height: AppSpace.md),
              Text(
                'My Muslim Life',
                style: TextStyle(
                  fontFamily: 'Manrope',
                  fontWeight: FontWeight.w800,
                  fontSize: 26,
                  color: cream,
                ),
              ),
              SizedBox(height: AppSpace.lg),
              SizedBox(
                width: 112,
                child: LinearProgressIndicator(color: goldOnDark),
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
        debugShowCheckedModeBanner: false,
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: const [
          AppLocalizations.delegate,
          ...GlobalMaterialLocalizations.delegates,
        ],
        theme: appTheme(dark: false, contrast: false, lang: 'en'),
        darkTheme: appTheme(dark: true, contrast: false, lang: 'en'),
        home: const _BootError(),
      ),
    );
  }
}

/// Shown when the encrypted store will not open. Retry alone is a trap on a
/// corrupt database, so this also explains the situation (existing strings
/// only) and offers the confirmed erase-and-start-again recovery that
/// Settings uses, via [eraseLocalStore].
class _BootError extends StatefulWidget {
  const _BootError();
  @override
  State<_BootError> createState() => _BootErrorState();
}

class _BootErrorState extends State<_BootError> {
  bool busy = false;
  bool failed = false;

  Future<void> erase() async {
    final l = AppLocalizations.of(context)!;
    final scheme = Theme.of(context).colorScheme;
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(l.erase),
        content: Text(l.privacyInfo),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: Text(l.cancel),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: scheme.error,
              foregroundColor: scheme.onError,
            ),
            onPressed: () => Navigator.pop(c, true),
            child: Text(l.remove),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    setState(() {
      busy = true;
      failed = false;
    });
    try {
      await eraseLocalStore();
      await main();
    } catch (_) {
      if (mounted)
        setState(() {
          busy = false;
          failed = true;
        });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpace.lg),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: AppSpace.md,
                children: [
                  Icon(Icons.error_outline, size: 56, color: scheme.error),
                  Semantics(
                    header: true,
                    child: Text(
                      l.retry,
                      style: Theme.of(context).textTheme.headlineMedium,
                    ),
                  ),
                  Text(l.privacyInfo),
                  Text(l.local),
                  if (failed)
                    Text(l.error, style: TextStyle(color: scheme.error)),
                  const SizedBox(height: AppSpace.sm),
                  FilledButton(
                    onPressed: busy ? null : main,
                    child: Text(l.retry),
                  ),
                  const SizedBox(height: AppSpace.sm),
                  OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: scheme.error,
                      side: BorderSide(color: scheme.error),
                      minimumSize: const Size(48, 52),
                      shape: const StadiumBorder(),
                    ),
                    onPressed: busy ? null : erase,
                    child: Text(l.erase),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// Design tokens live in core/tokens.dart (colors, AppSpace, AppRadius,
// AppType, script helpers) and are visible to every part of this library.

/// Button hierarchy for [Home.btn]: one filled [primary] per viewport,
/// [secondary] (outlined) for the alternatives beside it, [text] for quiet
/// actions. Destructive is orthogonal: `btn(label, action, destructive:
/// true)` renders in the error color at any variant.
enum BtnVariant { primary, secondary, text }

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

/// Builds the full theme for one (dark, contrast, language) combination.
/// Pure and comparatively expensive (`ColorScheme.fromSeed` plus the whole
/// [ThemeData]), so callers cache the result: a save that changes none of
/// the three inputs must not rebuild it. Language matters because Arabic/
/// Urdu (and Hindi/Bengali) need zero letter-spacing, taller line-heights
/// and a larger reading-size floor than Latin; see core/tokens.dart.
ThemeData appTheme({
  required bool dark,
  required bool contrast,
  required String lang,
}) {
  final scheme =
      ColorScheme.fromSeed(
        contrastLevel: contrast ? 1 : 0,
        seedColor: green,
        brightness: dark ? Brightness.dark : Brightness.light,
      ).copyWith(
        primary: dark ? primaryOnDark : green,
        onPrimary: dark ? darkGround : cream,
        primaryContainer: dark ? emeraldMid : emeraldTint,
        onPrimaryContainer: dark ? creamSoft : emeraldDeep,
        secondary: dark ? goldOnDark : gold,
        onSecondary: dark ? darkGround : cream,
        secondaryContainer: dark ? goldTintDark : goldTint,
        onSecondaryContainer: dark ? creamSoft : goldDeep,
        surface: dark ? darkSurface : surfaceLight,
        onSurface: dark ? creamSoft : ink,
        onSurfaceVariant: dark ? onSurfaceVariantDark : mutedInk,
        outlineVariant: dark ? outlineDark : outlineLight,
        // Explicit error roles: destructive UI is this red in both themes,
        // not a seed-derived default.
        error: dark ? errorDark : errorLight,
        onError: dark ? onErrorDark : onErrorLight,
        errorContainer: dark ? errorContainerDark : errorContainerLight,
        onErrorContainer: dark ? onErrorContainerDark : onErrorContainerLight,
      );
  final tracking = noTracking(lang) ? 0.0 : null;
  TextStyle display(double size, double latinTracking) => TextStyle(
    fontSize: size,
    fontWeight: FontWeight.w800,
    letterSpacing: tracking ?? latinTracking,
    height: headingHeight(lang),
    color: scheme.onSurface,
  );
  TextStyle body(double size, {Color? color, FontWeight? weight}) => TextStyle(
    fontSize: size,
    fontWeight: weight,
    height: bodyHeight(lang),
    color: color ?? scheme.onSurface,
  );
  return ThemeData(
    fontFamily: 'Manrope',
    // Manrope/Editorial have no Arabic, Urdu, Hindi or Bengali glyphs;
    // name the system script faces so fallback metrics are deliberate.
    fontFamilyFallback: const [
      'Noto Nastaliq Urdu',
      'Noto Naskh Arabic',
      'Noto Sans Devanagari',
      'Noto Sans Bengali',
    ],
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
          RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.md),
          ),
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
          fontSize: AppType.caption,
          fontWeight: FontWeight.w700,
        ),
      ),
      indicatorColor: dark ? emeraldMid : emeraldTint,
    ),
    colorScheme: scheme,
    scaffoldBackgroundColor: dark ? darkGround : cream,
    cardTheme: CardThemeData(
      color: scheme.surface,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.md),
        side: BorderSide(color: scheme.outlineVariant),
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: scheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.lg),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: dark ? emeraldMid : ink,
      contentTextStyle: const TextStyle(
        fontFamily: 'Manrope',
        color: creamSoft,
      ),
      actionTextColor: goldOnDark,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.sm),
      ),
      behavior: SnackBarBehavior.floating,
    ),
    dividerTheme: DividerThemeData(color: scheme.outlineVariant),
    // Complete scale (12/13/14/16/18/22/28/31): nothing falls through to
    // Material defaults, and reading body never sits below the floor.
    textTheme: TextTheme(
      displayLarge: display(AppType.pageTitle, -.85),
      displayMedium: display(AppType.headline, -.6),
      displaySmall: display(AppType.heading, -.4),
      headlineLarge: display(AppType.pageTitle, -.85),
      headlineMedium: display(AppType.headline, -.6),
      headlineSmall: display(AppType.heading, -.4),
      titleLarge: display(AppType.heading, -.4),
      titleMedium: TextStyle(
        fontSize: AppType.body,
        fontWeight: FontWeight.w700,
        height: headingHeight(lang),
        color: scheme.onSurface,
      ),
      titleSmall: TextStyle(
        fontSize: AppType.bodySmall,
        fontWeight: FontWeight.w700,
        height: headingHeight(lang),
        color: scheme.onSurface,
      ),
      bodyLarge: body(AppType.body),
      bodyMedium: body(bodyFloor(lang)),
      bodySmall: body(AppType.caption, color: scheme.onSurfaceVariant),
      labelLarge: const TextStyle(
        fontSize: AppType.bodySmall,
        fontWeight: FontWeight.w700,
      ),
      labelMedium: const TextStyle(
        fontSize: AppType.label,
        fontWeight: FontWeight.w700,
      ),
      labelSmall: const TextStyle(
        fontSize: AppType.caption,
        fontWeight: FontWeight.w700,
      ),
    ),
    listTileTheme: ListTileThemeData(
      iconColor: scheme.primary,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
    ),
    progressIndicatorTheme: ProgressIndicatorThemeData(
      color: scheme.primary,
      linearTrackColor: scheme.primaryContainer,
      borderRadius: BorderRadius.circular(AppRadius.xs),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: scheme.surface,
      showDragHandle: true,
    ),
    chipTheme: ChipThemeData(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpace.sm,
        vertical: AppSpace.sm,
      ),
      shape: const StadiumBorder(),
      selectedColor: dark ? emeraldMid : emeraldTint,
      side: BorderSide(color: scheme.outlineVariant),
    ),
    inputDecorationTheme: InputDecorationTheme(
      fillColor: scheme.surface,
      enabledBorder: OutlineInputBorder(
        borderSide: BorderSide(color: scheme.outlineVariant),
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
      filled: true,
      focusedBorder: OutlineInputBorder(
        borderSide: BorderSide(color: scheme.primary, width: 2),
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
      border: const OutlineInputBorder(
        borderRadius: BorderRadius.all(Radius.circular(AppRadius.md)),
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
  );
}

class App extends ConsumerStatefulWidget {
  const App({super.key});
  @override
  ConsumerState<App> createState() => _App();
}

class _App extends ConsumerState<App> {
  late final life = ref.read(provider);
  // Cached theme: rebuilt only when dark/contrast/language actually change,
  // not on every save (a tasbih tap must not re-run fromSeed + ThemeData).
  (bool, bool, String)? _themeKey;
  ThemeData? _theme;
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
    final contrast =
        d['contrast'] == true || MediaQuery.highContrastOf(context);
    final lang =
        d['lang'] as String? ??
        WidgetsBinding.instance.platformDispatcher.locale.languageCode;
    final key = (dark as bool, contrast, lang);
    if (_themeKey != key) {
      _themeKey = key;
      _theme = appTheme(dark: key.$1, contrast: key.$2, lang: key.$3);
    }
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
      theme: _theme,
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
  // Ephemeral per-tab UI state, restored when a tab root is recreated by
  // `context.go` tab switches (which dispose the previous root). Scroll
  // offset is preserved separately via PageStorageKey in build. Journal
  // unlock/search and tasbih undo are deliberately not preserved here:
  // unlock must not outlive its screen, and those are pushed routes.
  // Keyed by the Life instance (weakly, via Expando) so a fresh app/test
  // never inherits another instance's tab state.
  static final _tabState = Expando<Map<String, Map<String, Object?>>>();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    ticker;
    final saved = _tabState[life]?[widget.path];
    if (saved != null && paths.contains(widget.path)) {
      selected = saved['selected'] as DateTime?;
      calendarView = saved['calendarView'] as int? ?? calendarView;
      planCategory = saved['planCategory'] as int?;
      circleFilter = saved['circleFilter'] as int? ?? circleFilter;
    }
    // Alarm sync scans the agenda and calls the platform channel; defer it
    // past the first frame so it never blocks the page becoming visible.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) sync();
    });
  }

  @override
  void dispose() {
    if (paths.contains(widget.path)) {
      (_tabState[life] ??= {})[widget.path] = {
        'selected': selected,
        'calendarView': calendarView,
        'planCategory': planCategory,
        'circleFilter': circleFilter,
      };
    }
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

  Color tone(int n) => (dark ? darkTones : lightTones)[n % 4];

  /// Section heading. Letter-spacing is dropped for joining scripts
  /// (Arabic/Urdu letters disconnect under negative tracking) and the
  /// line-height grows so Nastaliq ascenders/descenders are not clipped.
  Widget heading(String s) => Text(
    s,
    style: TextStyle(
      fontWeight: FontWeight.w800,
      letterSpacing: noTracking(lang) ? 0 : -.55,
      fontSize: AppType.heading,
      height: headingHeight(lang),
    ),
  );

  /// Card surface: equal [AppSpace.lg] padding on all sides, token radius,
  /// outline-variant border (visible in dark, where the light-theme shadow
  /// is dropped and the border carries the separation).
  Widget panel(List<Widget> items, [int? tint]) => Container(
    padding: const EdgeInsets.all(AppSpace.lg),
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(AppRadius.md),
      border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
      boxShadow: dark
          ? null
          : const [
              BoxShadow(
                color: panelShadow,
                blurRadius: 18,
                offset: Offset(0, 5),
              ),
            ],
      color: tint == null ? Theme.of(context).colorScheme.surface : tone(tint),
    ),
    child: Material(type: MaterialType.transparency, child: stack(items)),
  );
  Widget shortcut(String title, IconData icon, String route, int n) {
    final ink = dark ? cream : shortcutInks[n % 4];
    return Material(
      color: Theme.of(context).colorScheme.surface,
      borderRadius: BorderRadius.circular(AppRadius.md),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => go(route),
        child: Padding(
          padding: const EdgeInsets.all(AppSpace.md),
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
              style: const TextStyle(
                fontSize: AppType.body,
                fontWeight: FontWeight.w800,
              ),
            ),
          ], gap: AppSpace.sm),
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
        spacing: AppSpace.md,
        runSpacing: AppSpace.md,
        children: [
          for (final w in children)
            SizedBox(
              width: (box.maxWidth - AppSpace.md * (count - 1)) / count,
              child: w,
            ),
        ],
      );
    },
  );

  /// Vertical rhythm: [AppSpace.sm] inside a group, [AppSpace.lg] between
  /// groups, [AppSpace.md] (default) for a panel/dialog's own contents.
  /// Page-level stacks pass `gap: AppSpace.lg`; tight in-group stacks pass
  /// `gap: AppSpace.sm`.
  Widget stack(List<Widget> items, {double gap = AppSpace.md}) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: gap,
    children: items,
  );
  Widget row(List<Widget> items) => Wrap(
    spacing: AppSpace.sm,
    runSpacing: AppSpace.sm,
    crossAxisAlignment: WrapCrossAlignment.center,
    children: items,
  );

  /// The one button helper. Default is the filled primary; demote every
  /// competing action beside it with [BtnVariant.secondary] or
  /// [BtnVariant.text] so a viewport keeps a single filled primary.
  /// `destructive: true` renders any variant in the error color.
  /// A null [action] disables the button.
  Widget btn(
    String text,
    VoidCallback? action, {
    BtnVariant variant = BtnVariant.primary,
    bool destructive = false,
  }) {
    final scheme = Theme.of(context).colorScheme;
    final label = Text(text, textAlign: TextAlign.center);
    return switch (variant) {
      BtnVariant.primary => FilledButton(
        onPressed: action,
        style: destructive
            ? FilledButton.styleFrom(
                backgroundColor: scheme.error,
                foregroundColor: scheme.onError,
              )
            : null,
        child: label,
      ),
      BtnVariant.secondary => OutlinedButton(
        onPressed: action,
        style: OutlinedButton.styleFrom(
          foregroundColor: destructive ? scheme.error : scheme.primary,
          side: BorderSide(color: destructive ? scheme.error : scheme.primary),
          minimumSize: const Size(48, 52),
          shape: const StadiumBorder(),
        ),
        child: label,
      ),
      BtnVariant.text => TextButton(
        onPressed: action,
        style: destructive
            ? TextButton.styleFrom(foregroundColor: scheme.error)
            : null,
        child: label,
      ),
    };
  }

  /// Shared empty state: icon, headline, optional muted line, optional
  /// single action. Feature screens pass localized strings; chrome stays.
  /// Example: `emptyState(icon: Icons.list_alt, title: l.empty,
  /// actionLabel: l.add, onAction: () => editor())`.
  Widget emptyState({
    required IconData icon,
    required String title,
    String? message,
    String? actionLabel,
    VoidCallback? onAction,
  }) {
    final scheme = Theme.of(context).colorScheme;
    return panel([
      Center(
        child: CircleAvatar(
          radius: 28,
          backgroundColor: tone(0),
          foregroundColor: scheme.primary,
          child: Icon(icon, size: 28),
        ),
      ),
      Text(
        title,
        textAlign: TextAlign.center,
        style: TextStyle(
          fontSize: AppType.title,
          fontWeight: FontWeight.w800,
          letterSpacing: noTracking(lang) ? 0 : -.3,
          height: headingHeight(lang),
        ),
      ),
      if (message != null)
        Text(
          message,
          textAlign: TextAlign.center,
          style: TextStyle(color: scheme.onSurfaceVariant),
        ),
      if (actionLabel != null && onAction != null) btn(actionLabel, onAction),
    ]);
  }

  Widget link(
    String label,
    IconData icon,
    VoidCallback tap, [
    String? sub,
    bool destructive = false,
  ]) {
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: Colors.transparent,
      child: ListTile(
        contentPadding: EdgeInsets.zero,
        leading: CircleAvatar(
          radius: 18,
          backgroundColor: destructive ? scheme.errorContainer : tone(0),
          foregroundColor: destructive
              ? scheme.onErrorContainer
              : scheme.primary,
          child: Icon(icon, size: 20),
        ),
        title: Text(
          label,
          style: TextStyle(
            fontWeight: FontWeight.w700,
            color: destructive ? scheme.error : null,
          ),
        ),
        subtitle: sub == null
            ? null
            : Text(
                sub,
                style: TextStyle(
                  fontSize: AppType.label,
                  color: scheme.onSurfaceVariant,
                ),
              ),
        onTap: tap,
      ),
    );
  }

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
            insetPadding: const EdgeInsets.all(AppSpace.md),
            scrollable: true,
            title: Text(
              title,
              style: noTracking(lang)
                  ? TextStyle(
                      fontSize: AppType.heading,
                      fontWeight: FontWeight.w800,
                      height: headingHeight(lang),
                    )
                  : const TextStyle(fontFamily: 'Editorial', fontSize: 25),
            ),
            content: SizedBox(width: 440, child: content(c, set)),
            actions: [TextButton(onPressed: cancel, child: Text(l.cancel))],
          ),
        ),
      );
    },
  );
  Future<bool> confirm(
    String title, [
    String? body,
    String? verb,
    bool? destructive,
  ]) async {
    // Destructive titles (existing localized strings only): the primary
    // button repeats the verb in the error color, never "Continue" in
    // emerald. The read-only imported-task dialog asks "Delete?" in its
    // body, so a body naming the delete verb is destructive too.
    final destructiveTitles = <String, String>{
      l.remove: l.remove,
      l.erase: l.remove,
      // "Discard changes?" -> button reads "Discard changes".
      l.discard: l.discard.replaceAll(RegExp(r'[?؟]\s*$'), ''),
      l.block: l.block,
      l.leave: l.leave,
      l.resetTable: l.resetTable,
      l.reset: l.reset,
    };
    final bodyDeletes = body != null && body.contains(l.remove);
    final isDestructive =
        destructive ??
        (destructiveTitles.containsKey(title) ||
            (title == l.readOnly && bodyDeletes));
    final label =
        verb ??
        destructiveTitles[title] ??
        (isDestructive
            ? l.remove
            : switch (title) {
                _ when title == l.save || title == l.keep => title,
                _ when title == l.later => l.later,
                _ when title == l.clearAlerts => l.clearAlerts,
                _ when title == l.exportData => l.exportData,
                _ when title == l.shareMeals => l.shareMeals,
                _ when title == l.load => l.load,
                _ when title == l.backHome => l.backHome,
                _ when title == l.trip => l.trip,
                _ when title == l.quiet => l.quiet,
                _ when title == l.nearby => l.nearby,
                _ when title == l.appLock => l.appLock,
                _ when title == l.quietHours => l.save,
                _ when title == l.preview => l.save,
                _ when title == l.lists => l.save,
                _ when title == l.readOnly => l.save,
                _ => l.next,
              });
    return await dialog<bool>(
          title,
          (c, _) => stack([
            if (body != null) Text(body),
            btn(
              label,
              () => Navigator.pop(c, true),
              destructive: isDestructive,
            ),
          ]),
        ) ??
        false;
  }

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
        minimum: const EdgeInsets.all(AppSpace.sm),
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
                                  borderRadius: BorderRadius.circular(
                                    AppRadius.md,
                                  ),
                                ),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: AppSpace.xs,
                                  vertical: 6,
                                ),
                              ),
                              onPressed: () => go(paths[i]),
                              child: Wrap(
                                spacing: AppSpace.sm,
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
    // Titles keyed by route, not a parallel list indexed by position:
    // inserting a route can no longer silently mislabel later screens.
    // Parameterised routes arrive here as their pseudo-paths.
    final routeTitles = <String, String>{
      '/today': l.today,
      '/plan/day': l.plan,
      '/circle': l.circle,
      '/tools': l.tools,
      '/settings': l.settings,
      '/plan/lists': l.lists,
      '/plan/focus': l.focus,
      '/tools/prayer': l.prayer,
      '/tools/qibla': l.qibla,
      '/tools/hijri': l.calendar,
      '/tools/ramadan': l.ramadan,
      '/tools/tasbih': l.tasbih,
      '/space': l.mySpace,
      '/space/journal': l.journal,
      '/space/journal/edit': l.journal,
      '/space/quiet': l.quietTimer,
      '/circle/new': l.createCircle,
      '/circle/invite': l.invite,
      '/circle/report': l.report,
      '/circle/calendar': l.plan,
      '/circle/lists': l.lists,
      '/circle/members': l.members,
      '/circle/item': l.circle,
      '/account/sign-in': l.signIn,
      '/account': l.account,
      '/account/plus': l.plus,
      '/today/edit': l.edit,
      '/today/adapt': l.adjust,
      '/plan/review': l.review,
    };
    final title = routeTitles[path];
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
                    // Tab roots keep their scroll offset across tab
                    // switches; pushed routes and onboarding start fresh.
                    key: root
                        ? PageStorageKey<String>(path)
                        : ValueKey((path, d['stage'])),
                    padding: const EdgeInsets.fromLTRB(
                      AppSpace.md,
                      AppSpace.md,
                      AppSpace.md,
                      AppSpace.pageBottom,
                    ),
                    child: _Arrival(
                      // Page level is between-groups rhythm.
                      child: stack([
                        if (!child && !welcome && title != null)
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
                                    title,
                                    style: TextStyle(
                                      fontSize: AppType.pageTitle,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: noTracking(lang)
                                          ? 0
                                          : -.85,
                                      height: headingHeight(lang),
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
                                const SizedBox(width: AppSpace.sm),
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
                              const SizedBox(width: AppSpace.md),
                              Expanded(child: stack(items, gap: AppSpace.lg)),
                            ],
                          )
                        else
                          ...items,
                      ], gap: AppSpace.lg),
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
      bottomNavigationBar: welcome && !child
          ? SafeArea(
              top: false,
              minimum: const EdgeInsets.fromLTRB(
                AppSpace.md,
                AppSpace.sm,
                AppSpace.md,
                AppSpace.sm + AppSpace.xs,
              ),
              child: btn(
                // First-win stage finishes onboarding; value comes
                // before any account or premium surface.
                d['stage'] >= 4 ? l.guest : l.next,
                () => save(
                  (x) => x['stage'] = d['stage'] >= 4
                      ? 8
                      : (d['stage'] as int) + 1,
                ),
              ),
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

  /// Habit-first funnel: at most four questions (language, goal /
  /// struggle, location + method, notification preference), then a
  /// first win (mark a prayer / set the first reminder). No account,
  /// no paywall, no ads before that win. Age stays on the goal screen
  /// as the safety gate for child profiles. Legacy stages 5-7 from
  /// the old 8-stage flow land on the first-win screen.
  List<Widget> onboard() {
    final int stage = d['stage'];
    final step = stage.clamp(0, 4);
    return [
      if (stage > 0)
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: BackButton(
            onPressed: () => save((x) => x['stage'] = step - 1),
          ),
        ),
      LinearProgressIndicator(value: (step + 1) / 5),
      ClipRRect(
        borderRadius: BorderRadius.circular(AppRadius.lg),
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
              fontSize: AppType.headline,
              fontWeight: FontWeight.w800,
              letterSpacing: -.8,
            ),
          ),
        ),
      ),
      heading(l.welcome),
      Text(l.local),
      ...switch (step) {
        // Q1: language.
        0 => [language()],
        // Q2: goal/struggle (+ age safety gate on the same screen).
        1 => [
          heading(l.priority),
          choices(
            struggleLabels,
            HabitUi.struggleKeys.indexOf(d['struggle'] ?? ''),
            (i) => save((x) => x['struggle'] = HabitUi.struggleKeys[i]),
          ),
          heading(l.age),
          for (final a in ['adult', 'teen'])
            btn(
              a == 'adult' ? l.adult : l.teen,
              () => save((x) => x['age'] = a),
              variant: d['age'] == a
                  ? BtnVariant.primary
                  : BtnVariant.secondary,
            ),
          btn(
            l.child,
            () => newChild(first: true),
            variant: BtnVariant.secondary,
          ),
        ],
        // Q3: location + Asr method.
        2 => [
          location(),
          panel([
            Text(l.asr),
            choices(
              [l.standardAsr, l.hanafi],
              d['hanafi'] == true ? 1 : 0,
              (i) => save((x) => x['hanafi'] = i == 1),
            ),
            Text(l.unreviewed),
          ]),
        ],
        // Q4: notification preference (preset + channel). Permission
        // is asked in context when a preset is chosen, not cold.
        3 => [
          style(),
          panel([
            heading(l.alerts),
            Text('≤2/${l.daily} · ≤7/${l.weekly} · ${l.local}'),
            choices(
              [l.simple, l.standard, l.expressive],
              d['notifyPreset'] ?? 1,
              (i) async {
                if (!await permission()) return;
                await save(
                  (x) => x
                    ..['notifyPreset'] = i
                    ..['notifyPlan'] = notifyPreset(i),
                );
              },
            ),
            choices(
              channelLabels,
              d['channel'] ?? 0,
              (v) => save((x) => x['channel'] = v),
            ),
            Text(l.delay),
          ]),
        ],
        // First win.
        _ => firstWin(),
      },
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
    notificationPlanPanel(),
    personalizationPanel(),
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
            if (tasks || lists) btn(l.exportData, () => Navigator.pop(c, true)),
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
    const Divider(),
    link(
      l.erase,
      Icons.delete_outline,
      () async {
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
      },
      null,
      true,
    ),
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
