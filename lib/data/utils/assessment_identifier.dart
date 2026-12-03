/// Produces a stable identifier for a class assessment.
/// Re-saving the same assessment on the same date updates its mark documents
/// instead of creating a second assessment with a timestamp-based ID.
String assessmentIdentifier({
  required String title,
  required String type,
  required DateTime date,
}) {
  final normalizedTitle = _assessmentSlug(title);
  final normalizedType = _assessmentSlug(type);
  if (normalizedTitle.isEmpty || normalizedType.isEmpty) {
    throw ArgumentError('Assessment title and type are required.');
  }
  final dateKey = '${date.year.toString().padLeft(4, '0')}'
      '${date.month.toString().padLeft(2, '0')}'
      '${date.day.toString().padLeft(2, '0')}';
  final suffix = '${normalizedType}_${normalizedTitle}';
  return '${dateKey}_${suffix.length > 80 ? suffix.substring(0, 80) : suffix}';
}

String _assessmentSlug(String value) => value
    .trim()
    .toLowerCase()
    .replaceAll(RegExp(r'[^a-z0-9]+'), '_')
    .replaceAll(RegExp(r'^_+|_+$'), '');
