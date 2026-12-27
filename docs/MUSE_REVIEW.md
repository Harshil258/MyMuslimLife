# My Muslim Life | Research decisions

This implementation review covers the 26 December 2026 Muse report, sections 1–20 and the evidence appendices. The social observations and market figures below come from the supplied research. No independent platform survey was performed. The reference build is 86524be. The design reference is Harshil258/ui-ux-design-coding-skill at f6dd9d8.

## Who the first screen serves

Optimize for someone opening a phone with one hand, unsure of the next prayer or returning after time away. Within one glance they should be able to identify the relevant day and time or understand why there is no time. Within one tap they should reach the timetable. A student checking between lectures, a parent using a shared phone and an older user reading large type all benefit from that choice.

The report calls this the largest underserved group. Its evidence supports an important use case but cannot establish relative market size. Older surveys use different populations, practices and periods. A gap between fasting and daily prayer does not identify the same individuals or explain their motivation. A small, self-selected survey about concentration suggests testing learning alongside reminders. It cannot justify pushing more reminders.

## What the evidence changes

| Evidence | Product decision | How to challenge it |
| --- | --- | --- |
| §§1–3, 11, 13. South and Southeast Asia account for a large share of users. Country averages conceal differences within cities and families. | Test India and diaspora paths first. Keep manual city and method choices. Bundle script support. Avoid inferring a school of thought from language. | Recruit native Urdu, Roman Urdu, Hindi and English readers, including low-end device owners. Compare time to select language and find a local source. Roman Urdu is still missing. |
| §§4–6, 8, 16. Fajr difficulties start the night before. Work, travel, school and interruptions shape the rest of the day. | Work backwards from the reviewed Fajr instant. Separate wind-down, bedtime and dawn, retaining the civil date across midnight. Keep the calculation optional and independent of alarms. | Test after Isha, after midnight, a missed bedtime, DST changes, travel and timetable gaps. Ask whether people believe an alarm was created. |
| §§7, 10 and Apps. A–C. Complaints cluster around ads, wrong times, reliability, fees and loss of trust. | Show the source and channel state at the decision. No ads, account requirement, analytics or purchases added. Distinguish planned reminders from observed delivery. | Compare two local timetables with documented method and offsets. Run Android tests with blocked channels, notification permission denied, reboot, power saver and force stop. |
| §§5, 9, 19. Ramadan, Friday and other observances have different authority and tradition requirements. | Keep estimated dates distinct from prayer and meal times. Do not derive observance from the decorative moon. Remove shortcuts that imply a reading library where there is only a journal. | Review calculation sources, labels, local calendar differences and Ramadan boundary cases with qualified reviewers before release. |
| §§6, 11, 16. Shame, shared phones, disability and breaks in routine. | Remove the score and fire icon. Make weekly history a deliberate reveal, omit personal statistics from invitations, respect pause and allow reversal. | Test with shared-device users and TalkBack. Check what a second person can infer from Today, exports, notifications and the app switcher. Check-ins on an unlocked device remain visible. |
| §§12, 17. Pricing is inferred from comparable products. | Keep the free core usable. Do not implement billing from an unvalidated price. ₹999 annual and ₹299 seasonal are research hypotheses. | At 50,000 installs, 1% conversion, ₹850 per payer and a 15% fee, proceeds are ₹361,250 before other costs. Halving conversion halves this figure. Include refunds, taxes, licensing, support and retention before setting a price. |

The appendix lists 300 Instagram rows and 441 comments across 11 posts. One post supplied only 14 of 326 comments. The Facebook sample includes 100 summaries and 26 open-group posts, without private groups or comment text. There were zero directly examined Reddit posts. Review snippets, vendor comparisons and creator funnels can surface failure modes. They cannot estimate prevalence, willingness to pay or comparative reliability. The stream-level workbooks referenced in the report were not part of the upload. Treat the 500/625 scores as analyst prioritization.

## All 30 opportunities, grouped by dependency

