import 'package:flutter/widgets.dart';

import '../core/tokens.dart' as tokens;

/// Immutable semantic color roles for My Muslim Life.
/// Built directly on dart:ui / flutter painting — no Material dependency.
@immutable
class LifePalette {
  const LifePalette({
    required this.brightness,
    required this.ground,
    required this.surface,
    required this.surfaceElevated,
    required this.primary,
    required this.onPrimary,
    required this.primaryContainer,
    required this.onPrimaryContainer,
    required this.secondary,
    required this.onSecondary,
    required this.secondaryContainer,
    required this.onSecondaryContainer,
    required this.tertiary,
    required this.onTertiary,
    required this.onSurface,
    required this.onSurfaceVariant,
    required this.outline,
    required this.outlineVariant,
    required this.error,
    required this.onError,
    required this.errorContainer,
    required this.onErrorContainer,
    required this.inverseSurface,
    required this.onInverseSurface,
    required this.inversePrimary,
    required this.scrim,
    required this.noticeBackground,
    required this.noticeForeground,
    required this.noticeAction,
    required this.tones,
    required this.shortcutInks,
  });

  final Brightness brightness;
  final Color ground;
  final Color surface;
  final Color surfaceElevated;
  final Color primary;
  final Color onPrimary;
  final Color primaryContainer;
  final Color onPrimaryContainer;
  final Color secondary;
  final Color onSecondary;
  final Color secondaryContainer;
  final Color onSecondaryContainer;
  final Color tertiary;
  final Color onTertiary;
  final Color onSurface;
  final Color onSurfaceVariant;
  final Color outline;
  final Color outlineVariant;
  final Color error;
  final Color onError;
  final Color errorContainer;
  final Color onErrorContainer;
  final Color inverseSurface;
  final Color onInverseSurface;
  final Color inversePrimary;
  final Color scrim;
  final Color noticeBackground;
  final Color noticeForeground;
  final Color noticeAction;
  final List<Color> tones;
  final List<Color> shortcutInks;

  bool get isDark => brightness == Brightness.dark;

  Color tone(int index) => tones[index % tones.length];
  Color shortcutInk(int index) =>
      isDark ? tokens.cream : shortcutInks[index % shortcutInks.length];

  factory LifePalette.resolve({required bool dark, required bool contrast}) =>
      LifePalette(
        brightness: dark ? Brightness.dark : Brightness.light,
        ground: dark ? tokens.darkGround : tokens.cream,
        surface: dark ? tokens.darkSurface : tokens.surfaceLight,
        surfaceElevated: dark ? tokens.indigoShade : tokens.indigoWash,
        primary: dark ? tokens.primaryOnDark : tokens.indigoInk,
        onPrimary: dark ? tokens.darkGround : tokens.cream,
        primaryContainer: dark ? tokens.indigoShade : tokens.indigoWash,
        onPrimaryContainer: dark ? tokens.creamSoft : tokens.midnight,
        secondary: dark ? tokens.goldOnDark : tokens.gold,
        onSecondary: dark ? tokens.darkGround : tokens.cream,
        secondaryContainer: dark ? tokens.goldTintDark : tokens.goldTint,
        onSecondaryContainer: dark ? tokens.creamSoft : tokens.goldDeep,
        tertiary: dark ? tokens.goldOnDark : tokens.iconPlum,
        onTertiary: dark ? tokens.darkGround : tokens.cream,
        onSurface: dark ? tokens.creamSoft : tokens.ink,
        onSurfaceVariant: contrast
            ? (dark ? tokens.cream : tokens.midnight)
            : dark
            ? tokens.onSurfaceVariantDark
            : tokens.mutedInk,
        outline: dark ? tokens.onSurfaceVariantDark : tokens.mutedInk,
        outlineVariant: contrast
            ? (dark ? tokens.onSurfaceVariantDark : tokens.mutedInk)
            : dark
            ? tokens.outlineDark
            : tokens.outlineLight,
        error: dark ? tokens.errorDark : tokens.errorLight,
        onError: dark ? tokens.onErrorDark : tokens.onErrorLight,
        errorContainer: dark
            ? tokens.errorContainerDark
            : tokens.errorContainerLight,
        onErrorContainer: dark
            ? tokens.onErrorContainerDark
            : tokens.onErrorContainerLight,
        inverseSurface: dark ? tokens.cream : tokens.ink,
        onInverseSurface: dark ? tokens.ink : tokens.cream,
        inversePrimary: dark ? tokens.indigoInk : tokens.primaryOnDark,
        scrim: tokens.midnight,
        noticeBackground: dark ? tokens.indigoShade : tokens.ink,
        noticeForeground: tokens.creamSoft,
        noticeAction: tokens.goldOnDark,
        tones: dark ? tokens.darkTones : tokens.lightTones,
        shortcutInks: tokens.shortcutInks,
      );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is LifePalette &&
          brightness == other.brightness &&
          ground == other.ground &&
          surface == other.surface &&
          primary == other.primary &&
          secondary == other.secondary &&
          onSurface == other.onSurface &&
          onSurfaceVariant == other.onSurfaceVariant &&
          outlineVariant == other.outlineVariant &&
          error == other.error;

