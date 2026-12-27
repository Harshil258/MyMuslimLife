# $0/Month Personalized Notification & AI Funnel Architecture

**Last verified:** 2026-12-27 · **Cost:** **$0/month forever** (no credit card required).

## 1. Why Firebase Spark Wins Over OneSignal (2026 Quotas)

| Service | Free Limit (Verified Dec 2026) | Verdict for Global App |
|---|---|---|
| **OneSignal Free** | **< 1,000 mobile MAU** — pushes **pause** past 1,000 MAU | Too small for global scale |
| **Firebase Cloud Messaging (FCM)** | **Unlimited** mobile push free forever | **Use this** |
| **Google Analytics for Firebase** | **Free** unlimited events & user properties | **Use this** |
| **Firebase Remote Config** | **100,000 fetch requests / day** free (+ A/B & Personalization) | **Use this** |
| **Cloud Firestore (Spark)** | **50K reads / 20K writes / 20K deletes per day**, 1 GiB storage, 10 GiB/mo egress | **Use this** (compact funnel docs!) |
| **Cloud Functions** | Requires Blaze plan | **Skip!** Run decisioning on-device + scheduled local/GitHub Actions AI script calling FCM HTTP v1 API |

## 2. Privacy-First Boundary (Avoiding the Muslim Pro Backlash)

What **never** leaves the user's device:
- Private journal text & notes
- Raw prayer check-in logs
- Excused / cycle / health reasons
- Exact GPS coordinates or street address
- Email / phone / name (no account required!)

What syncs **ONLY if the user explicitly opts in** (`cloudPersonalize == true`) to `user_funnels/{anonId}`:
```json
{
  "optIn": true,
  "anonId": "uuid-v4",
  "schemaVersion": 1,
  "lang": "en",
  "timezone": "Asia/Kolkata",
  "funnelStage": "building",
  "preferredHour": 8,
  "activeDays7": 4,
  "ayahsReadTotal": 12,
  "weeklyPushesSent": 1,
  "consecutiveIgnores": 0,
  "pausedOrExcused": false,
  "topicAffinity": {
    "quranAyah": 2.8,
    "adhkarMorning": 1.6,
    "jumuahKahf": 1.8
  },
  "mutedTopics": [],
  "updatedAtMs": 1798315000000
}
```

## 3. Complete Per-User Notification Funnel

Implemented in [engagement.dart](file:///Users/harshilvekariya/Downloads/MyMuslimLife/lib/core/engagement.dart):

`scheduled → delivered → opened → reactedSaved / reactedShared → completed`  
Negative signals: `dismissed` · `ignored` · `snoozed` · `mutedTopic`

- **Positive reinforcement**: `opened` (+0.35), `reactedSaved` (+0.6), `reactedShared` (+0.7), `completed` (+0.9) boost both that topic's affinity and the user's `preferredHour` histogram (`hours[0..23]`).
- **Anti-spam guardrails**:
  - Max **3 app-initiated learning nudges / week** (prayer alerts are separate and user-configured).
  - Automatic backoff after **3 consecutive ignores** (`consecutiveIgnores >= 3`).
  - Zero nudges during **quiet hours**, **prayer windows**, **paused mode**, or **excused mode**.
  - Respects every user-muted topic immediately.

## 4. Antigravity AI Decision Loop (Zero Server Cost)

Once you create a free Firebase Spark project and grant Antigravity access:
1. Add `google-services.json` to `android/app/` (keep out of public repos if desired).
2. Deploy [firestore.rules](file:///Users/harshilvekariya/Downloads/MyMuslimLife/docs/firestore.rules).
3. Implement `FirebaseCloudBridge` extending `NotificationCloudBridge` from `lib/core/engagement.dart` to upsert `user_funnels/{anonId}` when `cloudPersonalize == true` (at most once/day or on significant change to stay well inside 20K writes/day!).
4. Run [ai_notification_planner.py](file:///Users/harshilvekariya/Downloads/MyMuslimLife/tool/ai_notification_planner.py) on a free schedule (e.g. GitHub Actions cron or local Antigravity `/schedule`):
   - Reads active opt-in `user_funnels` docs.
   - Scores each user's next best topic, best hour, copy tone (gentle comeback vs daily momentum), and deep link.
   - Dispatches personalized messages via **FCM HTTP v1 API** using the project service account.
   - Writes `lastPushMs` + increments `weeklyPushesSent` so caps stay airtight.

## 5. Free Capacity Math (Firestore Spark)

With **1 snapshot write per active opt-in user per day**, 20,000 free writes/day supports **20,000 daily active opt-in users** at **$0/month**. Combined with on-device bandit ranking (which works for 100% of users offline at zero cost), the app scales comfortably before ever needing a paid plan.
