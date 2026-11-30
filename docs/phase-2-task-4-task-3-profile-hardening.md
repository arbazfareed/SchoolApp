# Phase 2 Task 4 — Task 3: User/Profile Rules Hardening

## Changes
- Removed the broad admin update permission from user profile documents.
- Self-updates remain limited to fullName, lastLoginAt, and additionalData; users cannot modify role, email, or createdAt.
- Admin profile updates are limited to fullName, role, lastLoginAt, and additionalData; email and createdAt remain immutable.
- Administrator role values are validated against student, teacher, admin.
- Added regression tests for self-escalation, cross-profile updates, immutable fields, arbitrary field injection, and invalid role assignment.

## Verification limitations
This is a proposed Firestore rules change on a pull request. It has not been deployed to Firebase production. Emulator tests must run in GitHub Actions before the change is considered verified.