| Report IDs | Existing base and first changes | Remaining requirement |
| --- | --- | --- |
| 1–3 | Reviewed timetable import, offsets, Qibla tools and reference lookup already exist. Added dated navigation, source removal invalidation and checks for every planned Android channel plus the default. | Approved regional sources, audited prayer calculation and adjustment metadata, sensor accuracy and actual alarm delivery on devices. No approved timetable ships here. |
| 4–6 | Language and reading layout provide a foundation. | License Quran, translations, recitation, adhkar and dua texts. Require named provenance, native review, an offline index, resume and correction handling. No devotional text generated. |
| 7–8 | Private prayer check-ins, gentler weekly reflection and Fajr planning. | Test recovery after interruption and validate duration choices. Existing separately configured cues retain their previous schedule. |
| 9–11 | Calendar, Ramadan and private clock already exist. | Local source sign-off, independent sehri/iftar checks, Shawwal transition and a privacy choice before exposing any prayer on a widget. |
| 12–13 | Existing quiet hours, channel modes and Tasbih. Fixed duplicate accessible activation on the counter. | Verify vibration and lock-screen privacy on hardware. Separate requested cues from automatic nudges before testing a three-per-week limit. Current non-prayer habit cap stays at two daily and seven weekly. |
| 14–17 | Zakat, Friday planning, revision and flexible reading are separate user tasks. | Validate rules by asset type, mosque times, content rights and revision workflows. Keep financial collection outside the app. |
| 18–21 | Local household and journal flows exist. Updated search, discard and pause behavior. | Co-design beginner learning, a private restart experience and accessible guardian flows. Do not infer health status. Require human review for doctrinal guidance. |
| 22–27 | Courses, audio, pilgrimage, mosque and halal directories and recitation correction require ongoing operations. | Prove offline storage, rights, partner verification, correction turnaround and microphone privacy before expansion. |
| 28–30 | No experimental AI rulings, open communities or enforcement added. | Require governance, moderation, safeguarding, explicit opt-in, immediate exit and stopping criteria. |

## Design decisions and proof

The skill’s train-ticket example promotes the departure fact and platform. The health dashboard keeps the date near the primary value. The task-entry example removes competing controls before adding detail. The background study separates visual atmosphere from data. These principles led to the following changes.

- **Today** combines calendar context and next prayer in one illustrated cover. The bottom region separates the answer from actions. If the prayer card moves or is hidden, its custom order wins. The art loads locally and has a solid fallback.
- **Actions** use one creation control in the normal phone dock. Secondary destinations share a quiet ground. Related controls sit 8 dp apart, sections 24 dp apart. Long translations use wrapping and a separate reading area at enlarged scale.
- **Reminders** expose the failure first. A blocked channel leads to Android settings, missing requested alarm access leads to the system permission, and the ordinary healthy path offers a test. A posted test cannot establish future delivery.
- **Privacy** removes score sharing and repetitive announcements. The app keeps the existing local data model. The journal stays a separate destination.

For the next validation round (§§18–20), observe people finding tomorrow’s source after Isha, returning after a pause, explaining the missed-alert state and changing a language without help. Record anonymous task outcomes with consent. Separate attempted, scheduled, posted and observed alerts. Track elapsed time and errors by Android version and manufacturer. No new telemetry is needed for moderated tests. Require an independent religious accuracy audit and OEM delivery tests before any launch claim.

## Verification on the development host

Flutter 3.50.3 ran 117 passing tests. Dart analysis reported no issues. The accessibility suite measured 1,341 viewport positions across English, Arabic, Urdu, Bengali and Hindi. These are repeated measurements of scrolling and layout, not a count of screens or people. The five new scenarios exercise London’s spring DST transition, a missing source, an Android channel override, private pause with a redacted invitation and reversible prayer check-ins. Android platform calls are simulated in widget tests. Actual Android delivery, device fonts and native-speaker review are outstanding.
