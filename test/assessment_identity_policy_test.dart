import 'package:flutter_test/flutter_test.dart';
import 'package:school_system/data/utils/assessment_identity_policy.dart';

void main() {
  group('validateExistingAssessmentMetadata', () {
    test('allows existing records with the exact assessment metadata', () {
      expect(
        () => validateExistingAssessmentMetadata(
          title: 'Long title',
          type: 'Exam',
          existingRecords: [
            {'assessmentTitle': 'Long title', 'assessmentType': 'Exam'},
          ],
        ),
        returnsNormally,
      );
    });

    test('rejects a different title sharing a truncated assessment ID', () {
      expect(
        () => validateExistingAssessmentMetadata(
          title: 'A different long title',
          type: 'Exam',
          existingRecords: [
            {'assessmentTitle': 'The original long title', 'assessmentType': 'Exam'},
          ],
        ),
        throwsA(isA<StateError>().having(
          (error) => error.message,
          'message',
          contains('different assessment'),
        )),
      );
    });

    test('rejects a different assessment type', () {
      expect(
        () => validateExistingAssessmentMetadata(
          title: 'Midterm',
          type: 'Quiz',
          existingRecords: [
            {'assessmentTitle': 'Midterm', 'assessmentType': 'Exam'},
          ],
        ),
        throwsStateError,
      );
    });

    test('allows creating an assessment when no records use its ID', () {
      expect(
        () => validateExistingAssessmentMetadata(
          title: 'New assessment',
          type: 'Exam',
          existingRecords: const [],
        ),
        returnsNormally,
      );
    });
  });
}