  @override
  int get hashCode => Object.hash(
    brightness,
    ground,
    surface,
    primary,
    secondary,
    onSurface,
    onSurfaceVariant,
    outlineVariant,
    error,
  );
}

/// Script-aware text roles matching docs/UI_RULES.md.
@immutable
class LifeTextStyles {
  const LifeTextStyles({
    required this.displayLarge,
    required this.displayMedium,
    required this.displaySmall,
    required this.headlineLarge,
    required this.headlineMedium,
    required this.headlineSmall,
    required this.appBarTitle,
    required this.titleLarge,
    required this.titleMedium,
    required this.titleSmall,
    required this.bodyLarge,
    required this.bodyMedium,
    required this.bodySmall,
    required this.labelLarge,
    required this.labelMedium,
    required this.labelSmall,
    required this.clock,
  });

  final TextStyle displayLarge;
  final TextStyle displayMedium;
  final TextStyle displaySmall;
  final TextStyle headlineLarge;
  final TextStyle headlineMedium;
  final TextStyle headlineSmall;
  final TextStyle appBarTitle;
  final TextStyle titleLarge;
  final TextStyle titleMedium;
  final TextStyle titleSmall;
  final TextStyle bodyLarge;
  final TextStyle bodyMedium;
  final TextStyle bodySmall;
  final TextStyle labelLarge;
  final TextStyle labelMedium;
  final TextStyle labelSmall;
  final TextStyle clock;

  static const fallbackFamilies = [
    'Noto Naskh Arabic',
    'Noto Sans Devanagari',
    'Noto Sans Bengali',
  ];

