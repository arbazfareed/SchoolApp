import 'package:flutter_test/flutter_test.dart';
import 'package:school_system/data/utils/assessment_metadata_policy.dart';

void main() {
  group('validateAssessmentMetadata', () {
    test('accepts values at Firestore field limits', () {
      expect(
        () => validateAssessmentMetadata(title: 'T' * 200, type: 'E' * 50),
        returnsNormally,
      );
    });

    test('rejects blank title or type', () {
      expect(
        () => validateAssessmentMetadata(title: ' ', type: 'Exam'),
        throwsArgumentError,
      );
      expect(
        () => validateAssessmentMetadata(title: 'Midterm', type: ' '),
        throwsArgumentError,
      );
    });

    test('rejects title longer than Firestore rule limit', () {
      expect(
        () => validateAssessmentMetadata(title: 'T' * 201, type: 'Exam'),
        throwsA(isA<ArgumentError>().having((e) => e.message, 'message', contains('200'))),
      );
    });

    test('rejects type longer than Firestore rule limit', () {
      expect(
        () => validateAssessmentMetadata(title: 'Midterm', type: 'E' * 51),
        throwsA(isA<ArgumentError>().having((e) => e.message, 'message', contains('50'))),
      );
    });
  });
}
