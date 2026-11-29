# Google Docs / Drive integration plan (free-first)

## Scope of this phase
This branch prepares a reviewed integration design without changing existing screens, adding OAuth dependencies, or exposing Google credentials. The current app uses Firebase Authentication and Firestore. Google Docs/Drive is proposed as an optional export/archive workflow, not the school database.

## Recommended approach
- Keep student, attendance, roles, and application data in Firestore.
- Use Google Drive/Docs only for user-requested exports (e.g., reports, class lists, school notices) or archival copies.
- Start with export of non-sensitive or explicitly authorized reports; avoid automatically copying sensitive student data.
- Require a user-authenticated Google account and explicit permission before creating files in Drive.
- Do not embed OAuth client secrets, service-account private keys, or unrestricted API keys in Flutter source.
- For admin-wide document creation, use a trusted backend (Cloud Functions or other server) with narrowly scoped authorization, not service-account credentials in the mobile app.
- Prefer Drive files owned by the school-controlled account/shared drive, with access controls and auditability. Verify Shared Drive support and API permissions before adopting.

## Suggested initial feature
1. Admin taps an export action for a selected report.
2. App presents a preview and data minimization warning.
3. Admin chooses export to Google Docs/Drive and signs in/consents.
4. A trusted backend verifies Firebase ID token and admin role; validates report type and payload.
5. Backend creates a Google document using the Docs API and sets storage/access rules through Drive API.
6. App receives only the document ID and an authorized link.
7. Record minimal audit metadata (who, what report type, when, document ID); avoid copying report contents into logs.

## Required setup (not performed)
- Create/choose a Google Cloud project and enable Google Docs API and Google Drive API.
- Configure OAuth consent screen, scopes, and client IDs for each supported platform.
- Decide whether the app uses user-owned Drive files or a school-controlled Drive/Shared Drive.
- For school-wide admin workflows, deploy a trusted backend and configure least-privilege service credentials securely.
- Configure Firebase App Check where applicable.
- Review privacy, consent, retention, and applicable school policies.
- Test permissions, account switching, cancellation, failure/retry behavior, and sharing settings.

## Security
Google Docs must not replace Firestore as the authoritative data store. Drive links are not inherently private; avoid link-sharing by default. Use least privilege, check the Firebase admin role server-side, and avoid generating documents with sensitive data unless the admin explicitly selects and confirms that content. Never put service-account JSON or private secrets into the Flutter repository.

## Implementation decision
This branch contains the integration plan only. A functioning Docs/Drive integration requires platform OAuth configuration, API enablement, and a trusted backend/security design; those cannot safely be assumed or configured solely by committing Flutter code. No Google APIs were called and no documents were created.

## Next coding phase
Implement a small admin-only report export workflow after the school chooses the Drive ownership model and the trusted backend. Keep UI changes limited to an export action and preview/confirmation.
