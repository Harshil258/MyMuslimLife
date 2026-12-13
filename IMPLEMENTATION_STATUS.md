# My Muslim Life: Prayer Times
Plan • Android first, local development namespace dev.local.life. Start with scheduling tests, offline state and a fail-closed reviewed timetable adapter. Build accessible onboarding and Today, planner, local tools, permissions and protected household. Validate on host then Android. No Phase 2 until Phase 1 passes. No assumed authority, locale, legal or release approval.

## Development checkpoint

Phase 1 remains open. All 60 route contracts were reviewed. The application combines some flows into modal editors and consolidated pages. The original acceptance checklist in docs/acceptance_tests.csv is preserved. Host regression coverage below does not replace device acceptance. There are no remote accounts, services, payments, scoring, private worship records, or bundled prayer times.

| Feature and routes | Implemented | Open or unverified | Host coverage |
|---|---|---|---|
| F01 O01–O08, S01 | Guest onboarding, language, band, priorities, city, style, task alerts, first activity | Optional one-time approximate location within 75 km of a listed city. No device age verification or multiple isolated adult stores | Q30, Q28 |
| F02 T02–04 | Adult debug AlAdhan reference view, day and month navigation, dated import comparison, five distinct starts, separate sunrise and congregation, next/countdown, exact file digest approval check, source/version validation | No approved method, authority files, independent year of fixtures, per-convention choices, grouping or reviewer sign-off. All production imports and calculations unavailable | Q02, Q03 parser only, Q04, Q10–11 synthetic tests |
| F03 H01–03 | Card visibility/order, timeline, pause expiry, restore, city change, explicit flexible carry-forward | Busy, rest, shift and travel previews available. Timed travel return and early restore available. No per-card pause | Dashboard, Q22 |
| F04 P01–08, P12 | Day agenda, week selection, monthly picker, tablet week pane, add/edit, single/future scope, notes, elapsed offsets, DST and monthly clamp, overlap detection, next slot for new one-off, undo, limited read-only ICS import | Includes a marked month grid, weekday sets, count limits, categories, preferred hours and discard confirmation. External calendar synchronization and exhaustive future conflict scanning remain open. Unscheduled items live under creation date. Removed occurrences remain as exclusions. Source changes show counts and the first change per affected task | Q04, Q10–16, Q30 |
| F05 P09–11 | Local lists, add, reorder in both directions, edit, check, remove, timer presets, pause/reset and persisted end | No process-kill or OS background validation, optional completion alert unverified on hardware | List and Q37 widget tests |
| F06 O07, S04 | Android contextual permission, seven-day rolling inexact jobs, neutral content, reboot/update/time broadcasts, pause, rebuild on resume | Quiet hours, channel controls and alert diagnostics added. Selective exact scheduling with an inexact fallback. No custom sound files. Device clock/zone changes while closed reuse previously planned instants until reopen. OS scheduling is separate from data commit. Pending timestamps in app-private preferences. No device reliability claim | Host eligibility and denial checks Q16, Q19, Q22, Q49 |
| F07 T05–06 | True bearing from city center with manual alignment and RTL-safe dial, arithmetic Hijri estimate, month overlay and personal city/month source revisions | Opt-in Android sensor and declination path needs hardware validation. No reviewed regional dates or revision feed. Offset affects display only | Q08 math, Q32 layout, epoch |
| F08 T07–08 | Explicit opt-in, meal lead times and reminder defaults, distinct optional source anchors, guarded share preview | No approved meal data, confirmed Ramadan date or fasting record. No automatic prompts | Q49 |
| F09 S02–09 | Five draft ARB locales, dark/light, system text scaling, local export of selected task/list scope, reset, secure window, PIN gate for child exit | Device credential lock, high contrast, text size and reduced motion added. Native language review, accessibility audit and legal review pending. Some platform and fallback messages use English. Android reset, export and key invalidation need testing | Q27 memory only, Q30, Q32 |
| F10 C01, K01–04 | Local household lists, named child profiles, guardian PIN and retry delay, assigned chores, flower state, gated exit | No guardian identity verification, PIN recovery or third-party security audit. Profile renaming and PIN changes available. Android PIN derivation uses PBKDF2-HMAC-SHA256 with 600,000 iterations and legacy upgrade on authentication | Q28–29 widget paths |
| F11 S03, S08 | Neutral Android clock and date widget, pin request, offline-voice selection and speech rate, read/stop with text fallback | Two clock styles. No task or prayer widget data or speech pause. Device and voice-pack behavior unverified | Android only, untested |
| F12–15 | None | Deferred by phase gates | Not run |
| T09, W01–W04 | Remembrance counter (`/tools/tasbih`), My space (`/space`), encrypted `sealed_entity` journal (`/space/journal`, `/space/journal/edit/:id`), quiet timer (`/space/quiet`) | Physical-device audio/haptics and TalkBack traversal pending | `tasbih_test.dart`, `space_test.dart` |
| C02–C08, A01–A03 | Offline-first circle creation, invite tokens, shared calendar/lists outbox, safety report, guest/offline account & membership notices | Remote sync server, auth backend, and Play Billing service not connected | `circle_account_test.dart` |

