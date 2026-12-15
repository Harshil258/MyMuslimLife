# My Muslim Life UI

Apply these rules to every route, onboarding step, modal and new control.

- Use the shared Material theme and Home helpers. Use cool mist #F5F9FB for the canvas, white cards, ink #10293A for text, and deep cyan #006B84 for actions. Dark screens use #091C27, #142C39 and #87E2F4. Use gold for light in illustrations and dial markers. Convey state through labels or icons as well as color.
- Use Manrope for reading and controls. Page titles are 31 px, section titles 22 px, both weight 800. Use 14–16 px for body copy. Reserve Editorial for prominent dial readouts and calendar numbers. Allow titles to wrap and controls to reflow at 200% text size.
- Keep 20 px page margins, 12 px vertical gaps and 8 px between actions. Use 22 px panel corners, 16 px field corners, 28 px illustrated hero corners and pill-shaped primary actions. Group related rows in a single surface. Use shadows only to separate layers.
- Use outlined Material icons, rounded directional arrows and tinted icon wells for list actions. Keep each touch target at least 48 logical pixels. Label navigation and provide tooltips for icon-only controls. Mirror directional layout for Arabic and Urdu.
- Use the illustrated horizon for welcome and prayer context. Keep time, location and source legible over the dark side. Show missing data explicitly. Never infer prayer data from decoration.
- Enter content over 300 ms with ease-out, a 14 px rise and a fade from 65%. Animate once per route or onboarding step. Timers and data refreshes must preserve position. Skip entrances for reduced motion. Use native press feedback and platform back gestures.
- Verify cold start, empty and populated views, keyboard, back navigation, large text, RTL, dark mode and reduced motion. Inspect protected screens with synthetic records only. Keep personal data out of captures.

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
