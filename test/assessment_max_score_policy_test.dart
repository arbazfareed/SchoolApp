import 'package:flutter_test/flutter_test.dart';
import 'package:school_system/data/utils/assessment_max_score_policy.dart';

void main() {
  group('validateAssessmentMaxScoreConsistency', () {
    test('allows a partial save with the existing assessment maximum', () {
      expect(
        () => validateAssessmentMaxScoreConsistency(
          requestedMaxScore: 100,
          existingMaxScores: [100, 100.0, 100],
        ),
        returnsNormally,
      );
    });

    test('rejects changing the maximum when any saved student record exists', () {
      expect(
        () => validateAssessmentMaxScoreConsistency(
          requestedMaxScore: 80,
          existingMaxScores: [100, 100],
        ),
        throwsA(isA<StateError>()),
      );
    });

    test('rejects inconsistent legacy maximum scores', () {
      expect(
        () => validateAssessmentMaxScoreConsistency(
          requestedMaxScore: 100,
          existingMaxScores: [100, 90],
        ),
        throwsA(isA<StateError>()),
      );
    });

    test('rejects missing or malformed stored maximum scores', () {
      expect(
        () => validateAssessmentMaxScoreConsistency(
          requestedMaxScore: 100,
          existingMaxScores: [100, null],
        ),
        throwsA(isA<FormatException>()),
      );
    });

    test('rejects a non-positive or non-finite requested maximum', () {
      for (final value in [0.0, -1.0, double.nan, double.infinity]) {
        expect(
          () => validateAssessmentMaxScoreConsistency(
            requestedMaxScore: value,
            existingMaxScores: const [],
          ),
          throwsArgumentError,
        );
      }
    });
  });
}
