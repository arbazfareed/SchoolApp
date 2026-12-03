# Secure teacher account provisioning

## Admin workflow
- Open **Admin Dashboard → Manage → Create Teacher Account**, or use the add action in Teacher Directory.
- Enter the teacher's name, email, a temporary password, and optional contact/professional details.
- The Flutter client calls the **createTeacherAccount** callable in **us-central1**. The client never creates Firebase Authentication teacher accounts directly.
- The function verifies the caller's Firebase ID token and then checks **users/{callerUid}.role == admin** using the Admin SDK.
- It creates the Firebase Authentication account and the matching **users/{newUid}** profile with the fixed **teacher** role. If writing the profile fails, it attempts to delete the newly created Auth account to avoid a partial account.
- Public signup is student-only. Firestore Rules also reject client-side self-creation of teacher profiles. Admin SDK callable writes bypass client Firestore Rules only after the function's explicit admin check.

## Deploy
From the repository root, after selecting the intended Firebase project:

```sh
firebase use schoolapp-42aa5
cd functions && npm install && cd ..
firebase deploy --only functions:createTeacherAccount,functions:updateTeacherProfile,functions:setTeacherAccountDisabled
firebase deploy --only firestore:rules
```

The Functions package targets Node.js 22, which is a currently supported runtime. Cloud Functions deployment generally requires the Firebase project to be on the Blaze (pay-as-you-go) plan and may require enabling the Cloud Functions, Cloud Build and Artifact Registry APIs. Confirm project billing and deployment permissions before deploying. Do not deploy to production without reviewing the target project.

## Operational notes
- The temporary password is supplied by the administrator and is not returned by the function or written to Firestore. Share it with the teacher through a secure channel and ask them to change it after first sign-in.
- Email verification is initially false. The existing app does not yet enforce verified email as a login condition.
- Admins can also edit teacher names and professional/contact details through the `updateTeacherProfile` callable. It validates an allowlist, keeps role/email/UID immutable, and synchronizes the Firebase Auth display name with the Firestore profile; if the profile write fails, it attempts to restore the previous Auth display name.
- Admins can disable or reactivate existing teacher sign-in through `setTeacherAccountDisabled`. The callable checks admin role, updates Firebase Authentication and records the status/timestamp in the profile; it attempts to restore the prior Auth state if the Firestore status write fails. Firestore Rules also check `accountDisabled` for teacher-scoped reads/writes, so an already-issued but unexpired ID token cannot continue accessing teacher-only data after the status flag is saved.
- Account deletion is intentionally not provided: teacher attendance, assignments and historical records may reference the account. A future deletion workflow must first define safe retention/anonymization and dependency handling.
- CI tests the callable handler with mocked Firebase Admin dependencies and runs Firestore Rules emulator tests. A successful CI run does not prove that the callable has been deployed or that production Firebase billing/configuration is ready.
