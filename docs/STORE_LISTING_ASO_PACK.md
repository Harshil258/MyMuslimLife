# Google Play Store Listing, ASO & Rating Prompt Spec (P1-16 · v3 Aligned)

> **Truthfulness Audit (§8, §9.10):** Every feature claim below corresponds strictly to code implemented and tested in this build. Superseding v2 promotional copy is removed per v3 §9.10. Play Console upload & closed-track submission remain human-gated (`D1`, `D9`, `D11`, `D17`).

---

## 1. Metadata & Character-Bound Copy

- **App Title (≤30 chars):** `My Muslim Life: Prayer & Plan` *(29 chars)*
- **Short Description (≤80 chars):** `Prayer times, masjid leave-by, bedtime from Fajr, offline Qur'an & calm planner` *(80 chars)*
- **Category:** Lifestyle (or Productivity) · **Content Rating:** Everyone / PEGI 3 (Child Mode never requests or renders ads and has zero external links).
- **Privacy Policy & In-App Privacy Link:** Reachable in ≤2 taps (`Any Tab -> Settings -> Help and privacy`); aligned with [PLAY_DATA_SAFETY_DRAFT.md](PLAY_DATA_SAFETY_DRAFT.md).

---

## 2. Full Description (Truthful, Benefit-Led, Long-Tail ASO)

My Muslim Life combines accurate offline prayer tools, a calm Muslim daily planner, and verified Adhkar & Qur'an reading — without guilt streaks, noisy clutter, or interrupting your worship.

**Core Worship & Practical Rhythm (Free Forever)**
- **Offline Prayer Times & Method Selection:** Local astronomical timetable estimation with major calculation standards (MWL, ISNA, Egypt, Umm al-Qura, Karachi) and Shafi/Hanafi Asr options, plus manual timetable import.
- **Your Masjid & Leave-By Time:** Keep your local congregation (Jamaat) and multiple Friday Jumu'ah times clearly separate from calculated starts, with commute + prep reminders telling you exactly when to leave home.
- **Adhan Reliability Centre:** Transparent alarm, channel, notification, and battery-optimization health checks on your device with persistent delivery history.
- **Bedtime Backwards from Fajr:** Plans tonight's wind-down and sleep backwards from tomorrow's Fajr + wakeup goal (with weekend +1h option).
- **Offline Qur'an, Hisn al-Muslim Adhkar & Hifz:** Uthmani/IndoPak script view, sourced translations, trilingual Dua Finder (`EN`/`Urdu`/`Roman`/`Hindi`), personal Dua folders, saved Tasbih sessions, and 1-tap `Continue Qur'an`.
- **Guilt-Free Consistency:** "Never miss twice" gentle recovery (`Start Again` after a pause — no punishment streak resets), Travel/Rest/Recovery modes, and Excused days without public shame.
- **Prayer-Aware Daily Planner & Focus:** Agenda anchored to prayers with conflict detection, confirm-only rescheduling, and prayer-window aware Focus timer.
- **Homescreen & Lockscreen Widgets:** Next prayer, live countdown, Morning/Evening Adhkar, and `Continue Qur'an` shortcuts plus notification actions (`Mark done` / `Postpone 10m`).

**Monetisation Transparency & Respect for Worship (§9)**
- All prayer, Qibla, Qur'an, Adhkar, Tasbih, Fasting/Ramadan, and Zakat basics stay **free forever**.
- Planned releases include light banner/native ads **strictly outside worship** (never on Prayer, Qur'an, Adhkar, Qibla, Tasbih, Ramadan Suhoor/Iftar windows, or Child Mode).
- **Optional Premium** removes all ads cleanly: ₹39/week, ₹59/month, ₹159/year, or ₹259 Founding Lifetime — plus a **4-day no-card trial** and an optional **24h rewarded-ad pass** (capped cleanly).

---

## 3. Target Long-Tail Keywords (No Stuffing)

| Intent Cluster | Target Phrases (woven naturally into metadata & subtitles) |
|---|---|
| Prayer & Masjid | `masjid jamaat leave by reminder`, `offline prayer time alarm reliability`, `prayer window daily planner` |
| Habits & Sleep | `wake up for fajr bedtime calculator`, `shame free muslim habit tracker`, `period paused worship tracker` |
| Qur'an & Dua | `offline quran uthmani indopak`, `hisn al muslim trilingual dua finder`, `discreet tasbih saved sessions` |

---

## 4. Launch Screenshot Sequence (5 Core Visuals)

Existing visual baselines live in `docs/screenshots/` (`S01`–`S08` across EN/AR/HI/UR/BN):
1. **Next Prayer + Masjid Leave-by Card** — Shows separated Calculated Start vs `Your masjid` Jamaat & `"Leave home by HH:mm"`.
2. **Excused / Pause & Calm Start Again** — Shows 7-day neutral rhythm strip with zero broken streaks and calm `Start Again`.
3. **Bedtime Backwards from Fajr** — Shows Tomorrow Fajr -> wake buffer -> recommended sleep & honest `"Alarm check"` status.
4. **Offline Qur'an & Trilingual Adhkar Finder** — Shows Uthmani text + sourced English/Urdu meaning and 1-tap `Continue Qur'an`.
5. **Worship Focus & Privacy Shield** — Shows encrypted on-device storage, Child Mode lock, and transparent ads-outside-worship commitment (worship routes stay clean).

---

## 5. Rating Prompt Timing Policy (`lib/core/rating_gate.dart`)

- Implemented in `shouldShowRatingPrompt(state, nowUtc, justSucceeded: true, hadErrorInSession: false)`.
- **Guarantees:**
  - Never shown on cold launch, first day, child mode, paused/excused state, or after any session error.
  - Requires real win milestone (`prayerDaysPresent >= 3` or saved `My Masjid`) AND 90-day cooldown between prompts.
  - Respects permanent opt-out (`ratingOptOut`).
- **Closed Test Track Readiness Gate:** Requires physical device verification (`D9`) + Google Play Merchant/developer registration (`D1`, `D17`) + git sync (`D11`) before uploading internal/closed-test AAB.
