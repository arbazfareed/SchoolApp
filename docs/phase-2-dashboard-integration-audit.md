# Phase 2 — Dashboard Integration Audit

## Scope
Track verified dashboard integration gaps after the admin identity and navigation work. This is a source-code and CI audit, not a live Firebase inspection.

## Admin identity — current coverage
- The dashboard uses the authenticated Firebase UID/email and the loaded Firestore profile to verify its welcome-card identity.
- `AdminDashboardIdentity` is a pure helper, allowing identity checks to run without a live Firebase project.
- `test/admin_dashboard_identity_test.dart` already covered matching identity, UID mismatch, email mismatch, role mismatch, and missing authenticated identity.
- The generic `test/widget_test.dart` was only an arithmetic smoke test and provided no dashboard coverage; it has been removed rather than retained as misleading duplicate coverage.
- This PR extends the existing identity test suite for missing/blank profile UID, email and role, and strengthens the helper to reject incomplete profile data.

## Confirmed integration gaps (separate follow-up work)
- **Announcements:** `AdminAnnouncementsSection` currently renders hard-coded dummy announcements. Its Edit/Delete actions are also presentation-only; they do not persist changes.
- **Reports:** `AdminReportsSection` is a navigation card, not a report data integration. Report queries, aggregates, date boundaries and loading/empty/error states need dedicated work in the report screens/repositories.
- **Authentication lifecycle:** `AuthViewModel` now accepts an `AuthRepository` contract, while `FirebaseRepository` remains the production implementation and the default constructor behavior is unchanged. A fake repository drives isolated tests for successful profile verification, missing profile fail-closed behavior, invalid role, credential failure, sign-out, auth events emitted during explicit sign-in, and stale profile reads during account switching. Live Firebase/device verification remains a separate requirement.
- **Authorization:** dashboard visibility is not an authorization boundary. Firestore Security Rules and server-side data access must enforce roles and scope.

## Test strategy
1. Keep one authoritative pure identity test suite; extend it rather than adding overlapping smoke tests.
2. Keep AuthViewModel lifecycle tests on the injected fake repository; cover explicit-login stream events and account-switch races without connecting unit tests to a real Firebase project.
3. Implement announcements persistence only after confirming the existing Firestore collection/schema and security rules.
4. Implement report integration against existing repository contracts and test date-range boundaries, empty data and failures.
5. Never loosen production Firestore Rules to make tests pass.

## Safety and verification limits
- Do not deploy Rules or mutate production records as part of this audit.
- Passing unit/widget tests and CI do not prove live Firebase data or physical-device behavior.

## Admin announcements — implementation in progress
- The admin dashboard now reads its recent active announcements from the shared `AnnouncementViewModel` instead of rendering hard-coded examples.
- The app registers `AnnouncementViewModel` at the application provider level, so the dashboard and management screen share the same state.
- The management screen creates announcements with the authenticated admin UID/profile name; it no longer writes the placeholder author ID.
- Repository updates now write only mutable announcement fields. The existing `authorId` and `createdAt` values are preserved to satisfy the immutable-field Firestore Rules.
- Soft-delete remains an `isActive: false` update and is covered by an authorization rules test.
- The existing management screen provides create, edit, and soft-delete UI; live behavior still depends on the deployed Firebase Rules matching the checked-in rules.

## Verification boundary
- These changes have not yet been verified against a live Firebase project or physical device.
- CI for the new branch must pass before merge. In particular, verify the announcement rules tests and Flutter analysis/build.
- The current repository catches Firestore read errors and may show an empty state when access is denied; this should not be mistaken for proof that the collection contains no announcements.
