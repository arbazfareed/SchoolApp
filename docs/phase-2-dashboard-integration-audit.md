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
- **Authentication lifecycle tests:** `AuthViewModel` constructs its Firebase repository internally. Isolated sign-out/account-switch tests require a deliberate repository abstraction or injectable interface. This PR does not pretend those lifecycle scenarios are covered.
- **Authorization:** dashboard visibility is not an authorization boundary. Firestore Security Rules and server-side data access must enforce roles and scope.

## Test strategy
1. Keep one authoritative pure identity test suite; extend it rather than adding overlapping smoke tests.
2. Add a repository abstraction before writing AuthViewModel lifecycle tests; do not connect unit tests to a real Firebase project.
3. Implement announcements persistence only after confirming the existing Firestore collection/schema and security rules.
4. Implement report integration against existing repository contracts and test date-range boundaries, empty data and failures.
5. Never loosen production Firestore Rules to make tests pass.

## Safety and verification limits
- Do not deploy Rules or mutate production records as part of this audit.
- Passing unit/widget tests and CI do not prove live Firebase data or physical-device behavior.
