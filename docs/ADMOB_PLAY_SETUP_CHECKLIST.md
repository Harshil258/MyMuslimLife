# AdMob & Google Play Merchant Setup Checklist (`P1-22` · `⛔ D17` Human-Gated)

> **Status:** Code layer for entitlements (`lib/core/entitlement.dart`), zero-in-worship ad guardrails (`lib/core/ads_guard.dart`), and v3 paywall UI (`/account/plus`) is implemented and tested locally. Live SDK keys, Play merchant payout setup, and test purchases require Harshil's personal Google Play & AdMob accounts (**Decision `D17`**).

---

## 1. Google Play Developer & Merchant Account (`D1`, `D17`)
1. Pay \$25 one-time Google Play Console registration fee and complete identity/DUNS verification.
2. Create **Google Payments Merchant Profile** (India INR settlement account, PAN, GST/tax info).
3. Enroll in **Play 15% service fee tier** (up to \$1M USD/yr reduced fee program inside Play Console).
4. Submit App Content forms:
   - Target audience (select Adults / General + declare Child Mode protection — Child Mode makes zero ad calls).
   - Data safety form matching [PLAY_DATA_SAFETY_DRAFT.md](PLAY_DATA_SAFETY_DRAFT.md).
   - Ads declaration: **Yes, contains ads** (banner/native outside worship + opt-in rewarded).

## 2. Play Billing Product Catalog & Pricing Templates (`§9.2`, `D15`, `D16`)
Create these exact SKU IDs matching `lib/core/entitlement.dart` (`PlanSku`):
- `premium_weekly_39` — **₹39 / week** (configure as **prepaid non-renewing pass** where supported per `D15`, with India + PPP-tiered country pricing template).
- `premium_monthly_59` — **₹59 / month** (base plan, auto-renewing).
- `premium_yearly_159` — **₹159 / year** (base plan, auto-renewing, `~₹13.25/mo`).
- `premium_lifetime_259` — **₹259 one-time in-app product** (non-consumable Founding Lifetime per `D16`).

## 3. Google AdMob & UMP Consent Setup (`§9.4`, `§9.5`, `D18`)
1. Register Android App in AdMob and verify PIN + payout method + tax forms.
2. Create ad units (**NO interstitial unit created or linked at launch** per `D18`):
   - Utility Banner (`ALLOW_NON_WORSHIP_ONLY`)
   - Utility Native
   - Optional Rewarded (`24h` ad-free pass)
3. Enable **AdMob Blocking Controls** for sensitive categories (`blockedAdMobCategories` in `lib/core/ads_guard.dart`):
   - Gambling & Betting, Alcohol, Dating & Adult, High-interest Loans / Riba, Astrology & Occult, Political.
4. Configure UMP EEA/UK GDPR consent form in AdMob Privacy & Messaging (`NON_PERSONALIZED` fallback when declined).
5. Replace test ad unit IDs ONLY at release packaging and verify **test ad load on non-worship `/tools`** + **test Purchase in Play Internal Testing track** on physical Android (`D9`).
