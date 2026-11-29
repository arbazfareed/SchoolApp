# Firebase cost optimization (free-tier first)

## Changes
- Announcement "recent" dashboard queries are bounded (limits clamped to 1–50) and cached per requested limit for five minutes.
- Audience-filtered announcement query results are cached separately for five minutes.
- The full active-announcements list keeps its five-minute cache.
- Cache is invalidated after announcement create/update/soft-delete and refreshed/reset when the real-time announcements stream emits.
- Existing screens and public repository method signatures are preserved.

## Expected effect
Repeated dashboard/list requests within the cache window reuse in-memory results rather than issuing repeated Firestore reads. Recent announcement queries remain limited instead of reading the full collection. Cache is process-local and resets when the app process restarts.

## Limitations / review notes
- Cache entries can be stale for up to five minutes on screens using one-shot queries. Screens subscribed to the real-time stream receive live changes.
- Urgent-announcement queries and single-document lookups are not cached.
- This is a read reduction, not a guarantee of staying within Firebase free quotas. Usage depends on user count, traffic, indexes, and writes.
- Do not rely on client caches for authorization or security; Firestore Rules must enforce permissions.
- The app's Firestore rules and Firebase configuration must be reviewed/deployed separately.
- No Flutter tests, analyzer, emulator, or device tests were run as part of this GitHub-only change.

## Manual verification after merge
1. Open the announcement screens and dashboard, then revisit within five minutes; confirm data displays and repeated calls do not trigger new one-shot reads (use Firebase usage/monitoring).
2. Create, edit, and soft-delete an announcement; verify caches are invalidated and updated results appear.
3. Verify audience filtering and recent dashboard results.
4. Check Firestore indexes if queries request an index.
5. Monitor Firebase usage and budget alerts in the console.
