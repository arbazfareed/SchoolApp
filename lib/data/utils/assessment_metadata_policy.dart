/// Validates assessment metadata against the Firestore marks_records rules.
/// Keep these limits aligned with validMark() in firestore.rules.
void validateAssessmentMetadata({
  required String title,
  required String type,
}) {
  final normalizedTitle = title.trim();
  final normalizedType = type.trim();
  if (normalizedTitle.isEmpty || normalizedType.isEmpty) {
    throw ArgumentError('Assessment title and type are required.');
  }
  if (normalizedTitle.length > 200) {
    throw ArgumentError('Assessment title must be 200 characters or fewer.');
  }
  if (normalizedType.length > 50) {
    throw ArgumentError('Assessment type must be 50 characters or fewer.');
  }
}
