# Firestore Security Rules: deployment and verification

## Rules included
- `users/{uid}`: signed-in users can read their own profile; admins can read all. Public profile creation is restricted to the caller's UID, email and student/teacher role. Users cannot change their own role/email. Admins can manage profiles.
- `students/{studentId}`: admin-only access due to private student information.
- `announcements/{announcementId}`: signed-in users can read active announcements; admin-only writes and access to inactive records.
- Unlisted collections are denied.

## Before deployment
1. Confirm a real Firebase Auth administrator account exists.
2. Using trusted console access, set that account's `users/{uid}` document role to `admin`. Do not allow self-assignment.
3. Verify signup's profile creation against these rules.
4. This branch is not deployed automatically.

## Deployment
Review the rules in Firebase Console > Firestore Database > Rules, or review the Firebase CLI setup and deploy from the repository root using `firebase deploy --only firestore:rules`. Do not deploy before the admin bootstrap and compatibility checks.

## Manual tests
- Signed-out visitor cannot read/write.
- Student/teacher can read active announcements, but cannot write them.
- Student/teacher cannot read/write student records.
- User can read their profile, not another user's; cannot change role/email.
- Admin can manage students, users, announcements.
- Unknown collection access is denied.

## Caveats
Rules were not run in Emulator or deployed. Student repository's collection-wide reads require an admin role. Rules do not repair existing data.
