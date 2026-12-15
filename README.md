# My Muslim Life: Prayer Times

Android development build • Flutter 3.50.3 stable / Dart 3.14.3 • local ID `dev.local.life`. Launcher name **My Muslim Life**. Phase 1 is incomplete. Read [implementation status](IMPLEMENTATION_STATUS.md) before using the app. No approved prayer source is bundled. Do not rely on this build for prayer or fasting decisions.

## Run

Install the pinned Flutter SDK, JDK 21, Android SDK 36, Android build tools 36.0.0 and NDK 28.2.13676358. One plugin also uses platform 35. Accept Android licenses and connect an Android API 26+ test device. Initial dependency resolution requires internet access. On Linux install libsqlite3-dev for host tests.

```sh
flutter doctor -v
flutter pub get
flutter gen-l10n
flutter analyze
flutter test
flutter run
flutter build apk --debug --target-platform android-arm64
```

The ARM64 artifact is written to `build/app/outputs/flutter-apk/app-debug.apk`. For another device architecture use `flutter run` or omit the platform flag. For the storage, widget and alarm integration checks, use the isolated debug package below. It uses a separate Android UID and writes a synthetic probe to its own vault. Replace DEVICE_ID with the serial from `adb devices -l`.

```sh
(cd android && ./gradlew -Ptarget-platform=android-arm64 -PisolatedDeviceTests=true -Ptarget=integration_test/device_test.dart assembleDebug)
adb -s DEVICE_ID install -r build/app/outputs/flutter-apk/app-debug.apk
adb -s DEVICE_ID shell am start -S -W -n dev.local.life.deviceqa/dev.local.life.MainActivity
adb -s DEVICE_ID logcat --pid="$(adb -s DEVICE_ID shell pidof dev.local.life.deviceqa)" -s flutter
```

Wait for the final Flutter test result. Rebuild the regular APK before distributing any debug artifact because the two targets use the same output path.

CI configuration is under .github/workflows. Host screenshots in docs/screenshots are rendered by `flutter test tool/screens.dart` on the Flutter host. They are widget renders with development settings and the host clock.

## Try it

1. Select language, continue as guest and choose a safety band. Choose dashboard cards, a city and a display style. Alerts start off. Complete setup with a real task or skip.
2. In Plan use + to make activities. A fixed one-off keeps its instant. Daily, weekly and monthly wall-clock repeats follow the selected city. A gap advances to the next valid minute, an overlap uses the first occurrence, and a monthly recurrence clamps to the last day. Relative items retain their anchor date and stay unresolved without a source. Preview shows up to three occurrences. Check an item to finish it or tap its title for actions.
3. Adult calendar import accepts pasted iCalendar text containing one nonrecurring VEVENT with UID, SUMMARY, UTC DTSTART and DTEND in basic format at whole minutes, lasting 5–720 minutes. The copy is read-only and disconnected from the original calendar. No remote fetch occurs.
4. Tools provides a manual Qibla bearing for the selected city, estimated arithmetic Hijri date, optional meal planning, lists and focus. No magnetometer readings are simulated. A meal anchor requires a separately defined source value.
5. Circle is local only. For a shared device, an adult can set a guardian PIN, create a nickname and assign ordinary chores. Exit requires that PIN. There is no PIN recovery. Clearing Android app storage destroys the local data.
6. Profile opens display, alerts, language, location, pause, export, widget and reset controls. Export is plaintext JSON via the Android document picker. Keep the chosen file private. Reset does not erase external exports.

## Religious source contract

The unmodified handoff gate is in docs/religious_release_gate.json. The app accepts only a UTF-8 JSON document whose exact SHA-256 is on the compiled review list in lib/core/domain.dart. That list is intentionally empty. A self-declared approval field cannot authorize a document. Import currently rejects all files. Approval requires owner-recorded authorities, license, version, independent reference fixtures, reviewer, review date, validity and tolerance, followed by code review of the digest and tests. Do not copy test fixtures into the app.

The root fields are city, zone (IANA identifier), source, version and days. Each days key is an ISO civil date. Its object has ordered integer minute-of-day values for Fajr, Dhuhr, Asr, Maghrib and Isha. Separate optional keys include Sunrise, mosqueFajr through mosqueIsha, Suhoor and Iftar. Missing dates remain unavailable. A change in city clears the selected timetable. There is no fallback to astronomical guesses. Android release builds are deliberately blocked.

## Timetable review workflow

