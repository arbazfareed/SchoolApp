# Phase 2 — Dashboard Integration Audit (Task #70)

## Scope
Review the integration surfaces following the admin dashboard identity update (PR #69). This is a code/CI audit, not a live Firebase inspection.

## Baseline
- Main commit: `a13c534f7fd0de57460bbc045290f62fd00c9567` (PR #69 merged).
- PR #69 Flutter CI, Firestore Rules tests, and Android APK build were reported successful on its head.
- CI for the merged main commit is running at audit start; results must be confirmed before calling the baseline green.
- No Firebase production data was accessed and no Rules were deployed.

## Findings and checks
- **Identity/profile:** Admin dashboard now displays the authenticated profile UID and profile name; profile validation remains in AuthViewModel and FirebaseRepository. Verify mismatch, null profile, and sign-out states via automated tests.
- **Role handling:** dashboard uses profile role, but UI visibility is not an authorization boundary. Rules must remain the enforcement layer.
- **Reports:** reports section is present, but integration with real report query/aggregates needs a dedicated test against repository behavior and date-range boundaries.
- **Announcements:** widget exists; its loading/error/empty states and read permissions require testing.
- **Manage/quick actions/navigation:** widgets are composed into the dashboard; route correctness and permission gating need widget tests.
- **Test coverage gap:** the current generic widget smoke test only asserts `true`; it does not exercise dashboard integration. Existing tests are focused on report-range/summary and validators.

## Recommended test matrix
1. Admin profile with matching UID and role: welcome/profile state.
2. Admin profile with a different UID: no false target-UID confirmation.
3. Missing or invalid profile: safe UI fallback; no privileged data access.
4. Auth transition/sign-out: stale profile must not persist across users.
5. Report filters: daily, weekly, monthly and year/date boundaries; empty data and loading/error states.
6. Announcements and manage sections: empty/loading/error states and route navigation.
7. Firestore Rules: role and class/section scope remain server-enforced; no test may loosen production Rules.

## Next implementation target
Build isolated dashboard/auth widget tests with test seams (injectable repository/auth dependencies), then integration tests for report and announcement data. Avoid coupling widget tests to a real Firebase project or live accounts.

## Safety
Do not deploy Rules or mutate production records as part of this audit.