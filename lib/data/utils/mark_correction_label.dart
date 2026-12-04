/// Returns a concise label only when a saved mark has been corrected.
///
/// New assessments have matching creation/update timestamps, so they do not
/// show a correction label. The date is rendered in the student's local time.
String? markCorrectionLabel({
  required DateTime createdAt,
  required DateTime updatedAt,
}) {
  if (!updatedAt.isAfter(createdAt)) return null;
  final local = updatedAt.toLocal();
  final date = '${local.year.toString().padLeft(4, '0')}-'
      '${local.month.toString().padLeft(2, '0')}-'
      '${local.day.toString().padLeft(2, '0')}';
  return 'Corrected: $date';
}
