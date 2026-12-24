import 'package:material_ui/material_ui.dart';

/// Design tokens: the single source for color, spacing, radius and type
/// values. Every color below is an exact-value lift of a literal that used
/// to be re-typed across `main.dart` and the painters, so adopting a token
/// never changes a rendered pixel by itself. The only new values are the
/// explicit error colors (previously seed-derived, chosen by nobody) and
/// they follow the Material 3 error roles for contrast on cream/darkGround.
///
/// Palette discipline (60/30/10): warm cream ground, deep emerald anchor,
/// gold accent used sparingly (<=5% of dense UI). Contrast-checked AA.

// Brand / ground / ink.
const green = Color(0xff14532d), cream = Color(0xfff7f3e9);
const gold = Color(0xff7a5e14), goldOnDark = Color(0xffe9c46a);
const ink = Color(0xff14231c), mutedInk = Color(0xff5b6b62);
const darkGround = Color(0xff0b241c), darkSurface = Color(0xff123129);

// Emerald family.
const emeraldDeep = Color(0xff0f3d2e); // splash ground, onPrimaryContainer
const emeraldMid = Color(0xff1b4332); // dark containers, snackbar, nav
const emeraldTint = Color(0xffdcebe0); // light primaryContainer / tone 0
const primaryOnDark = Color(0xff9cc5ae);
const onSurfaceVariantDark = Color(0xffa7c4b5);

// Cream / gold family.
const creamSoft = Color(0xfff3eadb); // on-dark text, snackbar content
const surfaceLight = Color(0xfffffdf7);
const outlineLight = Color(0xffe3dccb);
const outlineDark = Color(0xff2a453a);
const goldTint = Color(0xfff5ead2); // light secondaryContainer / tone 1
const goldTintDark = Color(0xff3a3222); // dark secondaryContainer / tone 1
const goldDeep = Color(0xff5c4710); // onSecondaryContainer (light)

// Panel tones, applied by index via `tone()` in main.dart. Index 0/1 alias
// the container colors above; 2/3 are the remaining tints.
const tone2Light = Color(0xffe8e2d2), tone3Light = Color(0xffdde8e2);
const tone2Dark = Color(0xff2a352e), tone3Dark = Color(0xff1e3a32);
const lightTones = [emeraldTint, goldTint, tone2Light, tone3Light];
const darkTones = [emeraldMid, goldTintDark, tone2Dark, tone3Dark];

// Shortcut icon hues (light theme; dark collapses to cream).
const iconSage = Color(0xff3d5a45), iconBronze = Color(0xff8a5a2b);
const shortcutInks = [green, gold, iconSage, iconBronze];

// Panel shadow (light theme only; dark separates by border, not shadow).
const panelShadow = Color(0x0d14231c);

// Explicit error roles. Destructive actions use these, never the emerald
// primary and never a seed-derived red.
const errorLight = Color(0xffb3261e), onErrorLight = cream;
const errorContainerLight = Color(0xfff9dedc);
const onErrorContainerLight = Color(0xff410e0b);
const errorDark = Color(0xfff2b8b5), onErrorDark = Color(0xff601410);
const errorContainerDark = Color(0xff8c1d18);
const onErrorContainerDark = errorContainerLight;

// Horizon / dial painter palette (illustration; exact values preserved).
const horizonHill = Color(0xff2d6a4f), horizonHillLight = Color(0xff40916c);
const horizonWindow = Color(0xffe7bd77);
const sunGlow = Color(0x88ffe6a2), sunGlowFade = Color(0x00e9c46a);
const sunRing = Color(0x38ffedc4), star = Color(0x96ffefcb);
const sunCore = Color(0xffffdfa3);
const horizonScrimStrong = Color(0xc90b241c);
const horizonScrimMid = Color(0xa10b241c);
const horizonScrimFade = Color(0x000b241c);
const dialBrass = Color(0xffffd998);
const dialRing = Color(0x50b7d6c2), dialTick = Color(0x88b7d6c2);
const needleShade = Color(0x400b241c);
const focusGold = Color(0xffffdb9d);
const focusTrack = Color(0x3740916c), focusRing = Color(0x5574c69d);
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

/// Type scale. Reading body is [body] (16); [caption]/[label] are metadata
/// only and must not carry paragraphs.
abstract final class AppType {
  static const caption = 12.0;
  static const label = 13.0;
  static const bodySmall = 14.0;
  static const body = 16.0;
  static const title = 18.0;
  static const heading = 22.0;
  static const headline = 28.0;
  static const pageTitle = 31.0;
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
