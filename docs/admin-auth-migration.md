# Admin authentication migration

The former app used a virtual admin session backed by a hardcoded password in the Flutter client. That flow has been removed. Admins must now sign in through Firebase Authentication like other users.

## Before deploying this change

1. In Firebase Console, open **Authentication** and create an administrator account using a secure, unique password. Do not reuse the old app password.
2. Copy the Firebase Authentication user's UID.
3. In Firestore, create a document in the `users` collection whose document ID is exactly that UID.
4. Set these fields:
   - `fullName`: administrator's name (string)
   - `email`: same email as the Firebase Auth account (string)
   - `role`: `admin` (string)
   - `createdAt`: Firestore timestamp
   - `lastLoginAt`: null (or a timestamp)
   - `additionalData`: null (or a map)
5. Verify that Firestore rules (to be addressed in the next security phase) prevent regular users from granting themselves or others the `admin` role.
6. Test the administrator account and an ordinary student/teacher account before releasing the updated app.

## Important

- Do not put admin passwords in source code, app config, or GitHub.
- Assign or change privileged roles only through a trusted administrative process, not the client signup flow.
- This Flutter change removes the virtual login but does not itself deploy Firebase rules or configure Firebase Console.
- Until the security rules are reviewed and deployed, Firestore role fields are not a secure authorization boundary.