  factory LifeTextStyles.resolve({
    required LifePalette palette,
    required String lang,
  }) {
    final tracking = tokens.noTracking(lang) ? 0.0 : null;
    TextStyle display(double size, double latinTracking) => TextStyle(
      fontFamily: tokens.noTracking(lang) ? 'Manrope' : 'Editorial',
      fontFamilyFallback: fallbackFamilies,
      fontSize: size,
      fontWeight: tokens.noTracking(lang) ? FontWeight.w800 : FontWeight.w400,
      letterSpacing: tracking ?? latinTracking,
      height: tokens.headingHeight(lang),
      color: palette.onSurface,
    );
    TextStyle body(double size, {Color? color, FontWeight? weight}) =>
        TextStyle(
          fontFamily: 'Manrope',
          fontFamilyFallback: fallbackFamilies,
          fontSize: size,
          fontWeight: weight ?? FontWeight.w400,
          height: tokens.bodyHeight(lang),
          color: color ?? palette.onSurface,
        );
    final lg = display(tokens.AppType.pageTitle, -.6);
    final md = display(tokens.AppType.headline, -.45);
    final sm = display(tokens.AppType.heading, -.25);
    final appBar = TextStyle(
      fontFamily: tokens.noTracking(lang) ? 'Manrope' : 'Editorial',
      fontFamilyFallback: fallbackFamilies,
      fontSize: tokens.noTracking(lang)
          ? tokens.AppType.title + 2
          : tokens.AppType.appBar,
      fontWeight: tokens.noTracking(lang) ? FontWeight.w800 : FontWeight.w400,
      letterSpacing: tracking ?? -.3,
      height: tokens.headingHeight(lang),
      color: palette.onSurface,
    );
    return LifeTextStyles(
      displayLarge: lg,
      displayMedium: md,
      displaySmall: sm,
      headlineLarge: lg,
      headlineMedium: md,
      headlineSmall: TextStyle(
        fontFamily: 'Manrope',
        fontFamilyFallback: fallbackFamilies,
        fontSize: tokens.AppType.heading,
        fontWeight: FontWeight.w800,
        letterSpacing: tracking ?? -.2,
        height: tokens.headingHeight(lang),
        color: palette.onSurface,
      ),
      appBarTitle: appBar,
      titleLarge: appBar,
      titleMedium: TextStyle(
        fontFamily: 'Manrope',
        fontFamilyFallback: fallbackFamilies,
        fontSize: tokens.AppType.body,
        fontWeight: FontWeight.w700,
        height: tokens.headingHeight(lang),
        color: palette.onSurface,
      ),
      titleSmall: TextStyle(
        fontFamily: 'Manrope',
        fontFamilyFallback: fallbackFamilies,
        fontSize: tokens.AppType.bodySmall,
        fontWeight: FontWeight.w700,
        height: tokens.headingHeight(lang),
        color: palette.onSurface,
      ),
      bodyLarge: body(tokens.AppType.body),
      bodyMedium: body(tokens.bodyFloor(lang)),
      bodySmall: body(tokens.AppType.caption, color: palette.onSurfaceVariant),
      labelLarge: const TextStyle(
        fontFamily: 'Manrope',
        fontFamilyFallback: fallbackFamilies,
        fontSize: tokens.AppType.bodySmall,
        fontWeight: FontWeight.w700,
      ),
      labelMedium: const TextStyle(
        fontFamily: 'Manrope',
        fontFamilyFallback: fallbackFamilies,
        fontSize: tokens.AppType.label,
        fontWeight: FontWeight.w700,
      ),
      labelSmall: const TextStyle(
        fontFamily: 'Manrope',
        fontFamilyFallback: fallbackFamilies,
        fontSize: tokens.AppType.caption,
        fontWeight: FontWeight.w700,
      ),
      clock: TextStyle(
        fontFamily: 'Manrope',
        fontFamilyFallback: fallbackFamilies,
        fontSize: 40,
        fontWeight: FontWeight.w700,
        height: 1.1,
        fontFeatures: const [FontFeature.tabularFigures()],
        color: palette.onSurface,
      ),
    );
  }
}

/// Complete immutable design system token bag for My Muslim Life.
@immutable
class LifeThemeData {
  const LifeThemeData({
    required this.dark,
    required this.contrast,
    required this.lang,
    required this.palette,
    required this.text,
  });

  final bool dark;
  final bool contrast;
  final String lang;
  final LifePalette palette;
  final LifeTextStyles text;

  Brightness get brightness => palette.brightness;

  Duration get pressDuration => const Duration(milliseconds: 150);
  Duration get stateDuration => const Duration(milliseconds: 200);
  Duration get sheetDuration => const Duration(milliseconds: 300);

  factory LifeThemeData.resolve({
    required bool dark,
    required bool contrast,
    required String lang,
  }) {
    final palette = LifePalette.resolve(dark: dark, contrast: contrast);
    return LifeThemeData(
      dark: dark,
      contrast: contrast,
      lang: lang,
      palette: palette,
      text: LifeTextStyles.resolve(palette: palette, lang: lang),
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is LifeThemeData &&
          dark == other.dark &&
          contrast == other.contrast &&
          lang == other.lang &&
          palette == other.palette;

  @override
  int get hashCode => Object.hash(dark, contrast, lang, palette);
}

/// Inherited design theme replacing Material `Theme` / `ThemeData`.
class LifeTheme extends InheritedWidget {
  const LifeTheme({super.key, required this.data, required super.child});

  final LifeThemeData data;

  static LifeThemeData of(BuildContext context) {
    final widget = context.dependOnInheritedWidgetOfExactType<LifeTheme>();
    if (widget != null) return widget.data;
    final brightness = MediaQuery.maybePlatformBrightnessOf(context);
    final contrast = MediaQuery.maybeHighContrastOf(context) ?? false;
    final lang = Localizations.maybeLocaleOf(context)?.languageCode ?? 'en';
    return LifeThemeData.resolve(
      dark: brightness == Brightness.dark,
      contrast: contrast,
      lang: lang,
    );
  }

  static LifeThemeData? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<LifeTheme>()?.data;

  @override
  bool updateShouldNotify(LifeTheme oldWidget) => oldWidget.data != data;
}
