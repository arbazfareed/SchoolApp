# Phase 2 Task 84 — Teacher marks entry
- Teacher marks entry opened from the class details Add/View Marks action.
- Uses assigned class context and active enrolled roster via CourseRepository.
- Validates assessment title/type/max score and per-student score bounds.
- Saves only entered scores through MarksRepository batch writes.
- No student profile collection access added; roster reads remain enrollment-scoped.
- UI reports save errors without claiming success and supports partial score entry.
