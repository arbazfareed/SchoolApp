# Phase 2: Announcement security hardening

## Changes
- Enforce an allow-list of announcement fields and required fields.
- Validate title/message lengths, audience, boolean fields, author metadata, timestamps, and optional map data.
- Admin-created announcements must be active and authored by the authenticated admin.
- Updates cannot alter author ID or creation timestamp and can only modify approved fields.
- Deletes remain admin-only.

## Verification
Firestore Emulator tests were expanded to cover valid writes, malformed fields, invalid audiences, wrong authors, inactive creation, immutable metadata, and unexpected fields. CI must pass before merging.

## Deployment
These rules are not deployed to the live Firebase project. Review and approve this pull request, then deploy separately after compatibility checks.
