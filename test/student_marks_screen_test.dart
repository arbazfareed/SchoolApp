import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:school_system/data/models/mark_record.dart';
import 'package:school_system/data/models/student_marks_result.dart';
import 'package:school_system/data/utils/student_marks_data_source.dart';
import 'package:school_system/presentation/screens/Student/Marks/student_marks_screen.dart';

MarkRecord _mark({
  required DateTime createdAt,
  required DateTime updatedAt,
}) {
  return MarkRecord(
    id: 'mark-1',
    studentId: 'student-1',
    courseId: 'math',
    className: '10',
    section: 'A',
    assessmentId: 'assessment-1',
    assessmentTitle: 'Algebra Test',
    assessmentType: 'Test',
    teacherId: 'teacher-1',
    score: 8,
    maxScore: 10,
    date: DateTime(2026, 12, 1),
    createdAt: createdAt,
    updatedAt: updatedAt,
  );
}

Future<void> _pumpScreen(
  WidgetTester tester,
  Stream<StudentMarksResult> marks,
) async {
  final source = StudentMarksDataSource(
    resolveStudentId: (_) async => 'student-1',
    watchMarks: (_) => marks,
  );
  await tester.pumpWidget(
    MaterialApp(
      home: StudentMarksScreen(
        authUidProvider: () => 'auth-student-1',
        dataSource: source,
      ),
    ),
  );
  // Let the identity FutureBuilder resolve and attach the marks subscription.
  await tester.pump();
  await tester.pump();
  await tester.pump();
}

void main() {
  testWidgets('renders corrected score and correction date from marks stream',
      (tester) async {
    final controller = StreamController<StudentMarksResult>.broadcast();
    addTearDown(controller.close);

    await _pumpScreen(tester, controller.stream);
    controller.add(StudentMarksResult(records: [
      _mark(
        createdAt: DateTime(2026, 12, 1, 9),
        updatedAt: DateTime(2026, 12, 2, 10),
      ),
    ], invalidRecordCount: 0));
    await tester.pump();

    expect(find.text('Algebra Test'), findsOneWidget);
    expect(find.text('8.0 / 10.0'), findsOneWidget);
    expect(find.textContaining('Corrected:'), findsOneWidget);
  });

  testWidgets('does not show correction indicator for a newly published mark',
      (tester) async {
    final controller = StreamController<List<MarkRecord>>.broadcast();
    addTearDown(controller.close);

    await _pumpScreen(tester, controller.stream);
    final createdAt = DateTime(2026, 12, 1, 9);
    controller.add([
      _mark(createdAt: createdAt, updatedAt: createdAt),
    ]);
    await tester.pump();

    expect(find.text('Algebra Test'), findsOneWidget);
    expect(find.text('8.0 / 10.0'), findsOneWidget);
    expect(find.textContaining('Corrected:'), findsNothing);
  });
}
