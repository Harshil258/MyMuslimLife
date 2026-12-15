# Realme 8 device run, 15 December 2026

RMX3085, Android 13, 1080 × 2400 at 480 dpi. The debug integration target ran 59 tests in 7m29s. Flutter also counted teardown. The normal build was restored and cold launched. ARTEMIS found the language selector and Continue. The app was stopped afterward.

## Layout coverage

38 states per language. English used default text size. Arabic, Urdu, Bengali and Hindi used 200% text and reduced motion. Arabic and Bengali used dark mode. Urdu used high contrast. Each pass checked route, Flutter errors, viewport and scrolling where supported, plus opening, scrolling and closing the prayer guide on the daily timetable. A separate 320 logical pixel host run reproduced a counter overflow before the fix and passed afterward.

| Route and stage | en | ar | ur | bn | hi |
|---|---|---|---|---|---|
| /welcome stage 0 | Pass | Pass | Pass | Pass | Pass |
| /welcome stage 1 | Pass | Pass | Pass | Pass | Pass |
| /welcome stage 2 | Pass | Pass | Pass | Pass | Pass |
| /welcome stage 3 | Pass | Pass | Pass | Pass | Pass |
| /welcome stage 4 | Pass | Pass | Pass | Pass | Pass |
| /welcome stage 5 | Pass | Pass | Pass | Pass | Pass |
| /welcome stage 6 | Pass | Pass | Pass | Pass | Pass |
| /welcome stage 7 | Pass | Pass | Pass | Pass | Pass |
| /today stage 8 | Pass | Pass | Pass | Pass | Pass |
| /plan/day stage 8 | Pass | Pass | Pass | Pass | Pass |
| /circle stage 8 | Pass | Pass | Pass | Pass | Pass |
| /tools stage 8 | Pass | Pass | Pass | Pass | Pass |
| /settings stage 8 | Pass | Pass | Pass | Pass | Pass |
| /plan/lists stage 8 | Pass | Pass | Pass | Pass | Pass |
| /plan/focus stage 8 | Pass | Pass | Pass | Pass | Pass |
| /tools/prayer stage 8 | Pass | Pass | Pass | Pass | Pass |
| /tools/qibla stage 8 | Pass | Pass | Pass | Pass | Pass |
| /tools/hijri stage 8 | Pass | Pass | Pass | Pass | Pass |
| /tools/ramadan stage 8 | Pass | Pass | Pass | Pass | Pass |
| /tools/tasbih stage 8 | Pass | Pass | Pass | Pass | Pass |
| /space stage 8 | Pass | Pass | Pass | Pass | Pass |
| /space/journal stage 8 | Pass | Pass | Pass | Pass | Pass |
| /space/quiet stage 8 | Pass | Pass | Pass | Pass | Pass |
| /circle/new stage 8 | Pass | Pass | Pass | Pass | Pass |
| /circle/invite stage 8 | Pass | Pass | Pass | Pass | Pass |
| /circle/report stage 8 | Pass | Pass | Pass | Pass | Pass |
| /account/sign-in stage 8 | Pass | Pass | Pass | Pass | Pass |
| /account stage 8 | Pass | Pass | Pass | Pass | Pass |
| /account/plus stage 8 | Pass | Pass | Pass | Pass | Pass |
| /today/edit stage 8 | Pass | Pass | Pass | Pass | Pass |
| /today/adapt stage 8 | Pass | Pass | Pass | Pass | Pass |
| /plan/review stage 8 | Pass | Pass | Pass | Pass | Pass |
| /space/journal/edit/new stage 8 | Pass | Pass | Pass | Pass | Pass |
| /circle/a/calendar stage 8 | Pass | Pass | Pass | Pass | Pass |
| /circle/a/lists stage 8 | Pass | Pass | Pass | Pass | Pass |
| /circle/a/members stage 8 | Pass | Pass | Pass | Pass | Pass |
| /circle/a/item/b stage 8 | Pass | Pass | Pass | Pass | Pass |
| /child/today stage 8 | Pass | Pass | Pass | Pass | Pass |

## Limits

Fixture navigation directly opens routes. These checks do not certify every button, popup, transition, keyboard, screen reader, translation or visual detail. Some platform results are simulated. Authentication, live household sync, moderation, billing, approved timetables, physical compass accuracy, alarm delivery across reboot and real persona validation remain open. See phase_audit.csv for implementation gaps.

## Passed test cases

