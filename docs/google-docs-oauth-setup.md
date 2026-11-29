# Google Docs OAuth export setup and validation

## What the app currently includes
- Admin Reports has a Google Docs export screen with connect/change/disconnect.
- Documents are created in the Drive of the Google account the user authorizes (not a fixed developer account).
- Export currently sends text entered in the screen; it is not yet automatically populated from live student/attendance/marks records.
- OAuth access tokens are not saved in Firestore by this service.
- Google Cloud APIs and platform OAuth configuration are still required; the app cannot bypass Google's consent.

## Simplest owner setup (Google Cloud)
1. Open https://console.cloud.google.com/ and select or create a project.
2. Open APIs & Services → Library. Enable **Google Docs API** and **Google Drive API**.
3. APIs & Services → OAuth consent screen: configure app name, contact email, and privacy details. Add the scopes `https://www.googleapis.com/auth/documents` and `https://www.googleapis.com/auth/drive.file`.
4. If the app is in Testing mode, add your Google account under Test users.
5. Create platform OAuth clients (Android/Web/iOS as applicable). Android package identifier in this repository is `com.example.school_system`; Android OAuth configuration also requires signing certificate fingerprints.
6. Follow the official Flutter Google Sign-In configuration instructions for the platform client IDs. This repository does not contain those IDs.

## What I recommend you do (no local coding)
- Open the PR link provided for this integration/CI branch and wait for GitHub Actions to run.
- On GitHub, open the repository → **Actions** tab → **Flutter CI** workflow. The workflow will resolve dependencies, run `flutter analyze`, run tests, build a debug Android APK, and build web.
- If any step fails, open the failed run and share its URL or screenshot here; I can work on fixes in another GitHub branch.
- Google Cloud Console setup and account consent remain the only owner-side steps that cannot be performed from repository code alone.

## Manual test after OAuth setup
Use a non-sensitive sample document: connect an account, create a document, confirm it appears in that account's Drive and verify its text. Test cancellation and disconnect. Do not export student personal data until the export is connected to real report data, permissions are reviewed, and tests are completed.

This integration has not been verified against live Google APIs or on a device unless the GitHub Actions run explicitly reports the build/test results.
