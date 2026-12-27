# Prayer Accuracy Audit Report (P0-04)
Generated: 2026-12-26T20:53:44.796413Z
Official external reference comparison status: BLOCKED pending Harshil D2 (official reference timetables / scholar reviewer).
This harness verifies internal astronomical invariants, DST continuity, Standard vs Hanafi deltas, and high-latitude gap behavior across launch cities for 2027.

| City | Method | Missing Days (2027) | Winter Fajr/Maghrib (Jan 15) | Summer Fajr/Maghrib (Jun 21) | Hanafi-Std Asr Delta (Jun 21) |
|---|---|---:|---|---|---|
| Ahmedabad | karachi | 0 | 06:04 / 18:15 | 04:28 / 19:28 | +82m |
| Delhi | karachi | 0 | 05:52 / 17:45 | 03:49 / 19:22 | +78m |
| Dhaka | karachi | 0 | 05:23 / 17:32 | 03:44 / 18:48 | +82m |
| Karachi | karachi | 0 | 05:58 / 18:04 | 04:14 / 19:24 | +81m |
| Riyadh | makkah | 0 | 05:17 / 17:25 | 03:33 / 18:45 | +81m |
| London | mwl | 59 | 05:59 / 16:19 | NULL / NULL | N/A (twilight undefined) |
| Berlin | mwl | 69 | 06:07 / 16:21 | NULL / NULL | N/A (twilight undefined) |
| Toronto | isna | 0 | 06:23 / 17:05 | 03:45 / 21:03 | +74m |
| Jakarta | kemenag | 0 | 04:24 / 18:15 | 04:38 / 17:47 | +53m |

## DST Transition Checks (2027)
- London 2027-03-27 (mwl): Fajr=03:53 Dhuhr=12:06 Maghrib=18:24
- London 2027-03-28 (mwl): Fajr=04:50 Dhuhr=13:06 Maghrib=19:25
- London 2027-03-29 (mwl): Fajr=04:47 Dhuhr=13:05 Maghrib=19:27
- London 2027-10-30 (mwl): Fajr=05:57 Dhuhr=12:44 Maghrib=17:39
- London 2027-10-31 (mwl): Fajr=04:58 Dhuhr=11:44 Maghrib=16:37
- Toronto 2027-03-13 (isna): Fajr=05:15 Dhuhr=12:27 Maghrib=18:20
- Toronto 2027-03-14 (isna): Fajr=06:14 Dhuhr=13:27 Maghrib=19:21
- Toronto 2027-11-07 (isna): Fajr=05:39 Dhuhr=12:01 Maghrib=17:02

## Ramadan 2027 Window Checks (2027-02-08 to 2027-03-09, 30 days)
| City | Method | Complete Days (30) | Day 1 Sehri/Iftar | Day 15 Sehri/Iftar | Day 30 Sehri/Iftar |
|---|---|---:|---|---|---|
| Ahmedabad | karachi | 30/30 | 06:00 / 18:31 | 05:52 / 18:39 | 05:40 / 18:46 |
| Delhi | karachi | 30/30 | 05:45 / 18:05 | 05:35 / 18:16 | 05:20 / 18:25 |
| Dhaka | karachi | 30/30 | 05:19 / 17:49 | 05:11 / 17:57 | 04:59 / 18:04 |
| Karachi | karachi | 30/30 | 05:54 / 18:21 | 05:45 / 18:30 | 05:32 / 18:38 |
| Riyadh | makkah | 30/30 | 05:13 / 17:43 | 05:04 / 17:51 | 04:51 / 17:59 |
| London | mwl | 30/30 | 05:34 / 17:01 | 05:10 / 17:26 | 04:38 / 17:53 |
| Berlin | mwl | 30/30 | 05:41 / 17:04 | 05:15 / 17:30 | 04:42 / 17:58 |
| Toronto | isna | 30/30 | 06:06 / 17:37 | 05:47 / 17:56 | 05:23 / 18:15 |
| Jakarta | kemenag | 30/30 | 04:36 / 18:17 | 04:39 / 18:14 | 04:40 / 18:09 |

## Summary & Open Findings
- Launch cities audited: 9 across 365 days in 2027 + 8 DST boundary probes.
- High-latitude null days detected (no fallback rule yet): 128 total missing days across high-latitude summer cities (London/Berlin lack a 48°+ high-latitude twilight rule such as Angle-Based / 1/7th night / Middle-of-Night).
- External official timetable audit: PENDING Harshil D2 decision & approved reference JSON fixtures (`docs/religious_release_gate.json`).
