# Phase 2 — Task 4: Firebase / Backend Security Audit (initial static audit)

**Scope:** repository `main` snapshot, Flutter Firebase client code, Firestore rules, Firebase configuration, data models and repository access patterns. This is a static repository audit only; no Firebase project console, live data, Emulator, or deployed rules were tested.

## Executive summary
The current Firestore rules deny access to unlisted collections and protect the students collection behind an admin role, but the authorization model is incomplete and several important data-integrity checks are missing. **Do not treat this static audit as a production security certification.**

## Findings

### F-01 — Student records authorization is admin-only (High / product compatibility)
- Rules allow reads/writes to `students/{studentId}` only for admins.
- Teacher screens/repositories appear to support class/student viewing and student-related workflows; this restriction may block intended teacher operations.
- Recommendation: design explicit teacher-to-class/student authorization based on trusted assignments, not client-side role checks alone. Retain admin access.

### F-02 — Student documents lack field/type validation (High)
- Admin-only create/update currently has no field allowlist, required-key checks, type checks, immutable-field controls, or server-side constraints.
- Recommendation: add strict document schema checks, allowed keys, required fields, types/ranges, and controlled immutable fields.

### F-03 — Admin user-profile updates are unrestricted (High)
- `allow update: if isAdmin()` permits admins to change any profile fields without validation.
- Recommendation: enforce field allowlists and protect immutable identity attributes; require role values from a fixed allowlist and ensure expected UID/email consistency.

### F-04 — Admin role lookup relies on Firestore profile (High, bootstrap/dependency)
- Admin detection reads `users/{auth.uid}.data.role`. Missing profile documents or malformed profile fields can cause permission evaluation failures.
- Admin role authority depends on the integrity of that profile and the admin-bootstrap procedure.
- Recommendation: fail closed with defensive existence/type checks; document and validate a trusted admin-bootstrap process. Never enable self-promotion.

### F-05 — Announcement write schema is incomplete (Medium)
- Admin create uses key allowlisting and a few checks, but does not require all keys, validate message/title lengths, timestamps, boolean types, or optional data schema.
- Admin update/delete are unrestricted.
- Recommendation: validate required keys/types, allowed audience values, timestamps and update-field constraints.

### F-06 — Audience / role mismatch and query compatibility (Medium)
- Rules recognize announcement audience `all`, a role value, or role + `s`; announcement create permits `parents`, but signup rules allow only `student` and `teacher` (admin is provisioned separately). Parent support is not consistently implemented in this role model.
- Recommendation: decide supported roles/audiences and make rules, UI, model, query and provisioning behavior consistent. Test query shapes against rules.

### F-07 — Client-side repositories cannot provide authorization (Informational, architecture)
- Repositories, viewmodels, UI guards and validation are client-controlled. They cannot replace Firestore rules.
- Recommendation: keep all security decisions enforced server-side and consider server functions for privileged workflows.

### F-08 — Cached records and error fallback require privacy review (Medium)
- Student repository caches results for ten minutes and may return cached data after a fetch failure; cache scope/invalidation should be reviewed across account changes and permissions.
- Recommendation: scope caches by authenticated UID/role where applicable, clear on sign-out/session change, and avoid returning stale sensitive records after authorization failures.

### F-09 — Rules deployment / Emulator verification not evidenced (High / verification gap)
- The repository documentation states rules have not been deployed or run in Emulator.
- Recommendation: add Firestore Emulator rules tests covering signed-out, student, teacher, admin, self-profile, cross-user profile, student records, announcements, and unknown collections. Deploy only after approved tests and admin bootstrap.

## Prioritized remediation plan
1. Build automated Firestore rules tests and Emulator CI (before deployment).
2. Harden users/profile and admin-role checks.
3. Harden student document schema and teacher access model (confirm product behavior first).
4. Harden announcement schema and audience/role consistency.
5. Review cache isolation/invalidation and stale-data fallback.
6. Validate required indexes, query compatibility, Firebase project settings and deployment status with authorized project access.

## Static audit evidence reviewed
- `firestore.rules`
- `firebase.json`
- `lib/data/repositories/firebase_repository.dart`
- `lib/data/repositories/student_repository.dart`
- `lib/data/repositories/announcement_repository.dart`
- user/student/announcement models, ViewModels and `pubspec.yaml` (partial repository review)
- `docs/firestore-security.md`

## Limitations
No production Firebase console access, live database reads, Firebase Authentication settings inspection, billing review, Storage rules review, Cloud Functions audit, Firestore Emulator test execution or deployment was performed. Findings are static and should be confirmed against intended workflows and deployed configuration.
