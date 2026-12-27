# Google Play Data Safety & Privacy Declaration Draft (P0-09, v3)

> **Status:** Draft generated from manifest, Gradle, and Dart source inspection on 2026-12-27, aligned with **Build Prompt v3 (§9.5, §9.10)**. **Flagged for Harshil review before Play Console submission** (not legal advice).
> **Two-stage truth rule:**
> 1. **Current local preview build**: contains **zero AdMob SDKs, zero Firebase SDKs, and zero `INTERNET` permission** in `AndroidManifest.xml`.
> 2. **Target launch build (after `P1-20` AdMob + `P1-19` optional Firebase Spark)**: adds Google AdMob (banner/native + rewarded outside worship only), UMP EEA/UK consent, and optional Firebase Spark (FCM / Crashlytics / Remote Config / Analytics with consent). **Play Data Safety MUST match the exact SDKs compiled into the uploaded AAB.**

---

## 1. Verified Current Build Permissions & SDKs

### `android/app/src/main/AndroidManifest.xml`
- `POST_NOTIFICATIONS`: local reminders and prayer adhan alerts.
- `VIBRATE`: vibrate notification channel (`channel = 1`).
- `SCHEDULE_EXACT_ALARM`: optional user-enabled exact prayer/wakeup alerts via `AlarmManager.setExactAndAllowWhileIdle` (falls back to inexact `setAndAllowWhileIdle`).
- `RECEIVE_BOOT_COMPLETED`: reschedules local prayer/reminder alarms in `Wake` BroadcastReceiver on reboot, time change, timezone change, or app update.
- `ACCESS_COARSE_LOCATION` (`android.hardware.location`, `required="false"`): optional one-shot coarse network lookup (`LocationManager.NETWORK_PROVIDER`) triggered only when the user taps **"Find a nearby city once"** (`l.nearby`) and confirms disclosure. Coordinates map to the nearest preset city in memory and **never persist or leave the device**.
- **Not currently declared in `AndroidManifest.xml`**: `INTERNET`, `ACCESS_FINE_LOCATION`, `READ_CONTACTS`, `CAMERA`, `RECORD_AUDIO`, `AD_ID`.
- **`android:allowBackup="false"`**: disables unencrypted Android Auto Backup extraction.

### SDKs & Storage (`pubspec.yaml` & `MainActivity.kt`)
- **Storage**: On-device SQLite (`drift` / `sqlite3_flutter_libs`) encrypted via AES-GCM backed by Android KeyStore (`Vault` + `MainActivity.kt` `seal`/`open`).
- **Cloud / Ads currently compiled**: `LocalNoopCloudBridge` only (`cloudPersonalize = false`); AdMob / Play Billing / Firebase SDKs are **not yet linked** (scheduled in `P1-20` / `P1-21` / `P1-19`).

---

## 2. Draft Answers for Google Play Data Safety Form

### A. Current Local Preview Build (no AdMob / no Firebase linked)
| Play Console Question | Draft Answer | Code Evidence |
|---|---|---|
| Collect or share required user data types? | **No** | Zero `INTERNET` permission in `AndroidManifest.xml`; `LocalNoopCloudBridge`; `cloudPersonalize = false`. Journal, prayer check-ins, excused dates, dua list stay encrypted on-device. |
| Data deletion available? | **Yes (in-app immediate erasure)** | Settings -> `Erase all local data?` (`Life.reset()`), Learning Insights -> `Reset personalization data`, and lock/boot recovery (`eraseLocalStore()`). |
| Contains ads? | **Set YES before P1-20 release; NO in local-only preview** | Remove superseded promotional v2 claims immediately per v3 §9.10. |

### B. Target Release Build Update (Required when `P1-20` AdMob + UMP + optional `P1-19` Firebase ship)
Before uploading an AAB that includes `google_mobile_ads` / Play Billing / Firebase SDKs, update Play Data Safety to declare:
- **Contains ads**: **Yes** (banner/native outside worship + opt-in rewarded; child mode zero ad calls; any Premium removes ads).
- **Device or other IDs**: Collected / shared by Google Mobile Ads SDK (and Firebase Installations / FCM if `P1-19` enabled) for advertising (non-personalised when UMP consent declined) & push delivery.
- **App interactions / Diagnostics / Purchase history**: Play Billing purchase tokens & optional Crashlytics/Analytics (never includes journal, prayer log, excused dates, personal duas, or GPS).
- **Never collected or shared**: Excused/cycle mode, private journal, prayer check-in history, personal dua list, GPS coordinates (§7.11 allowlist).

---

## 3. In-App Privacy Page (Reachable in ≤2 Taps)
Path: Any main tab -> Settings icon (1 tap) -> `Help and privacy` (1 tap).
Plain-language disclosures verified in UI:
1. Encrypted on-device SQLite + Android KeyStore storage; no account required.
2. No data sales; prayer, Qur'an, and worship basics stay free forever without ads inside worship.
3. No ad or cloud server SDK active in current local preview; planned release uses light ads outside worship unless removed via Premium or rewarded day.
4. Approximate city lookup stays on-device and never saves raw coordinates.
