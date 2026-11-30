# Student-record security validation

## Schema verified from Flutter code
The StudentDataModel writes: fullName, email, rollNumber, class, section, attendancePercent, additionalData, createdAt, and nullable lastUpdated. additionalData may contain form values such as fatherName, dateOfBirth, address, and phone. The Flutter repository uses document IDs independently from the model's uid and updates by preserving createdAt.

## Rules added
- Admin-only read/create/update/delete remains enforced.
- Schema allow-list and required fields are checked.
- Bounds: fullName 1-120 characters, email <=254, rollNumber 1-40, class <=80, section <=20, attendance 0-100.
- Timestamp and optional additionalData map types validated.
- createdAt is immutable on update.

## Emulator tests
Added valid payload fixture and tests for valid create/update, invalid name, invalid attendance, extra fields, immutable createdAt, and teacher access denial.

## Limits
CI tests pending. No live rules deployed; no live Firebase testing performed.
