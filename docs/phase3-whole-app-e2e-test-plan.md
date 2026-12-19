# Phase 3 — Whole-App End-to-End Test Plan

## Objective

Verify complete user journeys through the running Flutter application, including navigation, Firebase-backed reads and writes, role isolation, persistence, and recovery from failures. Tests must run against local Firebase emulators; they must never create or modify production school data.

## Test layers

1. **Static and unit checks:** Dart analysis and existing unit tests.
2. **Widget and component integration:** screen states, validation, loading/error/empty states, and navigation contracts.
3. **Firebase emulator integration:** Authentication and Firestore behavior under the repository's actual security rules.
4. **Device E2E:** launch the app on an Android emulator and execute complete journeys through the UI.

## Journey coverage

| Area | End-to-end journey | Key assertions |
|---|---|---|
| App startup | Cold launch → splash → signed-out login | App initializes, splash exits, login is reachable |
| Authentication | Student signup/login → sign out → login again | Auth state, profile creation/read, session cleanup |
| Role routing | Admin, teacher, student login | Each role reaches only its own dashboard |
| Admin | Create/edit student; teacher setup; class/section; course/enrollment; assignment | Records persist, identity links and assignment constraints remain valid |
| Teacher | Assigned classes → roster → attendance → save → reopen | Only assigned roster is visible; saved records reload correctly |
| Marks | Teacher assessment/marks → student results | Scores, assessment identity, max-score rules and student visibility agree |
| Homework | Teacher creates assignment → student views/submits | Assignment and submission persist with correct ownership |
| Timetable | Admin schedules → teacher/student views | Schedule visibility and conflict rules remain consistent |
| Attendance reports | Admin selects range → report/export | Range totals match emulator records; malformed records are disclosed |
| Announcements | Admin publishes → permitted roles read | Audience restrictions and active-state behavior are enforced |
| Security | Cross-role and cross-student access attempts | Unauthorized reads/writes are denied by Firestore Rules |
| Recovery | Offline/permission/error/empty states → retry | No stale data, stuck loading, duplicate writes, or misleading success |

## Execution rules

- Use Firebase Authentication and Firestore emulators with isolated, deterministic test data.
- Never use production credentials, production student data, or production Firestore.
- Reset emulator state between independent journeys.
- Use stable semantic labels/keys instead of fragile screen coordinates or arbitrary long sleeps.
- Assert both UI outcomes and persisted emulator state for every write journey.
- Keep parent accounts and parent login out of scope.
- A passing launch smoke test is not evidence that every journey above has passed. Track each journey separately until automated and green.

## Current baseline

The first device E2E check covers cold app launch through the splash screen to the signed-out login screen. The remaining journeys are planned coverage and must be added incrementally, with emulator-backed role fixtures before claiming whole-app E2E completion.