The initial distribution strategy is to seek licensed local timetables for each supported city. This build has zero approved sources. East London Mosque publishes local times but its terms require authorization for republication. Singapore MUIS also places conditions on reuse. No content from either was bundled. Availability on a public website does not establish redistribution rights.

For each candidate obtain written rights, date range, method version, coordinates, zone and a named independent reviewer's documented tolerance. Prepare a separate reference file in the same format from an independent source. Both files must cover exactly one calendar year. Run the offline numerical check from the project root.

```sh
dart run tool/compare_year.dart CITY YEAR TOLERANCE_MINUTES candidate.json reference.json
```

The command checks coverage including leap day, local wall times, order, source label differences and deviations for every candidate field. It cannot establish independence, permission, religious validity or authenticity. Record these separately, review DST, Ramadan and high-latitude cases, and obtain signed approval under docs/religious_release_gate.json. No command adds a digest to the production registry.

## Online prayer times in the Android debug build

In an adult profile select a supported city, tap **Prayer times** on Today, choose **Daily** and a date, then **Check online times**. Select Standard or Hanafi Asr and choose Continue. Each request uses [AlAdhan v1](https://aladhan.com/prayer-times-api). The provider automatically selects the calculation method and the result identifies it. Verify with a local mosque, especially when the method is experimental or differs from local practice.

Only the public city centre coordinates, date and school are included in the request. The provider also sees the connection IP. [AlAdhan terms](https://aladhan.com/credits-and-terms) describe free access without registration, up to 29 days of logs and no warranty. Requests have a timeout and size limit. The client rejects redirects, invalid or unordered times and mismatched dates, coordinates, zones or schools. A response is displayed temporarily and never stored or passed to alarms, widgets, meal planning or relative scheduling. No background lookups occur. The debug lookup is excluded from production. No independent religious approval is implied.

For live diagnostics use these optional commands. They contact the API using public city centres. The last argument in the single-city command is 1 for Hanafi and 0 for Standard. A successful probe checks transport and structure only.

```sh
dart tool/check_lookup.dart Delhi 2026-12-13 1
dart tool/probe_cities.dart 2026-12-13
```

## Additional local workflows

- Tap the date on Today for Plan. Quick Add offers a private list alongside activity types. Plan → Unfinished tasks supports moving a selection to tomorrow with undo.
- In Tools → Ramadan enable meal planning, then set each meal lead time. These defaults affect newly created meal activities. Meal alarms require opt-in, a reviewed anchor, notification access and an active mode. Reference-only online prayer times cannot supply meal anchors.
- Settings → Pin a private clock widget previews a clock or a clock with date. Save applies the style to existing widgets. Pin requests a new widget from Android. The widget uses device time independently of your planner city.
- See [the interactive handoff review](docs/implementation_review.html) and [implementation status](IMPLEMENTATION_STATUS.md) for outstanding items and validation limits.

## Privacy, calendar and alarms

- Onboarding offers family access as an optional shortcut. Skipping priorities restores defaults. Settings includes links to Circle, prayer sources and offline privacy information.
- Plan → Monthly can show estimated Hijri dates. Tools → Hijri calendar → Local calendar revision stores a personal source name, publication date, revision number and signed day adjustment for the chosen Gregorian month and city. A preview precedes changes. The adjustment affects display only. It cannot confirm Ramadan or modify religious anchors.
- In Settings, adult profiles can enable Time-sensitive alerts. On Android 12 and newer, the OS controls exact-alarm access. The app keeps an inexact fallback for each requested reminder, focus timer and authorized prayer alert. Normal task alerts remain inexact. Clear delivered notifications leaves future jobs alone.
- Exports use a field allowlist. Selecting tasks includes titles by default. Notes and schedule details need an additional opt-in. Lists include item text and completion state. Confirm the scope and store the plaintext file privately.
- CI defines API 30 and 35 Android emulator jobs in .github/workflows/check.yml. These run on a configured GitHub Actions runner. Local device tests need an isolated installation. They write a storage probe, check encryption and PIN derivation, read alarm status and temporarily toggle the widget style. They do not prove physical alarm delivery.

## Temporary travel

Open Adjust your day → Temporary trip. Pick a destination and duration, then review the destination time and changes to upcoming activities. Return home is available on Today during a trip. The planned return uses elapsed hours and the seven-day reminder horizon splits at that instant. A local wall-clock activity may repeat or skip on the crossing day. Fixed appointments keep their original UTC instant. The planner displays the active zone until it switches back, so dates beyond the return in the grid are not a multi-zone itinerary. Opening the app after expiry restores the home city and rechecks any stored home timetable against the current approval registry.
