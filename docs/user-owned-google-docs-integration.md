# User-owned Google Docs integration

## Intended behavior
The app must not use a single developer-owned Google account. Each signed-in school-system user connects their own Google account through an explicit OAuth consent flow. Documents created by the integration are created in that connected user's Drive and owned/managed according to Google's account and Drive rules.

## Roles and ownership
- Firebase Auth remains the authentication source for the school-system session.
- The Google account connection is separate and optional. Do not assume the Google identity is the same email as Firebase Auth.
- The first implementation should expose document export only to authorized school-system roles (prefer admin-only report exports initially).
- Require the user to review the report preview and explicitly confirm exporting. Never silently upload student records.
- Do not export student records to teachers or students by default. Authorization must be checked by the school app and any backend.

## OAuth and API setup
1. Create/select a Google Cloud project controlled by the school or project owner.
2. Enable Google Docs API and Google Drive API.
3. Configure OAuth consent screen, privacy policy, allowed scopes, and platform client IDs (Android SHA fingerprints and web client configuration as applicable).
4. Use OAuth user authorization and request the minimum scope needed. For creation-only exports, prefer a restricted/limited scope where possible; avoid broad Drive scopes unless a feature requires them.
5. Add OAuth client configuration for supported platforms; never commit private credentials, service-account keys, or secrets into Flutter or GitHub.
6. Review Google's verification requirements for sensitive/restricted scopes and school data privacy requirements.

## User flow
1. User opens an export action in the authorized area.
2. If no Google account is connected, show a Connect Google Account button and explain what access is requested.
3. User selects an account and grants consent.
4. Show the selected Google account and a disconnect/revoke option.
5. Generate a minimal report preview, show a warning about sensitive data, and require confirmation.
6. Create the document in the connected user's Drive, show the link and success/error state.
7. Never default to link-sharing/public access. Documents should inherit the user's Drive sharing defaults.

## Security and privacy
- Firebase roles and Firestore rules continue to govern school data. Google OAuth does not grant school-system permissions.
- Before any report is fetched/exported, enforce role and report authorization. Client-side UI gating alone is not security.
- Avoid placing OAuth tokens in Firestore, logs, analytics, or Git. Use platform-approved token storage and short-lived tokens where supported.
- A Google Drive document URL is not inherently private; avoid enabling anyone-with-link access.
- Treat export as data disclosure. Minimize fields, use explicit confirmation, and maintain an audit trail where appropriate.
- For server-side school-wide exports, use a trusted backend that verifies Firebase ID tokens and role claims and uses a deliberate ownership/authorization design. Do not embed service-account credentials in the Flutter app.

## Current status
This branch contains the implementation plan only. No OAuth credentials or Google API calls are configured, no Docs are created, and no Flutter build/test has been run. This must not be represented as a working integration until implementation, platform setup, and testing are complete.
