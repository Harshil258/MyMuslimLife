# My Muslim Life design system

## Direction

An illustrated evening almanac. A person opening the app on a commute needs the next prayer, its date and a trustworthy source at a glance. A returning user should see a familiar place to begin, even after a long absence. Keep the illustration in one place and the rest of the page quiet. Use the same geometry in both themes.

## Foundation

| Role | Light | Dark |
| --- | --- | --- |
| Page | #FAF7F2 | #0E1528 |
| Reading surface | #FFFDF9 | #19233B |
| Text | #18233F | #FAF4E9 |
| Supporting text | #575E71 | #BBC3D6 |
| Action | #293D70 | #B8CCFF |
| Warm detail | #8B4A23 | #FFD395 |

- Put palette values in lib/core/tokens.dart. Use named surface and action roles through the theme adapter. Flutter supplies interaction semantics, keyboard focus and platform behavior. The app owns shapes, type, layout, navigation and art.
- Set Latin titles in DM Serif Display, 36 for page titles and 24 for section titles. Use Manrope for data, controls and body. Keep prayer times tabular. Retain native fallback, joining and extra line height for Arabic, Urdu, Bengali and Hindi. Reserve small labels for metadata. Allow reflow at 200%.
- Keep a 16 dp page inset, 8 dp within groups, 16 dp between controls and 24 dp between sections. Use 24 dp in reading panels, 20 dp corners on landscapes and 12 dp corners on controls. Use a hairline for boundaries. Leave plain rows unboxed. Preserve 48 dp targets.
- Use a small eight-point rosette as an identity mark. Repeat the arch silhouette in shortcut icon frames. Use the illustrated lake as a single visual anchor. Draw all dates, actions and numerical content as live text. Mirror the composition for RTL. For narrow or enlarged layouts, reserve an opaque area for live data. Decoration never describes the actual moon or time.

## Components and behavior

- Page header combines one semantic title with the profile or back action. Keep the Today date adjacent. Navigation uses labeled custom line icons, an active marker and selected semantics. Keep the same tab order at large sizes and offer two rows. Keep creation reachable without duplicating a second add button.
- The prayer panel opens the day it describes. When data is absent, promote the setup step. Report source, city and time zone. Keep countdown changes quiet for screen readers. Never present an estimate as verified.
- Shortcut tiles use a line icon and short verb or destination. Action rows put current state beside the action. A single filled primary, quiet secondary and separated destructive controls establish priority. Selection includes a check, position or text cue.
- A dialog answers one question. Use an explicit close action for read-only plans, cancel for edits, clear error recovery and a preview before sharing. Keep check-ins out of invitations. Suppress habit pressure during a pause.
- Use 200 ms ease-out feedback for selection. Skip transitions for reduced motion. Avoid perpetual animations, moving numerals and live announcements on every clock tick. Preserve scroll on refresh. Keep disabled, loading, failure and success feedback near the action.
- Validate at 320, 360 and 375 dp, with font scaling, RTL, dark mode and reduced motion. Use synthetic personal records in every capture.

## Interaction requirements

- Give each screen a clear next action. Explain unfamiliar terms where they occur. Keep explanations optional and available offline. Keep the current date and task selection when a guide closes.
- For every edit test save, cancel, system back and failed save. Preserve input on failure. Confirm discarding changes. Show success only after persistence.
- For each permission show the purpose before the prompt and provide a usable alternative after denial. Show missing, expired and unverified timetable data explicitly.
- Protect private entries from shared summaries and child views. Keep child activities finite and avoid streak penalties. Offer a silent option alongside sound and vibration.
- Check all five locales. Include Arabic and Urdu RTL, Bengali and Hindi script wrapping, 200% text, high contrast, dark mode and reduced motion. Check the final action after scrolling and verify dialog dismissal returns to the originating page.
- Keep destination names visible at large text sizes on phones. Use two rows when four labels cannot fit side by side. Preserve the selected state and the reading direction. Keep edit actions outside checkbox semantics.
- Open each new onboarding step at its beginning. Preserve the current scroll offset for ordinary updates within the same step.
- A cancelled assignment must leave the original title, completion state, version and queued changes untouched. Allow title changes without requiring a new assignee.
- Expose a nonempty semantic heading on every page including onboarding and child mode. Test names and tap sizes at overlapping scroll positions with system insets. A partially scrolled target needs a full-size measurement on the same page.

## Implementation notes

The phone shell lives in `lib/design/components.dart`. Use `AlmanacHeader` for a usual page, `DayCover` for the first-position prayer experience and `WelcomeMasthead` during language selection. Preserve the alternative layout for a reordered or hidden prayer card. `AlmanacDock` reserves the center action for creation on Today and Plan. `ChoiceRow` represents exclusive choices. `PrayerChecks` represents five independent reversible actions.

The gradient fades into the night ground above and below the illustration. The 20 dp top edge of the reading area supplies the first section’s inset. Do not add a second spacer there. Title, associated controls and first row are one group. Use `ReadingPanel` to organize related actions, `ShortcutRow` for quick access and `ArchIcon` for a single motif. The 16 dp inset on the compact shortcut leaves its 40 dp icon and label room at 320 dp. Long tool names use full-width rows.

On Today, leave 16 dp between groups and account for padding inside the controls before adding space. In the default order, place the five prayer actions immediately below the cover. Each arch samples its own column of daylight.webp, keeping the same scene with its prayer in RTL. The scenes are decorative. Show completion with a check and expose it to assistive technology.

## Review record

Checked against the design skill’s train ticket, task-entry and health dashboard examples. Initial renders revealed redundant creation controls, untranslated font boxes, excessive gaps above next steps and long setup text crossing the mosque. The revised composition uses a single header, a local font fallback chain, grouped step spacing and a dedicated setup row. The dark cover remains consistent with the light version. The source and city remain live text.

The self-review is 18/20. Requirement, focal value, glance and tap order, hierarchy, state beside action, spacing, permission timing and evidence each score 2. Motion and device-state verification each score 1 pending real-device cold starts, accessibility services and frame profiling. This is an internal checklist, not a usability study.
