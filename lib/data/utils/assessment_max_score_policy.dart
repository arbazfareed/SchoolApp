/// Keeps the maximum score consistent across every student's record
/// belonging to the same assessment, including records omitted from a partial
/// score submission.
void validateAssessmentMaxScoreConsistency({
  required double requestedMaxScore,
  required Iterable<Object?> existingMaxScores,
}) {
  if (!requestedMaxScore.isFinite || requestedMaxScore <= 0) {
    throw ArgumentError('Maximum score must be a positive finite number.');
  }

  for (final value in existingMaxScores) {
    if (value is! num || !value.toDouble().isFinite || value <= 0) {
      throw FormatException(
        'An existing mark has a missing or invalid maximum score. '
        'Correct the stored record before editing this assessment.',
      );
    }
    if ((value.toDouble() - requestedMaxScore).abs() > 0.000000001) {
      throw StateError(
        'The maximum score for this assessment is already ' + value.toString() +
        '. It cannot be changed while saved marks exist.',
      );
    }
  }
}
