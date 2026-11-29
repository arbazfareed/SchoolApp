# Google Docs OAuth export setup and validation

## Implemented in this branch
- A Google Docs export screen reachable from Admin Reports.
- Connect/change/disconnect Google account.
- Creates a Google Doc in the selected user's account and inserts the entered text.
- Shows the selected account, asks for explicit confirmation, and displays the resulting document link.
- OAuth access token is held in memory for the screen/service session, not saved to Firestore or logged.
- Requested OAuth scopes: Docs API and Drive file creation scope.

## Important limitations
- The screen currently exports text typed into its editor; it is NOT wired to live Firestore student, attendance, or marks data.
- Do not export sensitive student data until role checks, real report data binding, school policy, and testing are completed.
- OAuth credentials/API enablement must be configured by the project owner. No client secrets are embedded or supplied in this repository.
- This branch was created through GitHub edits; Flutter dependency resolution, builds, device testing, and real API requests have not been run.

## Required Google Cloud setup
1. Open Google Cloud Console and choose the school/project's Google Cloud project.
2. Enable **Google Docs API**.
3. Enable **Google Drive API**.
4. Configure OAuth consent screen with app name, support email, authorized domains if applicable, and a privacy policy. Add scopes:
   - `https://www.googleapis.com/auth/documents`
   - `https://www.googleapis.com/auth/drive.file`
5. Create OAuth client credentials appropriate to platform.
6. For Android, configure the OAuth Android client with the app package name (`com.example.school_system`) and SHA-1/SHA-256 fingerprints for the signing certificate(s). Fingerprints can be obtained by the owner from their local Flutter/Android build environment or Google Play App Signing. Ensure the Firebase/Google configuration matches.
7. For web, create a Web OAuth client and configure the authorized origins/redirects as required by Google Sign-In for Flutter Web. The app's web OAuth client ID will need platform configuration; this branch does not provide a client ID.
8. For iOS, configure an iOS OAuth client, bundle ID, and URL scheme according to Google Sign-In for iOS documentation.
9. If OAuth consent screen is in Testing mode, add the Google accounts that will test the app as test users.
10. Review Google's current consent-screen verification and policy requirements before public release.

## Manual verification checklist
- On Android, connect with a Google account; verify account selection and consent.
- Create a test document with non-sensitive text and verify it appears in that user's Drive.
- Open the returned document link; verify contents.
- Change account and verify the new account owns/creates its own document.
- Disconnect and verify the screen no longer shows connected account.
- Test cancel, denied consent, offline, token-expired, API-disabled, and quota/error states.
- Repeat on web/iOS after each platform's OAuth configuration.
- Run `flutter pub get`, `flutter analyze`, and tests/build on supported platforms before merging.

OAuth setup and user consent are necessary; there is no automatic bypass for Google's credential or permission requirements.
