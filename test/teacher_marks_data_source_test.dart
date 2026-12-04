import 'package:flutter_test/flutter_test.dart';
import 'package:school_system/data/models/teacher_marks_result.dart';
import 'package:school_system/data/utils/teacher_marks_data_source.dart';

void main() {
  group('TeacherMarksDataSource', () {
    test('reuses the same assessment stream across repeated builds', () {
      var subscriptionsCreated = 0;
      final source = TeacherMarksDataSource(
        watchMarks: ({
          required String courseId,
          required String className,
          required String section,
          required String assessmentId,
        }) {
          subscriptionsCreated++;
          return Stream<TeacherMarksResult>.multi((_) {});
        },
      );

      final first = source.marksFor(
        courseId: 'math',
        className: 'Grade 5',
        section: 'A',
        assessmentId: 'exam-1',
      );
      final second = source.marksFor(
        courseId: 'math',
        className: 'Grade 5',
        section: 'A',
        assessmentId: 'exam-1',
      );

      expect(identical(first, second), isTrue);
      expect(subscriptionsCreated, 1);
    });

    test('keeps different class assessments isolated', () {
      var subscriptionsCreated = 0;
      final source = TeacherMarksDataSource(
        watchMarks: ({
          required String courseId,
          required String className,
          required String section,
          required String assessmentId,
        }) {
          subscriptionsCreated++;
          return const Stream<TeacherMarksResult>.empty();
        },
      );

      source.marksFor(
        courseId: 'math',
        className: 'Grade 5',
        section: 'A',
        assessmentId: 'exam-1',
      );
      source.marksFor(
        courseId: 'math',
        className: 'Grade 6',
        section: 'A',
        assessmentId: 'exam-1',
      );

      expect(subscriptionsCreated, 2);
    });

    test('retry replaces only the requested assessment stream', () {
      var subscriptionsCreated = 0;
      final source = TeacherMarksDataSource(
        watchMarks: ({
          required String courseId,
          required String className,
          required String section,
          required String assessmentId,
        }) {
          subscriptionsCreated++;
          return Stream<TeacherMarksResult>.multi((_) {});
        },
      );

      final first = source.marksFor(
        courseId: 'math',
        className: 'Grade 5',
        section: 'A',
        assessmentId: 'exam-1',
      );
      source.retryMarks(
        courseId: 'math',
        className: 'Grade 5',
        section: 'A',
        assessmentId: 'exam-1',
      );
      final retried = source.marksFor(
        courseId: 'math',
        className: 'Grade 5',
        section: 'A',
        assessmentId: 'exam-1',
      );

      expect(identical(first, retried), isFalse);
      expect(subscriptionsCreated, 2);
    });
  });
}
