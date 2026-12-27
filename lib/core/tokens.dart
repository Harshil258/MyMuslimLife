import 'package:flutter/painting.dart';

/// The illustrated almanac palette. See docs/UI_RULES.md.
// Brand / ground / ink.
const indigoInk = Color(0xff293d70), cream = Color(0xfffaf7f2);
const gold = Color(0xff8b4a23), goldOnDark = Color(0xffffd395);
const ink = Color(0xff18233f), mutedInk = Color(0xff575e71);
const darkGround = Color(0xff0e1528), darkSurface = Color(0xff19233b);

// Indigo family.
const midnight = Color(0xff0d1731); // splash ground, onPrimaryContainer
const indigoShade = Color(0xff28395b); // dark containers, snackbar, nav
const indigoWash = Color(0xffe4ebfa); // light primaryContainer / tone 0
const primaryOnDark = Color(0xffb8ccff);
const onSurfaceVariantDark = Color(0xffbbc3d6);

// Cream / gold family.
const creamSoft = Color(0xfffaf4e9); // on-dark text, snackbar content
const surfaceLight = Color(0xfffffdf9);
const outlineLight = Color(0xffe5dfd6);
const outlineDark = Color(0xff35405d);
const goldTint = Color(0xfff8e7d4); // light secondaryContainer / tone 1
const goldTintDark = Color(0xff453025); // dark secondaryContainer / tone 1
const goldDeep = Color(0xff64391b); // onSecondaryContainer (light)

// Panel tones, applied by index via `tone()` in main.dart. Index 0/1 alias
// the container colors above; 2/3 are the remaining tints.
const tone2Light = Color(0xfff1e5ed), tone3Light = Color(0xffdceeea);
const tone2Dark = Color(0xff372d44), tone3Dark = Color(0xff16383c);
const lightTones = [indigoWash, goldTint, tone2Light, tone3Light];
const darkTones = [indigoShade, goldTintDark, tone2Dark, tone3Dark];

// Shortcut icon hues (light theme; dark collapses to cream).
const iconPlum = Color(0xff703f61), iconTeal = Color(0xff225c58);
const shortcutInks = [indigoInk, gold, iconPlum, iconTeal];

// Panel shadow (light theme only; dark separates by border, not shadow).
const panelShadow = Color(0x0a18233f);

// Explicit error roles. Destructive actions use these, never the indigo
// primary and never a seed-derived red.
const errorLight = Color(0xffb3261e), onErrorLight = cream;
const errorContainerLight = Color(0xfff9dedc);
const onErrorContainerLight = Color(0xff410e0b);
const errorDark = Color(0xfff2b8b5), onErrorDark = Color(0xff601410);
const errorContainerDark = Color(0xff8c1d18);
const onErrorContainerDark = errorContainerLight;

// Night illustration and dial accents.
const lakeInk = Color(0xff0b1630);
const lakeClear = Color(0x000b1630);
const dialBrass = Color(0xffffd998);
const dialRing = Color(0x50b6c4de), dialTick = Color(0x88b6c4de);
const needleShade = Color(0x400e1528);
const focusGold = Color(0xffffdb9d);
const focusTrack = Color(0x3778789a), focusRing = Color(0x55849bc9);
const focusTick = Color(0x5fffffff);

/// Spacing scale. Rhythm: [sm] inside a group, [lg] between groups,
/// [md] screen margin and in-panel grouping.
abstract final class AppSpace {
  static const xs = 4.0;
  static const sm = 8.0;
  static const md = 16.0;
  static const lg = 24.0;
  static const xl = 32.0;

  /// Bottom scroll clearance so content clears the FAB / navigation bar.
  static const pageBottom = 96.0;
}

/// Corner radius scale.
abstract final class AppRadius {
  static const xs = 8.0;
  static const sm = 12.0;
  static const md = 16.0;
  static const lg = 20.0;
}

/// Type scale. Dense app UI keeps a calm ~1.2× progression:
/// root display 30, pushed app-bar 22, KPI headline 26, section heading 18,
/// reading body 16, secondary 14, label 13, caption 12.
abstract final class AppType {
  static const caption = 12.0;
  static const label = 13.0;
  static const bodySmall = 14.0;
  static const body = 16.0;
  static const title = 18.0;
  static const appBar = 22.0;
  static const heading = 18.0;
  static const headline = 26.0;
  static const pageTitle = 30.0;
}

/// Arabic and Urdu letters join; negative letter-spacing disconnects them.
/// Devanagari and Bengali conjuncts/matras break the same way, so tracking
/// is dropped for all four scripts.
bool noTracking(String lang) => const {'ar', 'ur', 'hi', 'bn'}.contains(lang);

/// Heading line-height per script. Nastaliq (Urdu) ascenders/descenders
/// clip below ~1.6; Arabic needs ~1.4; Latin keeps the tight display fit.
double headingHeight(String lang) => switch (lang) {
  'ur' => 1.6,
  'ar' => 1.4,
  'hi' || 'bn' => 1.35,
  _ => 1.2,
};

/// Body line-height per script. Urdu reading text needs ~1.9 to keep
/// Nastaliq lines from colliding; Arabic ~1.65.
double bodyHeight(String lang) => switch (lang) {
  'ur' => 1.9,
  'ar' => 1.65,
  'hi' || 'bn' => 1.6,
  _ => 1.5,
};

/// Reading-size floor: Arabic/Urdu body text renders small at Latin sizes,
/// so their smallest reading size is 16 rather than 14.
double bodyFloor(String lang) =>
    (lang == 'ar' || lang == 'ur') ? AppType.body : AppType.bodySmall;
