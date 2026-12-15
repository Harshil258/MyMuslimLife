# Product acceptance

These are design scenarios from Islamic App Market Research. Each row defines a user outcome to validate. IDs refer to phase_audit.csv and cover all 60 contracts. A screen render alone leaves the outcome open. Collect device evidence and user feedback before closing a row.

| Persona | Outcome | Contracts |
|---|---|---|
| Ayaan Shaikh — 21, Ahmedabad | A modern, flexible dashboard without guilt-based reminders or lengthy religious content. | O02 O04 H01 H02 H03 P01 P11 |
| Zoya Khan — 16, Mumbai | Customizable widgets, discreet notifications and no public profiles or unwanted messages. | O03 S04 S05 S08 C03 C08 |
| Imran Ansari — 38, Surat | Fast reminders, calendar integration and time-aware scheduling. | O07 P02 P03 P04 P05 P06 P07 P08 |
| Farah Siddiqui — 34, Lucknow | A family planner with a completely separate private space. | C01 C04 C05 W01 W02 W03 W04 |
| Abdul Karim — 71, Hyderabad | Large typography, spoken information, a simple home screen and locally adjustable prayer schedules. | O06 T02 T03 T04 S03 |
| Omar Al-Harbi — 29, Riyadh | Calendar integration, intelligent scheduling and excellent widgets. | P08 P12 S08 |
| Noura Al-Qahtani — 23, Jeddah | Elegant themes, private reflections and optional social challenges based on everyday kindness. | W02 W03 S03 C02 |
| Khalid Al-Zahrani — 45, Dammam | Invite-only family spaces and guardian-managed child profiles. | C02 C03 C06 C07 K01 K04 |
| Maryam Al-Otaibi — 9, Madinah | Visual checklists, a friendly garden animation and no addictive rewards or public communication. | K02 K03 |
| Fatimah Al-Salem — 69, Makkah | Native Arabic support, voice-first interactions and a simplified family inbox. | O01 S02 C01 C04 |
| Tanvir Rahman — 24, Dhaka | Offline-first functionality, free essential tools and flexible daily planning. | O05 T01 T05 T06 A03 S06 |
| Nusrat Jahan — 31, Chattogram | Lightweight installation, offline reminders and one-tap schedule changes. | H03 P05 S04 |
| Rafi Ahmed — 11, Sylhet | Separate child profiles, visual progress and short sessions with a natural ending. | K01 K02 K03 K04 |
| Salma Begum — 43, Rajshahi | Shared shopping lists, recurring tasks and seasonal planning tools. | P07 P09 P10 C05 T07 T08 |
| Habibur Rahman — 74, Barishal | Bengali audio, a persistent offline timetable and accessible controls. | T02 S02 S03 S07 |
| Amina Yusuf — 33, London, UK | High-latitude prayer settings, shift-aware reminders and discreet notifications. | T04 S04 P08 |
| Adam Miller — 27, Chicago, USA | Plain-language interface, optional term explanations and no assumed level of knowledge. | S09 S01 T02 T05 T09 |
| Siti Aisyah — 19, Jakarta, Indonesia | Aesthetic widgets, collaborative non-religious goals and customizable routines. | O08 H02 P07 C05 S08 |
| Mustafa Ali — 36, Dubai, UAE | Offline personal tools, multilingual support and low-bandwidth family coordination. | A01 A02 C04 S02 S06 S07 |
| Leila Hassan — 66, Berlin, Germany | Inclusive prayer calculation options, adjustable prayer grouping and accessible visual alerts. | T03 T04 S03 S04 |

For each row, try the task as a first-time guest, repeat it after relaunch and check the outcome after cancellation, offline use and permission denial where applicable. Record the build, device, locale, action, expected and actual result. Keep synthetic household, private journal and child data separate. Verify that changes in one context stay invisible in the others unless explicitly shared.

Use integration_test/screens_test.dart for layout and scrolling across languages. Use integration_test/interactions_test.dart for fixture journeys. Verify keyboard, OS alarms, speech engines, widget updates and external calendar behavior separately with the normal build. Live accounts, invitations and billing need service-backed evidence. Prayer accuracy needs independent timetable review.
