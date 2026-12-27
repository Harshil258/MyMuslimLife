import 'package:flutter/foundation.dart' show kDebugMode;

import 'core/lookup.dart';

import 'package:flutter/services.dart'
    show EventChannel, Clipboard, ClipboardData, HapticFeedback;

import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/date_symbol_data_local.dart' show initializeDateFormatting;
import 'package:intl/intl.dart' show DateFormat, NumberFormat;
import 'package:timezone/data/latest_all.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:uuid/uuid.dart';
import 'package:crypto/crypto.dart';

import 'core/adhan_reliability.dart';
import 'core/ads_guard.dart';
import 'core/domain.dart';
import 'core/engagement.dart';
import 'core/entitlement.dart';
import 'core/habit.dart';
import 'core/horizon.dart';
import 'core/masjid.dart';
import 'core/phase2.dart';
import 'core/quran_repo.dart';
import 'core/share_cards.dart';
import 'core/solar_prayer.dart';
import 'core/widgets_bridge.dart';
import 'design/theme.dart';
import 'design/icons.dart';
import 'design/components.dart';
import 'core/store.dart';
import 'core/tokens.dart';
import 'l10n/app_localizations.dart';
part 'features/planner/planner.dart';
part 'features/planner/adaptation.dart';
part 'features/planner/calendar.dart';
part 'features/prayer/tools.dart';
part 'features/prayer/compass.dart';
part 'features/prayer/zakat.dart';
part 'features/quran/quran.dart';
part 'features/quran/daily_ayah.dart';
part 'features/quran/adhkar.dart';
part 'features/quran/hifz.dart';
part 'features/settings/privacy.dart';
part 'features/settings/learning_insights.dart';
part 'features/household/family.dart';
part 'features/household/circles.dart';
part 'features/space/space.dart';
part 'features/habit/habit.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final splashTheme = LifeThemeData.resolve(
    dark: true,
    contrast: false,
    lang: 'en',
  );
  runApp(
    LifeTheme(
      data: splashTheme,
      child: WidgetsApp(
        color: midnight,
        debugShowCheckedModeBanner: false,
        pageRouteBuilder: <T>(RouteSettings settings, WidgetBuilder builder) =>
            PageRouteBuilder<T>(
              settings: settings,
              pageBuilder: (ctx, _, _) => builder(ctx),
            ),
        home: const LifePage(
          backgroundColor: midnight,
          body: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                LifeIcon(LifeIconId.mosque, size: 64, color: goldOnDark),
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
                  child: LifeProgress(
                    value: 0.4,
                    color: goldOnDark,
                    trackColor: indigoShade,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
  await WidgetsBinding.instance.endOfFrame;
  try {
    initializeTimeZones();
    await initializeDateFormatting();
    final life = await Life.open();
    runApp(
      ProviderScope(
        overrides: [provider.overrideWith((_) => life)],
        child: const App(),
      ),
    );
  } catch (_) {
    final errTheme = LifeThemeData.resolve(
      dark: false,
      contrast: false,
      lang: 'en',
    );
    final errNotices = LifeNoticeController();
    runApp(
      LifeTheme(
        data: errTheme,
        child: LifeNoticeScope(
          controller: errNotices,
          child: WidgetsApp(
            color: errTheme.palette.primary,
            debugShowCheckedModeBanner: false,
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: const [
              AppLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
            ],
            pageRouteBuilder:
                <T>(RouteSettings settings, WidgetBuilder builder) =>
                    PageRouteBuilder<T>(
                      settings: settings,
                      pageBuilder: (ctx, _, _) => builder(ctx),
                    ),
            home: const _BootError(),
          ),
        ),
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
    final ok = await showLifeDialog<bool>(
      context: context,
      builder: (c) => LifeDialog(
        title: Text(l.erase),
        content: Text(l.privacyInfo),
        actions: [
          LifeButton(
            label: l.cancel,
            kind: LifeButtonKind.text,
            onPressed: () => Navigator.pop(c, false),
          ),
          LifeButton(
            label: l.remove,
            destructive: true,
            onPressed: () => Navigator.pop(c, true),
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
      if (mounted) {
        setState(() {
          busy = false;
          failed = true;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final theme = LifeTheme.of(context);
    final scheme = theme.palette;
    return LifePage(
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
                  LifeIcon(LifeIconId.error, size: 56, color: scheme.error),
                  Semantics(
                    header: true,
                    child: Text(l.retry, style: theme.text.headlineMedium),
                  ),
                  Text(l.privacyInfo),
                  Text(l.local),
                  if (failed)
                    Text(l.error, style: TextStyle(color: scheme.error)),
                  const SizedBox(height: AppSpace.sm),
                  LifeButton(label: l.retry, onPressed: busy ? null : main),
                  const SizedBox(height: AppSpace.sm),
                  LifeButton(
                    label: l.erase,
                    kind: LifeButtonKind.secondary,
                    destructive: true,
                    onPressed: busy ? null : erase,
                  ),
                  LifeButton(
                    label: l.copyReport,
                    kind: LifeButtonKind.text,
                    onPressed: busy
                        ? null
                        : () => Clipboard.setData(
                            const ClipboardData(
                              text:
                                  'My Muslim Life Android\nLocal storage: failed to open',
                            ),
                          ),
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
const paths = ['/today', '/plan/day', '/tools/quran', '/tools'];
const routes = [
  ...paths,
  '/circle',
  '/settings',
  '/settings/insights',
  '/plan/lists',
  '/plan/focus',
  '/tools/prayer',
  '/tools/qibla',
  '/tools/hijri',
  '/tools/ramadan',
  '/tools/tasbih',
  '/tools/zakat',
  '/tools/adhkar',
  '/tools/hifz',
  '/tools/reliability',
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
  '/search',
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
  final _notices = LifeNoticeController();
  // Cached theme: rebuilt only when dark/contrast/language actually change.
  (bool, bool, String)? _themeKey;
  LifeThemeData? _theme;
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
              !path.startsWith('/tools/quran/') &&
              !path.startsWith('/tools/adhkar/') &&
              !path.startsWith('/circle/')) ||
          path == '/welcome' ||
          path == '/child/today')
        return paths.first;
      return null;
    },
    routes: [
      for (final path in routes)
        GoRoute(
          path: path,
          pageBuilder: (c, s) => _lifePage(s, PageViewLife(path)),
        ),
      GoRoute(
        path: '/space/journal/edit/:id',
        pageBuilder: (c, s) => _lifePage(
          s,
          PageViewLife('/space/journal/edit', itemId: s.pathParameters['id']),
        ),
      ),
      GoRoute(
        path: '/tools/quran/:surah',
        pageBuilder: (c, s) => _lifePage(
          s,
          PageViewLife('/tools/quran/read', itemId: s.pathParameters['surah']),
        ),
      ),
      GoRoute(
        path: '/tools/adhkar/:id',
        pageBuilder: (c, s) => _lifePage(
          s,
          PageViewLife('/tools/adhkar/read', itemId: s.pathParameters['id']),
        ),
      ),
      GoRoute(
        path: '/circle/:id/calendar',
        pageBuilder: (c, s) => _lifePage(
          s,
          PageViewLife('/circle/calendar', circleId: s.pathParameters['id']),
        ),
      ),
      GoRoute(
        path: '/circle/:id/lists',
        pageBuilder: (c, s) => _lifePage(
          s,
          PageViewLife('/circle/lists', circleId: s.pathParameters['id']),
        ),
      ),
      GoRoute(
        path: '/circle/:id/members',
        pageBuilder: (c, s) => _lifePage(
          s,
          PageViewLife('/circle/members', circleId: s.pathParameters['id']),
        ),
      ),
      GoRoute(
        path: '/circle/:id/item/:item',
        pageBuilder: (c, s) => _lifePage(
          s,
          PageViewLife(
            '/circle/item',
            circleId: s.pathParameters['id'],
            itemId: s.pathParameters['item'],
          ),
        ),
      ),
    ],
  );

  static Page<void> _lifePage(GoRouterState s, Widget child) =>
      CustomTransitionPage<void>(
        key: s.pageKey,
        child: child,
        transitionDuration: Duration.zero,
        reverseTransitionDuration: Duration.zero,
        transitionsBuilder: (_, _, _, c) => c,
      );

  @override
  void initState() {
    super.initState();
    initializeDateFormatting();
  }

  @override
  void dispose() {
    router.dispose();
    _notices.dispose();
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
      _theme = LifeThemeData.resolve(
        dark: key.$1,
        contrast: key.$2,
        lang: key.$3,
      );
    }
    final theme = _theme!;
    return LifeTheme(
      data: theme,
      child: LifeNoticeScope(
        controller: _notices,
        child: WidgetsApp.router(
          title: 'My Muslim Life: Prayer Times',
          color: theme.palette.primary,
          debugShowCheckedModeBanner: false,
          routerConfig: router,
          locale: d['lang'] == null ? null : Locale(d['lang']),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
          ],
          builder: (c, w) => MediaQuery(
            data: MediaQuery.of(c).copyWith(
              highContrast:
                  MediaQuery.highContrastOf(c) || d['contrast'] == true,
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
        ),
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
  void setJournalQuery(String _) => setState(() {});

  void unlockJournal() => setState(() => journalUnlocked = true);
  void setCircleFilter(int f) => setState(() => circleFilter = f);
  void setPlanCategory(int? c) => setState(() => planCategory = c);
  DateTime? selected;
  int calendarView = 0;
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
  bool get dark => LifeTheme.of(context).dark;
  LifePalette get colors => LifeTheme.of(context).palette;
  LifeTextStyles get textStyles => LifeTheme.of(context).text;
  static final _stampFormats = <String, DateFormat>{};
  String stamp(DateTime dt) =>
      (_stampFormats[lang] ??= DateFormat.yMMMEd(lang)).format(dt);
  String time(DateTime? t) =>
      t == null ? l.unavailable : formatLifeTime(context, t.hour, t.minute);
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
    if (life.vault != null) {
      final pending = await consumeNativePending();
      if (pending.actions.isNotEmpty) {
        await save((x) {
          final a = Agenda(x);
          for (final act in pending.actions) {
            applyNotificationAction(x, act, agenda: a, nowUtc: life.clock());
          }
        });
      }
      await syncHomeWidget(agenda, d, life.clock());
      if (mounted && pending.route != null) go(pending.route!);
    }
  }

  Future<void> shareOfflineCard(OfflineShareCard card) async {
    final text = card.toShareText();
    final ok =
        await dialog<bool>(
          card.title,
          (c, _) => stack([
            ReadingPanel(
              tone: tone(1),
              child: stack([
                if (card.cityLine.isNotEmpty)
                  Text(card.cityLine, style: textStyles.labelMedium),
                for (final line in card.lines) Text(line),
                Text(card.methodSource, style: textStyles.bodySmall),
              ]),
            ),
            btn('Share', () => Navigator.pop(c, true)),
            LifeButton(
              label: 'Copy',
              kind: LifeButtonKind.secondary,
              icon: LifeIconId.copy,
              onPressed: () async {
                await Clipboard.setData(ClipboardData(text: text));
                if (c.mounted) Navigator.pop(c, false);
                if (mounted) msg(l.copied);
              },
            ),
          ]),
        ) ??
        false;
    if (!ok || !mounted) return;
    try {
      await native.invokeMethod('shareMeals', text);
    } catch (_) {
      await Clipboard.setData(ClipboardData(text: text));
      if (mounted) msg(l.copied);
    }
  }

  void msg(String t, [VoidCallback? undo]) {
    if (!mounted) return;
    showLifeNotice(
      context,
      t,
      actionLabel: undo == null ? null : l.undo,
      onAction: undo,
    );
  }

  Future<void> sync() async {
    try {
      if (!await life.alarms() && mounted) msg(l.denied);
      if (life.vault != null) await syncHomeWidget(agenda, d, life.clock());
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
    if (widget.path == path) return;
    if (paths.contains(path)) {
      context.go(path);
    } else {
      final router = GoRouter.of(context);
      final matches = router.routerDelegate.currentConfiguration.matches;
      if (matches.any((m) => m.matchedLocation == path)) {
        while (router.canPop() &&
            router
                    .routerDelegate
                    .currentConfiguration
                    .matches
                    .last
                    .matchedLocation !=
                path) {
          router.pop();
        }
        return;
      }
      context.push(path);
    }
  }

  Color tone(int n) => (dark ? darkTones : lightTones)[n % 4];

  Widget heading(String s) => Text(s, style: textStyles.headlineSmall);

  Widget panel(List<Widget> items, [int? tint]) =>
      ReadingPanel(tone: tint == null ? null : tone(tint), child: stack(items));
  Widget shortcut(String title, LifeIconId icon, String route, int n) =>
      ShortcutRow(
        title: title,
        icon: icon,
        tint: tone(n),
        foreground: colors.shortcutInk(n),
        onTap: () => go(route),
      );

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
  }) => LifeButton(
    label: text,
    onPressed: action,
    destructive: destructive,
    kind: switch (variant) {
      BtnVariant.primary => LifeButtonKind.primary,
      BtnVariant.secondary => LifeButtonKind.secondary,
      BtnVariant.text => LifeButtonKind.text,
    },
  );

  /// Shared empty state: icon, headline, optional muted line, optional
  /// single action.
  Widget emptyState({
    required LifeIconId icon,
    required String title,
    String? message,
    String? actionLabel,
    VoidCallback? onAction,
  }) {
    return panel([
      Center(
        child: LifeAvatar(
          radius: 28,
          backgroundColor: tone(0),
          child: LifeIcon(icon, size: 28, color: colors.primary),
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
          color: colors.onSurface,
        ),
      ),
      if (message != null)
        Text(
          message,
          textAlign: TextAlign.center,
          style: TextStyle(color: colors.onSurfaceVariant),
        ),
      if (actionLabel != null && onAction != null) btn(actionLabel, onAction),
    ]);
  }

  Widget link(
    String label,
    LifeIconId icon,
    VoidCallback tap, [
    String? sub,
    bool destructive = false,
  ]) {
    return LifeRow(
      contentPadding: const EdgeInsets.symmetric(vertical: 4),
      leading: ArchIcon(
        icon,
        background: destructive ? colors.errorContainer : tone(1),
        color: destructive ? colors.onErrorContainer : colors.secondary,
      ),
      title: Text(
        label,
        style: TextStyle(
          fontWeight: FontWeight.w700,
          color: destructive ? colors.error : colors.onSurface,
        ),
      ),
      subtitle: sub == null
          ? null
          : Text(
              sub,
              style: TextStyle(
                fontSize: AppType.label,
                color: colors.onSurfaceVariant,
              ),
            ),
      onTap: tap,
    );
  }

  Widget toggle(String s, bool v, ValueChanged<bool> f) => LifeSwitchRow(
    contentPadding: EdgeInsets.zero,
    title: Text(s),
    value: v,
    onChanged: f,
  );
  Widget choices(List<String> names, int index, ValueChanged<int> action) =>
      ChoiceRow(options: names, index: index, select: action);
  Future<T?> dialog<T>(
    String title,
    Widget Function(BuildContext, StateSetter) content, {
    bool Function()? dirty,
    String? closeLabel,
  }) => showLifeDialog<T>(
    context: context,
    barrierDismissible: dirty == null,
    barrierLabel: closeLabel ?? l.cancel,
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
          builder: (c, set) => LifeDialog(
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
            actions: [
              LifeButton(
                label: closeLabel ?? l.cancel,
                kind: LifeButtonKind.text,
                onPressed: cancel,
              ),
            ],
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
        LifeField(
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
    final value = await showLifeDatePicker(
      context: context,
      initialDate: current,
      firstDate: DateTime(1900),
      lastDate: DateTime(2199, 12, 31),
      cancelLabel: l.cancel,
      confirmLabel: l.save,
    );
    return value == null ? null : civil(value);
  }

  Widget bar() => row([
    LifeIconButton(
      tooltip: l.back,
      onPressed: () => choose(day.subtract(const Duration(days: 1))),
      icon: LifeIconId.chevronLeft,
    ),
    LifeButton(
      label: stamp(day),
      kind: LifeButtonKind.text,
      onPressed: () async {
        final date = await pick(day);
        if (date != null && mounted) setState(() => selected = date);
      },
    ),
    LifeIconButton(
      tooltip: l.next,
      onPressed: () => choose(day.add(const Duration(days: 1))),
      icon: LifeIconId.chevronRight,
    ),
    if (selected != null)
      LifeButton(
        label: l.today,
        kind: LifeButtonKind.text,
        onPressed: () => setState(() => selected = null),
      ),
  ]);
  List<String> get tabs => [l.today, l.plan, "Qur'an", l.tools];
  Widget largeNavigation(int index) {
    final labels = tabs;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.surface,
        border: Border(top: BorderSide(color: colors.outlineVariant)),
      ),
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
                          child: LifePressable(
                            onTap: () => go(paths[i]),
                            semanticSelected: i == index,
                            borderRadius: BorderRadius.circular(AppRadius.md),
                            backgroundColor: i == index ? tone(0) : null,
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(
                                minWidth: 48,
                                minHeight: 52,
                              ),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: AppSpace.xs,
                                  vertical: 6,
                                ),
                                child: Center(
                                  child: Wrap(
                                    spacing: AppSpace.sm,
                                    alignment: WrapAlignment.center,
                                    crossAxisAlignment:
                                        WrapCrossAlignment.center,
                                    children: [
                                      LifeIcon(
                                        icons[i],
                                        size: 22,
                                        color: i == index
                                            ? colors.primary
                                            : colors.onSurface,
                                      ),
                                      Text(
                                        labels[i],
                                        textAlign: TextAlign.center,
                                        style: TextStyle(
                                          fontWeight: FontWeight.w700,
                                          color: i == index
                                              ? colors.primary
                                              : colors.onSurface,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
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
    LifeIconId.wbSunny,
    LifeIconId.calendarMonth,
    LifeIconId.menuBook,
    LifeIconId.widgets,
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
    final cover = root && index == 0 && useDayCover;
    // Titles keyed by route, not a parallel list indexed by position:
    // inserting a route can no longer silently mislabel later screens.
    // Parameterised routes arrive here as their pseudo-paths.
    final routeTitles = <String, String>{
      '/today': l.today,
      '/plan/day': l.plan,
      '/tools/quran': "Qur'an",
      '/circle': l.circle,
      '/tools': l.tools,
      '/settings': l.settings,
      '/settings/insights': 'Learning',
      '/plan/lists': l.lists,
      '/plan/focus': l.focus,
      '/tools/prayer': l.prayer,
      '/tools/qibla': l.qibla,
      '/tools/hijri': l.calendar,
      '/tools/ramadan': l.ramadan,
      '/tools/tasbih': l.tasbih,
      '/tools/zakat': l.zakat,
      '/tools/reliability': l.adhanCheck,
      '/tools/quran/read': "Qur'an",
      '/tools/adhkar': 'Adhkar',
      '/tools/adhkar/read': 'Adhkar',
      '/tools/hifz': 'Hifz',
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
      '/search': 'Search & Quick Capture',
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
            '/settings/insights' => learningInsights(),
            '/plan/lists' => lists(),
            '/plan/focus' => focus(),
            '/tools/prayer' => timetable(),
            '/tools/qibla' => qibla(),
            '/tools/hijri' => calendar(false),
            '/tools/ramadan' => calendar(true),
            '/tools/tasbih' => tasbih(),
            '/tools/zakat' => zakatTool(),
            '/tools/reliability' => reliabilityCentre(),
            '/tools/quran' => quranIndex(),
            '/tools/quran/read' => quranReader(
              int.tryParse(widget.itemId ?? '1') ?? 1,
            ),
            '/tools/adhkar' => adhkarList(),
            '/tools/adhkar/read' => adhkarReader(
              int.tryParse(widget.itemId ?? '27') ?? 27,
            ),
            '/tools/hifz' => hifzPlanner(),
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
            '/search' => globalSearch(),
            _ => <Widget>[],
          };
    final showUtilityAdStrip =
        AdPlacementGuard.canShowBannerOrNative(
          route: path,
          state: d,
          agenda: agenda,
          nowUtc: life.clock(),
        ) &&
        EntitlementEngine.hasFirstWin(d);
    final itemsWithAdSlot = showUtilityAdStrip
        ? <Widget>[
            ...items,
            ReadingPanel(
              tone: tone(1),
              child: Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: AppSpace.sm,
                runSpacing: AppSpace.xs,
                children: [
                  Text(
                    'Light utility banner slot · Worship stays undisturbed',
                    style: textStyles.bodySmall,
                  ),
                  LifeButton(
                    label: 'Remove ads',
                    kind: LifeButtonKind.text,
                    onPressed: () => go('/account/plus'),
                  ),
                ],
              ),
            ),
          ]
        : items;
    final compactDock =
        !wide && MediaQuery.textScalerOf(context).scale(14) <= 18;
    final create = root && (index == 0 || index == 1 && calendarView != 2)
        ? LifeFab(tooltip: l.add, onPressed: () => editor())
        : null;
    return LifePage(
      body: SafeArea(
        child: Row(
          children: [
            if (root && wide)
              LifeNavigationRail(
                labels: tabs,
                icons: icons,
                selectedIndex: index,
                onSelected: (i) => go(paths[i]),
              ),
            Expanded(
              child: Align(
                alignment: Alignment.topCenter,
                child: ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: split ? 1100 : 780),
                  child: SingleChildScrollView(
                    key: root
                        ? PageStorageKey<String>(path)
                        : ValueKey((path, d['stage'])),
                    padding: cover
                        ? const EdgeInsets.only(bottom: AppSpace.pageBottom)
                        : (!root && !child && !welcome)
                        ? const EdgeInsets.only(bottom: AppSpace.pageBottom)
                        : const EdgeInsets.fromLTRB(
                            AppSpace.md,
                            AppSpace.md,
                            AppSpace.md,
                            AppSpace.pageBottom,
                          ),
                    child: _Arrival(
                      child: cover
                          ? stack([
                              items.first,
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: AppSpace.md,
                                ),
                                child: stack(
                                  items.skip(1).toList(),
                                  gap: AppSpace.md,
                                ),
                              ),
                            ], gap: 0)
                          : (!root && !child && !welcome)
                          ? stack([
                              if (title != null)
                                Padding(
                                  padding: const EdgeInsetsDirectional.fromSTEB(
                                    AppSpace.xs,
                                    AppSpace.sm,
                                    AppSpace.md,
                                    0,
                                  ),
                                  child: AlmanacHeader(
                                    compact: true,
                                    title: title,
                                    leading: LifeBackButton(
                                      tooltip: l.back,
                                      onPressed: () => context.canPop()
                                          ? Navigator.of(context).maybePop()
                                          : context.go('/today'),
                                    ),
                                  ),
                                ),
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: AppSpace.md,
                                ),
                                child: stack(itemsWithAdSlot, gap: AppSpace.md),
                              ),
                            ], gap: AppSpace.md)
                          : stack([
                              if (!child && !welcome && title != null)
                                AlmanacHeader(
                                  title: title,
                                  subtitle: root && index == 0
                                      ? dateHeader()
                                      : null,
                                  actions: [
                                    if (root &&
                                        index == 1 &&
                                        calendarView == 2) ...[
                                      LifeIconButton(
                                        tooltip: l.add,
                                        kind: LifeIconButtonKind.filled,
                                        onPressed: () => editor(),
                                        icon: LifeIconId.add,
                                      ),
                                      const SizedBox(width: AppSpace.sm),
                                    ],
                                    if (root)
                                      LifeIconButton(
                                        tooltip: l.settings,
                                        kind: LifeIconButtonKind.outlined,
                                        onPressed: () => go('/settings'),
                                        icon: LifeIconId.settings,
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
                                                Duration(
                                                  days: i - day.weekday + 1,
                                                ),
                                              );
                                              return link(
                                                stamp(v),
                                                day == v
                                                    ? LifeIconId
                                                          .checkCircleFilled
                                                    : LifeIconId.calendarToday,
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
                                    Expanded(
                                      child: stack(
                                        itemsWithAdSlot,
                                        gap: AppSpace.lg,
                                      ),
                                    ),
                                  ],
                                )
                              else
                                ...itemsWithAdSlot,
                            ], gap: welcome ? AppSpace.sm : AppSpace.md),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
      floatingActionButton: compactDock ? null : create,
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
                d['stage'] >= 4 ? l.start : l.next,
                () => save(
                  (x) => x['stage'] = d['stage'] >= 4
                      ? 8
                      : (d['stage'] as int) + 1,
                ),
              ),
            )
          : root && !wide
          ? !compactDock
                ? largeNavigation(index)
                : AlmanacDock(
                    create: create,
                    index: index,
                    labels: tabs,
                    select: (i) => go(paths[i]),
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
          LifeRow(
            minHeight: 48,
            selected: d['lang'] == entry.key,
            selectedColor: tone(0),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: AppSpace.sm,
              vertical: 6,
            ),
            trailing: d['lang'] == entry.key
                ? LifeIcon(LifeIconId.check, color: colors.primary)
                : null,
            leading: entry.key == null
                ? LifeIcon(LifeIconId.language, color: colors.primary)
                : null,
            title: Text(
              entry.value,
              style: TextStyle(
                fontWeight: FontWeight.w700,
                fontFamily: switch (entry.key) {
                  'hi' => 'Noto Sans Devanagari',
                  'bn' => 'Noto Sans Bengali',
                  'ar' || 'ur' => 'Noto Naskh Arabic',
                  _ => 'Manrope',
                },
              ),
            ),
            onTap: () => save((x) {
              if (entry.key == null) {
                x.remove('lang');
              } else {
                x['lang'] = entry.key;
              }
            }),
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
    LifeButton(
      label: l.reset,
      kind: LifeButtonKind.text,
      onPressed: () async {
        if (await confirm(l.reset, l.style)) {
          await save((x) {
            x['style'] = 1;
            for (final k in ['dark', 'size', 'motion', 'contrast', 'speed']) {
              x.remove(k);
            }
          });
        }
      },
    ),
  ]);

  /// Habit-first funnel: at most four questions (language, goal /
  /// struggle, location + method, notification preference), then a
  /// first win (mark a prayer / set the first reminder). No account,
  /// no paywall or utility banners before that win. Age stays on the goal screen
  /// as the safety gate for child profiles. Legacy stages 5-7 from
  /// the old 8-stage flow land on the first-win screen.
  List<Widget> onboard() {
    final int stage = d['stage'];
    final step = stage.clamp(0, 4);
    return [
      if (stage > 0)
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: LifeBackButton(
            tooltip: l.back,
            onPressed: () => save((x) => x['stage'] = step - 1),
          ),
        ),
      LifeProgress(value: (step + 1) / 5),
      if (step == 0)
        const WelcomeMasthead()
      else
        const AlmanacHeader(title: 'My Muslim Life'),
      if (step == 0) Text(l.local),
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
        // Q3: location + Asr method + immediate offline prayer preview.
        2 => [
          location(),
          if (d['city'] == null)
            ReadingPanel(
              tone: tone(1),
              child: Text(
                'Skipping city hides prayer times and Adhan alerts until you pick one in Tools → Prayer times.',
                style: textStyles.bodySmall,
              ),
            )
          else if (d['table'] != null)
            ReadingPanel(
              tone: tone(0),
              child: stack([
                Text(
                  "${d['table']['source']} · ${d['table']['version']}",
                  style: textStyles.bodySmall,
                ),
                Wrap(
                  spacing: AppSpace.md,
                  runSpacing: AppSpace.xs,
                  children: [
                    for (final (i, p) in prayers.indexed)
                      Text(
                        '${names[i]} ${time(agenda.prayer(p, today))}',
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontFeatures: [FontFeature.tabularFigures()],
                        ),
                      ),
                  ],
                ),
              ], gap: AppSpace.xs),
            ),
          panel([
            Text(l.asr),
            choices(
              [l.standardAsr, l.hanafi],
              d['hanafi'] == true ? 1 : 0,
              (i) => save((x) {
                x['hanafi'] = i == 1;
                if (x['raw'] == null && cities.containsKey(x['city'])) {
                  final methodId =
                      (x['calcMethod'] as String?) ??
                      defaultMethodForCity(x['city'] as String?);
                  x['calcMethod'] = methodId;
                  x['table'] = buildEstimatedTable(
                    city: x['city'] as String,
                    startDay: today.subtract(const Duration(days: 1)),
                    methodId: methodId,
                    hanafi: i == 1,
                  );
                }
              }),
            ),
            Text(
              'Just Muslim / not sure? Standard fits Shafi’i, Maliki, and Hanbali; choose Hanafi for later Asr.',
              style: textStyles.bodySmall,
            ),
            if (d['city'] != null)
              choices(
                calculationMethods.map((m) => m.name).toList(),
                calculationMethods.indexWhere(
                  (m) =>
                      m.id ==
                      ((d['calcMethod'] as String?) ??
                          defaultMethodForCity(d['city'] as String?)),
                ),
                (i) => save((x) {
                  final id = calculationMethods[i].id;
                  x['calcMethod'] = id;
                  if (x['raw'] == null && cities.containsKey(x['city'])) {
                    x['table'] = buildEstimatedTable(
                      city: x['city'] as String,
                      startDay: today.subtract(const Duration(days: 1)),
                      methodId: id,
                      hanafi: x['hanafi'] == true,
                    );
                  }
                }),
              ),
          ]),
        ],
        // Q4: notification preference (preset + channel). Permission
        // is asked in context when a preset is chosen, not cold.
        3 => [
          style(),
          panel([
            heading(l.alerts),
            if (agenda.prayer('Fajr', today.add(const Duration(days: 1))) !=
                null)
              Text(
                'Tomorrow’s Fajr · ${time(agenda.prayer('Fajr', today.add(const Duration(days: 1))))} — choose a gentle preset to set reminders in context.',
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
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
    Text(l.local, style: textStyles.bodySmall),
    Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionLabel('Account & household'),
        stack([
          ReadingPanel(
            child: Column(
              children: [
                link(l.account, LifeIconId.accountCircle, () => go('/account')),
                const LifeDivider(height: AppSpace.md),
                link(l.circle, LifeIconId.groups, () => go('/circle')),
              ],
            ),
          ),
          if (d['age'] == 'adult') lockSetting(),
        ], gap: AppSpace.md),
      ],
    ),
    const SizedBox(height: AppSpace.xs),
    Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionLabel('Prayer & learning'),
        ReadingPanel(
          child: Column(
            children: [
              link(
                l.prayer,
                LifeIconId.mosque,
                () => go('/tools/prayer'),
                source,
              ),
              const LifeDivider(height: AppSpace.md),
              link(
                'Personalized learning',
                LifeIconId.tune,
                () => go('/settings/insights'),
                'Daily reminders & privacy',
              ),
              if (d['age'] != 'child') ...[
                const LifeDivider(height: AppSpace.md),
                link(
                  'Ad & consent preferences',
                  LifeIconId.shield,
                  adConsentDialog,
                  AdPlacementGuard.consentStatus(d) ==
                          AdConsentStatus.personalizedAllowed
                      ? 'Standard outside worship'
                      : 'Non-personalized outside worship',
                ),
              ],
              const LifeDivider(height: AppSpace.md),
              prayerGuide(),
            ],
          ),
        ),
      ],
    ),
    notifications(),
    notificationPlanPanel(),
    personalizationPanel(),
    Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionLabel('Appearance & device'),
        stack([
          language(),
          style(),
          location(),
          ReadingPanel(
            child: Column(
              children: [
                link(l.adjust, LifeIconId.tune, () => go('/today/adapt')),
                const LifeDivider(height: AppSpace.md),
                link(
                  l.edit,
                  LifeIconId.dashboardCustomize,
                  () => go('/today/edit'),
                ),
                const LifeDivider(height: AppSpace.md),
                link(l.pinClock, LifeIconId.widgets, clockSettings),
              ],
            ),
          ),
        ], gap: AppSpace.md),
      ],
    ),
    Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionLabel('Data & support'),
        ReadingPanel(
          child: Column(
            children: [
              link(
                l.helpPrivacy,
                LifeIconId.help,
                () => dialog<void>(
                  l.helpPrivacy,
                  (c, _) => stack([
                    Text(l.privacyInfo),
                    Text(
                      'No data sales. Prayer, Qur’an, and worship basics stay free forever without ads inside worship. No ad or cloud SDK is active in this local preview build; planned releases show light ads only outside worship unless removed via Premium or a 24h unlock.',
                      style: textStyles.bodySmall,
                    ),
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
              const LifeDivider(height: AppSpace.md),
              link(l.clearAlerts, LifeIconId.notificationsOff, () async {
                if (!await confirm(l.clearAlerts, l.clearInfo)) return;
                try {
                  await native.invokeMethod('clearAlerts');
                } catch (_) {
                  if (mounted) msg(l.error);
                }
              }),
              if (d['age'] == 'adult') ...[
                const LifeDivider(height: AppSpace.md),
                link(l.exportData, LifeIconId.saveAlt, () async {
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
                        toggle(
                          l.privateFields,
                          details,
                          (v) => set(() => details = v),
                        ),
                      toggle(l.lists, lists, (v) => set(() => lists = v)),
                      if (tasks || lists)
                        btn(l.exportData, () => Navigator.pop(c, true)),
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
                        exportScope(
                          d,
                          tasks: tasks,
                          lists: lists,
                          details: details,
                        ),
                      ),
                    );
                  } catch (_) {
                    if (mounted) msg(l.error);
                  }
                }),
              ],
            ],
          ),
        ),
      ],
    ),
    const SizedBox(height: AppSpace.sm),
    ReadingPanel(
      child: link(
        l.erase,
        LifeIconId.delete,
        () async {
          if (await confirm(l.erase)) {
            final message = l.error;
            clearLifeNotices(context);
            try {
              await life.reset();
            } catch (_) {
              if (mounted) showLifeNotice(context, message);
            }
          }
        },
        null,
        true,
      ),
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
