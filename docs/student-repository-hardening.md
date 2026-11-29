# Student Repository hardening

## Changes
- Validate required name, roll number, class, section, and attendance range in repository before writes.
- Validate IDs and class/section search parameters.
- Duplicate roll checks compare class and roll; update excludes the current document.
- Duplicate-check query errors no longer silently report a false result; operation errors are returned as friendly messages.
- Firebase error codes map to clearer permission, availability, timeout and network messages.
- Cache invalidated after successful create/update/delete.
- Reads return cached data only if a fetch fails and cache exists; otherwise fetch errors are propagated.
- Preserve original createdAt during update and retain edit form's creation date.

## Limitations / follow-up
- Duplicate query followed by insert is not atomic; concurrent creates can still race. Consider a normalized deterministic key or server-side transaction/Cloud Function after schema review.
- Security depends on the admin-only Firestore rules in PR #3 being reviewed and deployed.
- No Flutter tests, analysis or Firebase Emulator checks were run in this GitHub-only change.
