# MyMuslimLife — Refined Product Plan

Positioning: calm, private, offline, India-aware Muslim daily companion.
No ads in worship, no account wall, location on device. Basics free forever.

## Daily loop (normal days)
Open <2s: next prayer + countdown, Hijri date, habit panel (5 prayer
dots, ring, shame-free streak with grace, days-present frequency).
Morning/evening adhkar, daily card (ayah/dua/name — needs sourced,
licensed content + scholar review before shipping), tasbih, 1-line
gratitude journal after Isha, widgets + notification "Prayed" action.
Max ~6 notifications/day; never guilt mechanics, excused/pause modes.

## Habit funnel (2026-12-24 mindset research, shipped)
One-behaviour promise: help not missing Salah/Qur'an, without ads,
shame, spam or tracking. Onboarding is at most 4 questions — language,
goal/struggle (Fajr/Qur'an/focus/tasbih/Ramadan; age safety gate on the
same screen), location + Asr method, notification preference — then a
first win in <60s (mark a prayer / set the first Fajr reminder) before
any account or premium surface. Permission is asked in context.
Home is dynamic by struggle + time-of-day phase (pre-Fajr, morning,
workday, evening, night, Friday Jumu'ah, Ramadan) and by habit level
(beginner/regular/advanced adjusts dose/density, never access).
Weekly mercy-framed reflection (prayers/35, Fajr/7, days present) and
a send-to-one-person share/invite card using the user's own numbers.
Premium stays a quiet secondary shell: habit first, scripture/prayer
basics free forever, no paywall before the habit exists.
Personalization: per-prayer masjid offsets (±30 min), Asr method,
tone (calm/steady/silent), large-text choices, excused/period mode
(pauses prayer alerts + rescue, streak preserved, no shame), offline
on-device record, low-end Android first.

## Notification taxonomy (hard caps, enforced in core/habit.dart)
Prayer-class (exempt from cap and quiet hours, user-enabled only):
adhan at prayer time, optional pre-prayer nudge (default Fajr −10),
Ramadan sehri (Suhoor−30 / Fajr−30) and iftar (Iftar−15 / Maghrib−15).
Everything else shares one budget: **≤2/day and ≤7/week**, none inside
a prayer window (adhan..adhan+15) except the prayer alert itself, none
inside quiet hours. Kinds: post-prayer adhkar bundle (Fajr+20),
morning adhkar (Fajr+45, opt-in separate), evening adhkar bundle
(Maghrib+20), daily Qur'an micro-dose (anchor prayer+30), Jumu'ah
bundle (Friday morning, replaces that day's Qur'an ping), bedtime
Fajr-prep (only for Fajr strugglers or repeated missed Fajr, after
Isha+30), gentle streak rescue (max 1/day, only after a partial
yesterday, never when excused, first dropped under cap pressure).
Ramadan replaces adhkar/Qur'an/rescue pings with sehri/iftar rather
than adding. Allocation is fair rounds (~1 habit ping/day, the
struggle-chosen kind wins) and the settings screen shows the cap as a
feature. Existing users get no plan until they opt in. User-created
task reminders are appointments, outside the habit budget. Streaks use
automatic grace (2 forgiven days) — never sold back, no red X.

## Religious calendar engine
Tabular Hijri estimate (always labelled, ±1-2 moon sighting, user offset):
Islamic New Year, Ashura, Mawlid, Isra/Miraj, Shab-e-Barat, Ramadan,
Eid al-Fitr, Arafah, Eid al-Adha + Jumu'ah Fridays, white days 13-15,
Mon/Thu sunnah fasts. Ramadan Mode: countdown, sehri/iftar, taraweeh,
last-10 nights, zakat/fitrana, Eid cards. Seasonal re-skin emerald/
cream/gold. Tradition-varying observances: respectful wording, opt-in.

## Retention (ethical addiction)
Streaks with repair/grace, rings, 99 Names 99-day series, shareable
sadaqah cards (WhatsApp-ready), family circle accountability, themes/
supporter identity, weekly review. No red X, no global prayer ranking.

## Revenue (never paywall prayer/adhan/qibla/Quran basics)
Free: prayer, adhan, qibla, Quran basics, adhkar, tasbih, tracker,
Jumu'ah, Ramadan sehri/iftar, widgets.
Premium: analytics/heatmaps, hifz/khatmah planner, journal export,
family/kids, all themes/voices/offline packs, premium share cards.
India: ₹149/mo, ₹999/yr hero, Family ₹1,799/yr, Ramadan Pass ₹299/45d,
Lifetime Founding ₹2,999. Global: $4.99/mo, $29.99/yr, Family $49.99,
Ramadan $9.99, Lifetime $79.99. 7-day trial annual only. Supporter
tips; free Premium for student/hardship. Verify store prices live
before launch; Play billing + accounts are user-side setup.

## Metrics
D1/D7/D30 retention, prayers marked/day, adhkar completion, widget
installs, notification opt-in, trial→paid, Ramadan Pass conversion,
refund rate, 1-star themes (adhan reliability, date accuracy).

## Build order
1. Habit loop + special days + Jumu'ah (shipped in code).
2. Prayer timetable onboarding/on-device calculation (biggest gap).
3. Sourced daily content set + share cards.
4. Widgets/notification actions (native).
5. Play billing + Premium entitlement; family sync backend decision.