- Circle and account C02-C08 circle outbox flows and A01-A03 account hub
- Private space Journal protects edits on back and failed saves
- Private space W01-W04 My space check-in, encrypted journal CRUD/search, and quiet timer
- Counter T09 remembrance counter increments, undoes, switches target, and resets
- Extra controls Private pause durations and cancel
- Extra controls Focus presets, pause and cancel reset
- Extra controls Qibla live sensor, help and city dialog
- Extra controls Settings appearance, channels, help and cancellation
- Extra controls Hijri offsets, previous and next day
- Planner and settings Q17 schema v1, foreign keys and snapshot reopen
- Planner and settings Q30 onboard and create at 200%
- Planner and settings Q32 en compact layout and tools
- Planner and settings Q32 ar compact layout and tools
- Planner and settings Q32 hi compact layout and tools
- Planner and settings Q32 ur compact layout and tools
- Planner and settings Q32 bn compact layout and tools
- Planner and settings Q28 restricted shell
- Planner and settings Lists add, check and undo
- Planner and settings P10 list counts and reversible item movement
- Planner and settings S02 device locale and S09 redacted diagnostics
- Planner and settings Q37 focus start pause reset
- Planner and settings Q22 pause and restore
- Planner and settings Prayer month respects missing days and opens daily details
- Planner and settings Adult reference lookup needs consent and cancel keeps planner offline
- Planner and settings Reference success shows five prayers and sunrise without changing approved data
- Planner and settings T04 source removal reports affected tasks and preserves entries
- Planner and settings Q02 rejects pasted data and lists five prayers
- Planner and settings Q49 explicit meal opt-in, local calendar adjustment
- Planner and settings Q04 unresolved, complete, undo and delete
- Planner and settings Q28 guardian setup, enter, incorrect PIN and delayed exit
- Planner and settings Q27 theme, city change, reset local data
- Planner and settings T01 pin and unpin Qibla shortcut
- Planner and settings S03 speed reset and S07 filtered city selection
- Planner and settings H02 dashboard moves both ways
- Planner and settings Today cards hidden and restored
- Planner and settings Q15 import a UTC event twice and keep one read-only copy
- Planner and settings Weekly count, category and weekday chips persist
- Planner and settings Discard prompt protects edits and cancels cleanly
- Planner and settings S08 date preview saves style without pinning or sending planner data
- Planner and settings T08 explicit defaults do not schedule unavailable meals
- Planner and settings P04 quick add creates a private list without a task
- Planner and settings P12 review carries selected items only and supports undo
- Planner and settings Busy day can restore an explicitly hidden task
- Planner and settings Calendar month, agenda and non-destructive night shift
- Planner and settings Q25 cold launch shield and denied device authentication
- Planner and settings City lookup never persists raw location, explicit acceptance
- Planner and settings Q19 exact access is optional and denied access retains fallback
- Planner and settings O04 skip resets priorities and family shortcut can be restored
- Planner and settings Q07 local month revision is previewed, scoped and removable
- Planner and settings P03 optional lunar dates in large text agenda
- Planner and settings S05 clear delivered alerts requires confirmation
- Planner and settings Q26 export needs a second confirmation and defaults to titles
- Planner and settings H03 confirm travel and return early from Today
- Planner and settings Q18 denied alerts and Q02 unavailable detail
- Locale layouts Every page renders and scrolls in en
- Locale layouts Every page renders and scrolls in ar
- Locale layouts Every page renders and scrolls in ur
- Locale layouts Every page renders and scrolls in bn
- Locale layouts Every page renders and scrolls in hi

## Language selection follow-up, 15 December 2026

On the normal installation, Bengali was initially below the fold. After adjusting spacing and row height, ARTEMIS showed all five languages plus the system option above Continue on the 360 × 800 logical display. Selecting Bengali changed the title and Continue label. A force-stop and cold launch preserved Bengali. Tapping Arabic, Hindi, Urdu and English updated both labels in each language. The final selection was Use device language. The host suite checks that the selected tile follows the locale. TalkBack speech and large-text reachability require separate checks.

The combined run above preceded the language row change. The new host run passed 90 tests including the five layout sweeps and the new language control regression.

## Native Android follow-up

All five tests from integration_test/device_test.dart passed on RMX3085 Android 13 in 18 seconds using dev.local.life.deviceqa. The first run attempted to mutate a read-only Flutter channel response. The corrected test flips a bit in a copy and asserts that opening it fails.

- Reopened the encrypted database and recovered the committed synthetic value.
- Sealed identical text twice, observed different ciphertext, opened the original and rejected the altered copy.
- Read alarm access and diagnostic status. No alarm delivery was tested.
- Changed the widget date preference and restored its prior value. The home screen widget was not pinned.
- Verified identical PIN and salt inputs produce the same digest, and a different salt changes it.

## Navigation and shared lists follow-up

On the Realme 8, a manual guest journey reproduced the city list carrying its scroll position into the display settings. At 200% text the four labeled destinations opened their matching pages. The revised integration_test/navigation_test.dart then passed seven tests in 33 seconds on the isolated Android installation.

- City to style and style to notifications both opened at scroll offset zero.
- In each of English, Arabic, Hindi, Urdu and Bengali, four text targets were visible at 200% and taps reached Plan, Tools, Circle and Today. The tests checked a minimum height of 48 logical pixels.
- With synthetic shared data, cancelling at member selection preserved the item, saving without a member changed its title, and selecting a member assigned the item. Two edits were queued and completion stayed unchanged. No remote delivery was attempted.

The host suite passed 97 cases. These checks do not cover TalkBack narration or every device form factor.

## Accessibility follow-up

The isolated integration_test/accessibility_test.dart run passed all five locale cases on RMX3085 in 3m07s. Each covered 38 route or onboarding states, including the child view. The title was exposed as a nonempty semantic heading in every state. The audit checked Flutter's labeled tap target guideline and the Android 48 × 48 logical pixel minimum at overlapping scroll positions and on the prayer guide.

| Locale | Viewport checks | Repeated top fragments |
|---|---:|---:|
| English | 86 | 17 |
| Arabic | 131 | 21 |
| Urdu | 131 | 24 |
| Bengali | 136 | 24 |
| Hindi | 130 | 30 |
| Total | 614 | 116 |

The first scan reported short targets clipped by the safe area. A reproduction with simulated system insets showed the London chip at 48 pixels high and the same node scrolled 1.67 pixels above the viewport at 46.33. The test now recognizes top-clipped repeats only when the same node ID and label or tooltip already met both dimensions on the same page. Counts are samples, not distinct controls. The headless suite passed 97 tests. Speech output, focus traversal with TalkBack, contrast, and interactions outside the sampled states still need separate checks.
