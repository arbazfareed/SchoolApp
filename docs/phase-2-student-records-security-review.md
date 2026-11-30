# Phase 2: Student records security review

## Current rules observed
- The Firestore rules currently grant read, create, update, and delete access to the students collection only when the caller is an administrator.
- The rules include a default-deny comment for unlisted collections.

## Review decision
This audit does not introduce student field validation yet. The current Flutter data model and the actual student document payloads must be confirmed before imposing a schema allow-list, required fields, or length/type constraints. Guessing a schema risks breaking existing student creation and editing flows.

## Next implementation step
1. Inspect the Flutter student create/edit/list workflows and their Firestore payloads.
2. Document the confirmed student schema and intended role access (admin, teacher, student/parent).
3. Add emulator tests for valid and invalid student documents and access boundaries.
4. Harden the rules based on that confirmed schema.

## Verification and deployment
No live Firebase rules were deployed or verified as part of this review. This report is an audit checkpoint only.