### Implementation choices and risks

- Flutter Riverpod ChangeNotifier, go_router redirects, Flutter gen-l10n and Drift schema version 2. The SQL reference tables are created with foreign keys. A transactional migration splits the version 1 snapshot into encrypted task, list and child records with an encrypted manifest. Missing or altered records fail closed. Domain-specific indexed queries and separate per-profile keys remain open. Android Keystore AES-GCM, noBackupFilesDir, FLAG_SECURE and disabled backup are configured. Clearing storage or losing the key can be unrecoverable.
- Fourteen approximate city centers are developer-entered for evaluation. Verify coordinate provenance and city license before distribution. Timezone data comes from the locked timezone package. Calendar estimates use the civil tabular epoch. Direction uses the initial great-circle bearing. The landscape is decorative and independent of prayer or moon calculations.
- UI revision follows the owner's direction to depart from the handoff visuals. Original Flutter-painted landscape and manual compass, editorial headings and modular shortcuts. Visual research included [Awwwards mobile apps](https://www.awwwards.com/websites/mobile-apps/) and [UI8](https://ui8.net/). Dribbble returned empty HTTP 202 responses. No third-party screen artwork was copied. Manrope and DM Serif Display are bundled with OFL files. Platform fallback handles other scripts. Package license texts are collected under docs/licenses. Full native and transitive license/security review remains pending.
- Android-only scaffold, min API 26, compile/target 36. No iOS build. Debug builds include Flutter tooling and debug network permission. An adult-only debug lookup contacts AlAdhan on explicit request. No analytics, ads or cloud sync. Device policies and third-party speech engine behavior require review.
- Release stop conditions include religious and legal approval, native review, child-safety assessment, device security, notification reliability, trademark/package clearance, store privacy disclosures and device QA. No Phase 2 work was started.

### Verification log

| Command | Result |
|---|---|
| flutter pub get and flutter gen-l10n | Resolved with checked-in lockfile, generated five locales |
| dart format --output=none --set-exit-if-changed lib/core lib/features lib/main.dart test integration_test tool | Passed |
| flutter analyze | No issues found. Generated translation files excluded from lint |
| flutter test -r expanded | 83 host tests passed, including Drift open/close, synthetic scheduling, guardian PIN, compact layouts, calendar deduplication, T09 tasbih, W01-W04 space/journal, and C02-C08/A01-A03 outbox flows |
| flutter test tool/screens.dart -r expanded | Passed. Eight host renders in docs/screenshots |
| flutter build apk --debug --target-platform android-arm64 | Passed. Build excludes optional Vulkan validation layer. Use an ARM64 Android device only. Other SQLite ABIs packaged by the plugin do not include Flutter engines |
| Android build tools 36 apksigner verify --verbose and unzip -tq | Verified v2 debug signature and archive integrity |
| adb devices & integration_test/device_test.dart | Device `X4Y9QSOZ4DEADEDM` (`RMX3085`) connected; `assembleDebug` failed on host Android SDK path containing a space (`/Volumes/Harshil HDD/Android/sdk/.../sdkmanager`). Android runtime verification still pending |
| Full acceptance and release testing | Not run. See open requirements above. No authority or translation certification |

Build recovery included installing Flutter and the Android SDK/JDK, resolving Gradle network configuration, moving build dependencies to temporary storage, and rebuilding after the first attempt filled the workspace. Local machine paths and signing material are excluded from source. Dependencies must be provisioned independently on a fresh host.

### Phase 1 validation handoff

The monthly timetable opens a selected day even when no source exists. The host test exercises that path at 320 logical pixels and 200% text. Import confirmation shows the city, source, version, file span and selected date comparison. Only an authorized digest can reach confirmation. The preview includes future dependent activity counts and the first change for each task. It does not list every changed day.

The following work needs external evidence. Keep the original acceptance CSV unchanged until each result is recorded with the build hash, platform, tester and evidence.

