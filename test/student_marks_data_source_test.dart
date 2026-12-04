import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:school_system/data/models/mark_record.dart';
import 'package:school_system/data/models/student_marks_result.dart';
import 'package:school_system/data/utils/student_marks_data_source.dart';

void main() {
  group('StudentMarksDataSource', () {
    test('reuses identity future across rebuilds for the same auth UID', () async {
      final completer = Completer<String?>();
      var calls = 0;
      final source = StudentMarksDataSource(
        resolveStudentId: (_) {
          calls++;
          return completer.future;
        },
        watchMarks: (_) => const Stream<StudentMarksResult>.empty(),
      );

      final first = source.identityFor('auth-a');
      final second = source.identityFor('auth-a');
      expect(identical(first, second), isTrue);
      expect(calls, 1);
      completer.complete('student-a');
      expect(await first, 'student-a');
    });

    test('uses a new identity future when the signed-in UID changes', () async {
      final requested = <String>[];
      final source = StudentMarksDataSource(
        resolveStudentId: (uid) async {
          requested.add(uid);
          return 'student-for-$uid';
        },
        watchMarks: (_) => const Stream.empty(),
      );

      expect(await source.identityFor('auth-a'), 'student-for-auth-a');
      expect(await source.identityFor('auth-b'), 'student-for-auth-b');
      expect(requested, ['auth-a', 'auth-b']);
    });

    test('identity retry creates a fresh future', () async {
      var calls = 0;
      final source = StudentMarksDataSource(
        resolveStudentId: (_) async => 'student-${++calls}',
        watchMarks: (_) => const Stream.empty(),
      );

      expect(await source.identityFor('auth-a'), 'student-1');
      source.retryIdentity('auth-a');
      expect(await source.identityFor('auth-a'), 'student-2');
    });

    test('reuses a marks stream until explicitly retried', () {
      var calls = 0;
      final controller = StreamController<StudentMarksResult>.broadcast();
      final source = StudentMarksDataSource(
        resolveStudentId: (_) async => 'student-a',
        watchMarks: (_) {
          calls++;
          return controller.stream;
        },
      );

      final first = source.marksFor('student-a');
      final second = source.marksFor('student-a');
      expect(identical(first, second), isTrue);
      expect(calls, 1);
      source.retryMarks('student-a');
      final retried = source.marksFor('student-a');
      expect(identical(first, retried), isFalse);
      expect(calls, 2);
      controller.close();
    });
  });
}
