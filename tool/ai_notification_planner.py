#!/usr/bin/env python3
"""Zero-dependency AI-ready notification decision planner for My Muslim Life.

Reads pseudonymous `user_funnels` JSON records (exported from Firebase Firestore
Spark) and outputs safe, capped, personalized FCM HTTP v1 message payloads.

Usage:
  python3 tool/ai_notification_planner.py sample_funnels.json
  python3 tool/ai_notification_planner.py --self-test
"""

import json
import sys
from typing import Any, Dict, List

MAX_WEEKLY_NUDGES = 3
MAX_CONSECUTIVE_IGNORES = 3

COPY = {
    "quranAyah": (
        "Your 1-minute Ayah is ready",
        "Open today's verified reflection offline.",
        "/tools/quran",
    ),
    "adhkarMorning": (
        "Morning remembrance",
        "A quiet minute from Hisn al-Muslim.",
        "/tools/adhkar/27",
    ),
    "adhkarEvening": (
        "Evening remembrance",
        "Wind down with evening Adhkar offline.",
        "/tools/adhkar/27",
    ),
    "jumuahKahf": (
        "Jumu'ah · Surah Al-Kahf",
        "Continue your Friday reading offline whenever ready.",
        "/tools/quran/18",
    ),
    "hifzReview": (
        "Quick Hifz revision",
        "Review your Sabaq/Sabqi block before new lines.",
        "/tools/hifz",
    ),
    "ramadanKhatm": (
        "Ramadan reading check-in",
        "Continue your flexible 30-Juz tracker at your pace.",
        "/tools/ramadan",
    ),
    "fajrPrep": (
        "Plan tomorrow's rest",
        "Check bedtime backwards from Fajr.",
        "/tools/prayer",
    ),
    "tasbihMoment": (
        "A calm minute of dhikr",
        "Open your private Tasbih counter offline.",
        "/tools/tasbih",
    ),
}


def decide_for_user(doc: Dict[str, Any]) -> Dict[str, Any]:
    anon_id = doc.get("anonId", "unknown")
    if not doc.get("optIn", False):
        return {"anonId": anon_id, "shouldSend": False, "reason": "not_opted_in"}
    if doc.get("pausedOrExcused", False):
        return {"anonId": anon_id, "shouldSend": False, "reason": "paused_or_excused"}
    if doc.get("weeklyPushesSent", 0) >= MAX_WEEKLY_NUDGES:
        return {"anonId": anon_id, "shouldSend": False, "reason": "weekly_cap_reached"}
    if doc.get("consecutiveIgnores", 0) >= MAX_CONSECUTIVE_IGNORES:
        return {"anonId": anon_id, "shouldSend": False, "reason": "fatigue_guard_active"}

    muted = set(doc.get("mutedTopics", []))
    affinity: Dict[str, float] = doc.get("topicAffinity", {})
    candidates = [t for t in COPY.keys() if t not in muted]
    if not candidates:
        return {"anonId": anon_id, "shouldSend": False, "reason": "all_topics_muted"}

    best = max(candidates, key=lambda t: float(affinity.get(t, 1.0)))
    title, body, deep_link = COPY[best]
    stage = doc.get("funnelStage", "building")
    if best == "quranAyah" and stage in ("slipping", "returningAfterPause"):
        title = "One calm verse when you are ready"

    return {
        "anonId": anon_id,
        "shouldSend": True,
        "topic": best,
        "sendHourLocal": int(doc.get("preferredHour", 8)),
        "timezone": doc.get("timezone", "UTC"),
        "stage": stage,
        "fcmPayload": {
            "notification": {"title": title, "body": body},
            "data": {"deepLink": deep_link, "topic": best},
        },
    }


def self_test() -> None:
    samples: List[Dict[str, Any]] = [
        {
            "optIn": True,
            "anonId": "u1",
            "funnelStage": "building",
            "preferredHour": 7,
            "timezone": "Asia/Kolkata",
            "weeklyPushesSent": 1,
            "consecutiveIgnores": 0,
            "pausedOrExcused": False,
            "topicAffinity": {"quranAyah": 2.9, "adhkarMorning": 1.4},
            "mutedTopics": [],
        },
        {
            "optIn": True,
            "anonId": "u2",
            "funnelStage": "slipping",
            "weeklyPushesSent": 1,
            "consecutiveIgnores": 3,
            "pausedOrExcused": False,
            "topicAffinity": {"quranAyah": 2.0},
            "mutedTopics": [],
        },
        {
            "optIn": True,
            "anonId": "u3",
            "funnelStage": "pausedOrExcused",
            "weeklyPushesSent": 0,
            "consecutiveIgnores": 0,
            "pausedOrExcused": True,
            "topicAffinity": {"quranAyah": 3.0},
            "mutedTopics": [],
        },
    ]
    out = [decide_for_user(s) for s in samples]
    assert out[0]["shouldSend"] is True and out[0]["topic"] == "quranAyah"
    assert out[1]["shouldSend"] is False and out[1]["reason"] == "fatigue_guard_active"
    assert out[2]["shouldSend"] is False and out[2]["reason"] == "paused_or_excused"
    print(json.dumps(out, indent=2))


if __name__ == "__main__":
    if len(sys.argv) == 2 and sys.argv[1] == "--self-test":
        self_test()
    elif len(sys.argv) == 2:
        docs = json.load(open(sys.argv[1], encoding="utf-8"))
        print(json.dumps([decide_for_user(d) for d in docs], indent=2))
    else:
        print("Usage: ai_notification_planner.py <funnels.json | --self-test>")
        sys.exit(1)
