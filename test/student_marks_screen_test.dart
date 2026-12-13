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
    controller.add(StudentMarksResult(
      records: [
        _mark(
          createdAt: DateTime(2026, 12, 1, 9),
          updatedAt: DateTime(2026, 12, 2, 10),
        ),
      ],
      invalidRecordCount: 0,
    ));
    await tester.pump();

    expect(find.text('Algebra Test'), findsOneWidget);
    expect(find.text('8.0 / 10.0'), findsOneWidget);
    expect(find.textContaining('Corrected:'), findsOneWidget);
  });

  testWidgets('does not show correction indicator for a newly published mark',
      (tester) async {
    final controller = StreamController<StudentMarksResult>.broadcast();
    addTearDown(controller.close);

    await _pumpScreen(tester, controller.stream);
    final createdAt = DateTime(2026, 12, 1, 9);
    controller.add(StudentMarksResult(
      records: [_mark(createdAt: createdAt, updatedAt: createdAt)],
      invalidRecordCount: 0,
    ));
    await tester.pump();

    expect(find.text('Algebra Test'), findsOneWidget);
    expect(find.text('8.0 / 10.0'), findsOneWidget);
    expect(find.textContaining('Corrected:'), findsNothing);
  });

  testWidgets(
      'keeps valid marks and accurate totals visible alongside invalid warning',
      (tester) async {
    final controller = StreamController<StudentMarksResult>.broadcast();
    addTearDown(controller.close);

    await _pumpScreen(tester, controller.stream);
    controller.add(StudentMarksResult(
      records: [
        _mark(
          createdAt: DateTime(2026, 12, 1, 9),
          updatedAt: DateTime(2026, 12, 1, 9),
        ),
      ],
      invalidRecordCount: 1,
    ));
    await tester.pump();

    expect(find.text('1 mark could not be displayed'), findsOneWidget);
    expect(find.text('Algebra Test'), findsOneWidget);
    expect(find.text('8.0 / 10.0'), findsOneWidget);
    expect(find.text('Overall score'), findsOneWidget);
    // The percentage is intentionally rendered in both the summary and chart.
    expect(find.text('80.0%'), findsNWidgets(2));
    expect(find.text('No marks published yet.'), findsNothing);
  });

  testWidgets('warns when malformed marks are omitted, including when none remain',
      (tester) async {
    final controller = StreamController<StudentMarksResult>.broadcast();
    addTearDown(controller.close);

    await _pumpScreen(tester, controller.stream);
    controller.add(const StudentMarksResult(
      records: [],
      invalidRecordCount: 2,
    ));
    await tester.pump();

    expect(find.text('2 marks could not be displayed'), findsOneWidget);
    expect(find.textContaining('incomplete or invalid'), findsOneWidget);
    expect(find.text('No marks published yet.'), findsNothing);
    expect(find.text('Overall score'), findsNothing);
  });

  testWidgets('refresh button reconnects to the student marks stream',
      (tester) async {
    final controllers = <StreamController<StudentMarksResult>>[];
    var watchCalls = 0;
    final source = StudentMarksDataSource(
      resolveStudentId: (_) async => 'student-1',
      watchMarks: (_) {
        watchCalls++;
        final controller = StreamController<StudentMarksResult>.broadcast();
        controllers.add(controller);
        return controller.stream;
      },
    );
    addTearDown(() async {
      for (final controller in controllers) {
        await controller.close();
      }
    });

    await tester.pumpWidget(
      MaterialApp(
        home: StudentMarksScreen(
          authUidProvider: () => 'auth-student-1',
          dataSource: source,
        ),
      ),
    );
    await tester.pump();
    await tester.pump();
    await tester.pump();
    expect(watchCalls, 1);

    controllers.first.add(StudentMarksResult(
      records: [
        _mark(
          createdAt: DateTime(2026, 12, 1, 9),
          updatedAt: DateTime(2026, 12, 1, 9),
        ),
      ],
      invalidRecordCount: 0,
    ));
    await tester.pump();
    expect(find.text('Algebra Test'), findsOneWidget);

    await tester.tap(find.byTooltip('Refresh marks'));
    await tester.pump();
    expect(watchCalls, 2);
    // StreamBuilder keeps the last snapshot visible until the new listener emits.
    expect(find.text('Algebra Test'), findsOneWidget);

    controllers.last.add(const StudentMarksResult(
      records: [],
      invalidRecordCount: 0,
    ));
    await tester.pump();
    expect(find.text('No marks published yet.'), findsOneWidget);
  });

}
