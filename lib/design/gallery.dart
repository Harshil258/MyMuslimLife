import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/widgets.dart';

import '../core/tokens.dart';
import 'components.dart';
import 'icons.dart';
import 'theme.dart';

/// Standalone component gallery rendered directly under `WidgetsApp`
/// with NO Material ancestor.
///
/// Run independently via:
/// `flutter run -t lib/design/gallery.dart`
void main() => runApp(const LifeGalleryApp());

class LifeGalleryApp extends StatefulWidget {
  const LifeGalleryApp({super.key});

  @override
  State<LifeGalleryApp> createState() => _LifeGalleryAppState();
}

class _LifeGalleryAppState extends State<LifeGalleryApp> {
  final _notices = LifeNoticeController();
  bool _dark = false;
  bool _contrast = false;
  bool _showGrid = false;
  int _dockIndex = 0;
  int _choiceIndex = 0;
  int _prayerMask = 0x3; // Fajr + Dhuhr checked
  bool _switchValue = true;
  final _fieldController = TextEditingController();

  @override
  void dispose() {
    _notices.dispose();
    _fieldController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = LifeThemeData.resolve(
      dark: _dark,
      contrast: _contrast,
      lang: 'en',
    );
    return LifeTheme(
      data: theme,
      child: LifeNoticeScope(
        controller: _notices,
        child: WidgetsApp(
          title: 'My Muslim Life · Gallery',
          color: theme.palette.primary,
          debugShowCheckedModeBanner: false,
          pageRouteBuilder:
              <T>(RouteSettings settings, WidgetBuilder builder) =>
                  PageRouteBuilder<T>(
                    settings: settings,
                    pageBuilder: (ctx, _, _) => builder(ctx),
                  ),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(highContrast: _contrast),
            child: child!,
          ),
          home: LifeGridOverlay(
            showGrid: _showGrid,
            child: LifePage(
              bottomNavigationBar: AlmanacDock(
                labels: const ['Today', 'Plan', "Qur'an", 'Tools'],
                index: _dockIndex,
                select: (i) => setState(() => _dockIndex = i),
              ),
              body: SafeArea(
                child: Builder(builder: (ctx) => _buildContent(ctx, theme)),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildContent(BuildContext context, LifeThemeData theme) {
    final colors = theme.palette;
    return SingleChildScrollView(
      padding: const EdgeInsets.only(bottom: AppSpace.pageBottom),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          DayCover(
            title: 'Today',
            date: 'Sunday · 27 Dec 2026',
            settingsLabel: 'Settings',
            openDate: () => showLifeNotice(context, 'Date picker opened'),
            openSettings: () => showLifeNotice(context, 'Settings opened'),
            answer: Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Dhuhr',
                    style: theme.text.labelLarge.copyWith(color: goldOnDark),
                  ),
                  Text('12:18', style: theme.text.clock.copyWith(color: cream)),
                  const SizedBox(height: 4),
                  const Text(
                    'Synthetic fixture · no approved source',
                    style: TextStyle(
                      fontFamily: 'Manrope',
                      fontSize: AppType.label,
                      color: creamSoft,
                    ),
                  ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpace.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: AppSpace.lg,
              children: [
                // Prayer checks right beneath the cover
                PrayerChecks(
                  labels: const ['Fajr', 'Dhuhr', 'Asr', 'Maghrib', 'Isha'],
                  mask: _prayerMask,
                  change: (i, checked) {
                    setState(() {
                      if (checked) {
                        _prayerMask |= (1 << i);
                      } else {
                        _prayerMask &= ~(1 << i);
                      }
                    });
                    showLifeNotice(
                      context,
                      checked ? 'Marked' : 'Unmarked',
                      actionLabel: 'Undo',
                      onAction: () => setState(() => _prayerMask ^= (1 << i)),
                    );
                  },
                ),

                // Quick shortcuts
                Row(
                  children: [
                    Expanded(
                      child: ShortcutRow(
                        title: 'Prayer times',
                        icon: LifeIconId.mosque,
                        tint: colors.tone(0),
                        foreground: colors.shortcutInk(0),
                        onTap: () => showLifeNotice(context, 'Timetable'),
                      ),
                    ),
                    const SizedBox(width: AppSpace.md),
                    Expanded(
                      child: ShortcutRow(
                        title: 'Qibla',
                        icon: LifeIconId.explore,
                        tint: colors.tone(1),
                        foreground: colors.shortcutInk(1),
                        onTap: () => showLifeNotice(context, 'Qibla'),
                      ),
                    ),
                  ],
                ),

                // Gallery controls
                ReadingPanel(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: AppSpace.sm,
                    children: [
                      Text('Gallery Controls', style: theme.text.headlineSmall),
                      LifeSwitchRow(
                        title: const Text('Dark theme'),
                        value: _dark,
                        onChanged: (v) => setState(() => _dark = v),
                      ),
                      LifeSwitchRow(
                        title: const Text('High contrast'),
                        value: _contrast,
                        onChanged: (v) => setState(() => _contrast = v),
                      ),
                      if (kDebugMode)
                        LifeSwitchRow(
                          title: const Text('8 dp spacing grid overlay'),
                          value: _showGrid,
                          onChanged: (v) => setState(() => _showGrid = v),
                        ),
                    ],
                  ),
                ),

                // Buttons
                ReadingPanel(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: AppSpace.sm,
                    children: [
                      Text(
                        'Buttons & Choices',
                        style: theme.text.headlineSmall,
                      ),
                      LifeButton(
                        label: 'Primary action',
                        onPressed: () =>
                            showLifeNotice(context, 'Primary tapped'),
                      ),
                      LifeButton(
                        label: 'Secondary action',
                        kind: LifeButtonKind.secondary,
                        onPressed: () =>
                            showLifeNotice(context, 'Secondary tapped'),
                      ),
                      LifeButton(
                        label: 'Destructive action',
                        destructive: true,
                        onPressed: () =>
                            showLifeNotice(context, 'Destructive tapped'),
                      ),
                      const LifeButton(
                        label: 'Disabled action',
                        onPressed: null,
                      ),
                      LifeButton(
                        label: 'Text action',
                        kind: LifeButtonKind.text,
                        onPressed: () => showLifeNotice(context, 'Text tapped'),
                      ),
                      ChoiceRow(
                        options: const ['Simple', 'Standard', 'Expressive'],
                        index: _choiceIndex,
                        select: (i) => setState(() => _choiceIndex = i),
                      ),
                    ],
                  ),
                ),

                // Rows & switches
                ReadingPanel(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: AppSpace.sm,
                    children: [
                      Text('Rows & Controls', style: theme.text.headlineSmall),
                      LifeRow(
                        leading: ArchIcon(
                          LifeIconId.schedule,
                          color: colors.secondary,
                          background: colors.tone(1),
                        ),
                        title: const Text('Plan reminder'),
                        subtitle: const Text('Opens the schedule sheet'),
                        trailing: LifeIcon(
                          LifeIconId.chevronRight,
                          color: colors.onSurfaceVariant,
                        ),
                        onTap: () => showLifeNotice(context, 'Row tapped'),
                      ),
                      const LifeDivider(),
                      LifeSwitchRow(
                        title: const Text('Quiet hours'),
                        subtitle: const Text('22:00 to 05:00'),
                        value: _switchValue,
                        onChanged: (v) => setState(() => _switchValue = v),
                      ),
                      const LifeProgress(
                        value: 0.6,
                        semanticLabel: 'Progress example',
                      ),
                    ],
                  ),
                ),

                // Fields
                ReadingPanel(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: AppSpace.md,
                    children: [
                      Text('Text Inputs', style: theme.text.headlineSmall),
                      LifeField(
                        controller: _fieldController,
                        label: 'City name',
                        hintText: 'Search city',
                        prefixIcon: LifeIconId.search,
                      ),
                      const LifeField(
                        label: 'With error',
                        initialValue: 'bad',
                        errorText: 'Please choose a valid value',
                      ),
                    ],
                  ),
                ),

                // Overlays
                ReadingPanel(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: AppSpace.sm,
                    children: [
                      Text(
                        'Overlays & Pickers',
                        style: theme.text.headlineSmall,
                      ),
                      LifeButton(
                        label: 'Open dialog',
                        kind: LifeButtonKind.secondary,
                        onPressed: () => showLifeDialog<void>(
                          context: context,
                          builder: (ctx) => LifeDialog(
                            title: const Text('Example dialog'),
                            content: const Text(
                              'Rendered with zero Material ancestor under WidgetsApp.',
                            ),
                            actions: [
                              LifeButton(
                                label: 'Close',
                                kind: LifeButtonKind.text,
                                onPressed: () => Navigator.of(ctx).pop(),
                              ),
                            ],
                          ),
                        ),
                      ),
                      LifeButton(
                        label: 'Open sheet',
                        kind: LifeButtonKind.secondary,
                        onPressed: () => showLifeSheet<void>(
                          context: context,
                          builder: (ctx) => Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            spacing: AppSpace.md,
                            children: [
                              Text(
                                'Bottom sheet',
                                style: theme.text.headlineSmall,
                              ),
                              const Text(
                                'Respects reduced motion and safe areas.',
                              ),
                              LifeButton(
                                label: 'Done',
                                onPressed: () => Navigator.of(ctx).pop(),
                              ),
                            ],
                          ),
                        ),
                      ),
                      LifeButton(
                        label: 'Pick date',
                        kind: LifeButtonKind.secondary,
                        onPressed: () async {
                          final picked = await showLifeDatePicker(
                            context: context,
                            initialDate: DateTime.utc(2026, 12, 27),
                            firstDate: DateTime.utc(1900),
                            lastDate: DateTime.utc(2199, 12, 31),
                          );
                          if (picked != null && context.mounted) {
                            showLifeNotice(
                              context,
                              'Picked ${picked.toIso8601String().split('T').first}',
                            );
                          }
                        },
                      ),
                      LifeButton(
                        label: 'Pick time',
                        kind: LifeButtonKind.secondary,
                        onPressed: () async {
                          final picked = await showLifeTimePicker(
                            context: context,
                            initialHour: 5,
                            initialMinute: 30,
                          );
                          if (picked != null && context.mounted) {
                            showLifeNotice(
                              context,
                              'Time ${formatLifeTime(context, picked.$1, picked.$2)}',
                            );
                          }
                        },
                      ),
                    ],
                  ),
                ),

                // Icon matrix
                ReadingPanel(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: AppSpace.sm,
                    children: [
                      Text(
                        'Icons (${LifeIconId.values.length})',
                        style: theme.text.headlineSmall,
                      ),
                      Wrap(
                        spacing: 12,
                        runSpacing: 12,
                        children: [
                          for (final id in LifeIconId.values)
                            SizedBox(
                              width: 32,
                              height: 32,
                              child: Center(
                                child: LifeIcon(
                                  id,
                                  size: 22,
                                  color: colors.onSurface,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