1. Obtain licensed city coverage, method rules, an independent reference year and a named reviewer's approval. Run the README comparison, evaluate all exceptional dates, then review the exact file digest and registry change. Repeat Q01–06 on a dedicated test build.
2. On a clean dedicated Android installation run the integration command in README. Check onboarding and cold restart in airplane mode. Test notification denial, grant, channel disablement, reboot, time-zone changes and cancellation after reset. Compare scheduled and actual delivery on both stock and vendor Android. Record clock, time zone, power mode and permission state.
3. Test with and without a rotation sensor, in poor magnetic conditions and with location permission denied. Compare against an independently surveyed bearing. Check protected content in the recent-apps view, lock after backgrounding, child-mode escape attempts and neutral widget behavior. Use only test records.
4. Have native readers validate all five locales including terminology, numerals and mixed-direction text. Run TalkBack traversal at 200% on phone and tablet. Obtain privacy, licensing and child-safety reviews before any distribution.

### Online lookup verification

On 13 December 2026 the host Dart client validated the structure of all 14 city responses for that date using Standard Asr. The Delhi Hanafi and London Standard requests also passed individual checks. See docs/verification/aladhan.txt for provider-selected methods. Dubai was labelled experimental. The Berlin method is associated with a French organization. The API is a reference for adult testers only. Its methods have no approval here. The additional online.png host render uses a captured Delhi Hanafi response for that same date. The APK contains no cached result. Android networking still needs device validation.

### Handoff comparison

[Search the 60 screen specifications and 50 acceptance scenarios](docs/implementation_review.html). The [screen table](docs/phase_audit.csv) preserves each target route, layout, action, state and acceptance condition. The [QA table](docs/qa_audit.csv) lists host test file references by ID. These are coverage pointers only. The blueprint's test execution column remains unchanged.

Of 45 first-phase screens, 26 have the main path implemented, 15 remain partial and 4 require approved religious data. All 15 second-phase screens remain deferred. The counts reflect implementation review, not device acceptance. This pass added tool pinning, device language selection, filtered city search, two-way card and list reordering, item counts, speech rate controls, display reset and redacted diagnostic copying. Native speech output and clipboard behavior still need Android validation.


### Planner and household update

- Conflict review covers the first 366 calendar days from a proposed start and the first three previewed occurrences, with a 6,200-day enumeration ceiling. It omits unresolved times and reports at most twelve conflict details plus the count of additional conflicts. This is a bounded scan. Very large plans still need low-end-device performance testing.
- Quick Add can create a list. Unfinished flexible and unscheduled activities can move together to tomorrow with preview and undo. Busy mode can end before midnight. Future series edits retain exclusions. Fixed activities keep their instant across the international date line.
- A guardian can rename a chore after PIN verification. The child detail dialog supports completion and undo. A finished garden does not unlock adult navigation.
- The Android clock widget now has a date variant and a style preview. The native preference contains one Boolean and is cleared on reset. The Android share sheet only receives a confirmed text summary of a reviewed meal timetable. No reviewed timetable is bundled. Host tests use synthetic data only for isolated checks.
- Phase 1 remains open. Neither live Android launcher rendering, native sharing, alarm delivery nor release readiness has been certified.


### Notification, privacy and local calendar update

An adult may explicitly choose Android exact access for time-sensitive alerts. The native scheduler checks access before scheduling and keeps an inexact fallback with a separate PendingIntent. Both deliveries consume the same stored timestamp to avoid duplicate notifications. The operating system may still throttle or cancel work. Permission revocation, reboot and duplicate delivery need real-device checks. A manifest check confirmed SCHEDULE_EXACT_ALARM, with no USE_EXACT_ALARM declaration.

Onboarding includes a family shortcut and alert-channel testing. Export scope uses a field allowlist with title-only tasks by default. Private details require a separate choice. Clearing delivered alerts is independent of the stored schedule. Personal calendar revisions affect only displayed estimates and cannot authorize a religious date.

Five Android integration tests and two CI emulator configurations are included. Neither the CI jobs nor the device tests have run here. The host tests simulate Android channel responses. No independent authority, licensing, security or native-language review is implied. External support details remain unset because the handoff supplies no verified recipient.

### Travel and calendar validation

Temporary travel stores the home city, prior source bytes, alert preferences, display adjustment and a return instant in the encrypted store. The scheduler calculates destination and home portions of the rolling window separately. Travel preview lists the first upcoming occurrence of each affected activity within the trip. The visible planner uses one active zone. On reopening, resuming or returning to the current page, expired travel restores the home city and validates its stored source again. A user can also explicitly return early. Host tests cover DST-independent fixed instants, a London to Delhi alarm boundary, denied source restoration, a rejected nested trip and early return through Today.

The estimated Hijri overlay has a large-text list fallback. Monthly Add is in the page header so it cannot cover a date. The two-calendar capture in docs/screenshots/dual_calendar.png is a host render. Full device and native-reader verification are still required.
