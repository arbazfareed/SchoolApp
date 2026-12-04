/// Protects the legacy 80-character assessment slug from silently aliasing
/// two different long assessment titles or types to the same Firestore ID.
void validateExistingAssessmentMetadata({
  required String title,
  required String type,
  required Iterable<Map<String, dynamic>> existingRecords,
}) {
  final expectedTitle = title.trim();
  final expectedType = type.trim();
  for (final record in existingRecords) {
    final savedTitle = record['assessmentTitle'];
    final savedType = record['assessmentType'];
    if (savedTitle != expectedTitle || savedType != expectedType) {
      throw StateError(
        'This assessment ID is already used by a different assessment with a similar long name. '
        'Shorten or change the title/type so it has a unique assessment ID.',
      );
    }
  }
}
