/// Selects the immutable author ID to write for a mark record.
String markTeacherIdForWrite({
  required String currentTeacherId,
  String? existingTeacherId,
}) {
  final current = currentTeacherId.trim();
  if (current.isEmpty) {
    throw ArgumentError('Current teacher ID is required.');
  }

  if (existingTeacherId == null) return current;

  final original = existingTeacherId.trim();
  if (original.isEmpty) {
    throw FormatException('Existing mark has no valid original teacher ID.');
  }
  return original;
}
