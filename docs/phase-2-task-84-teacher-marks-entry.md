# Phase 2 Task 84 — Teacher marks entry
- Teacher marks entry opened from the class details Add/View Marks action.
- Uses assigned class context and active enrolled roster via CourseRepository.
- Validates assessment title/type/max score and per-student score bounds.
- Saves only entered scores through MarksRepository batch writes.
- No student profile collection access added; roster reads remain enrollment-scoped.
- UI reports save errors without claiming success and supports partial score entry.
\n- Assessment IDs are deterministic from the selected date, assessment type and normalized title. Repeating a save for the same assessment updates the existing per-student mark documents instead of creating timestamp-based duplicates.\n