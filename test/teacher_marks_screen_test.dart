import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:school_system/data/models/mark_record.dart';
import 'package:school_system/data/models/teacher_marks_result.dart';
import 'package:school_system/data/utils/teacher_marks_data_source.dart';
import 'package:school_system/presentation/screens/Teacher/Marks/teacher_marks_screen.dart';

MarkRecord _mark() => MarkRecord(
      id: 'mark-1',
      studentId: 'student-1',
      courseId: 'math',
      className: 'Grade 8',
      section: 'A',
      assessmentId: 'unit-test',
      assessmentTitle: 'Unit Test',
      assessmentType: 'Exam',
      teacherId: 'teacher-1',
      score: 8,
      maxScore: 10,
      date: DateTime(2026, 12, 1),
      createdAt: DateTime(2026, 12, 1),
      updatedAt: DateTime(2026, 12, 1),
    );

Future<void> _openAssessment(
  WidgetTester tester,
  Stream<TeacherMarksResult> marksStream,
) async {
  final source = TeacherMarksDataSource(
    watchMarks: ({
      required String courseId,
      required String className,
      required String section,
      required String assessmentId,
    }) =>
        marksStream,
  );

  await tester.pumpWidget(
    MaterialApp(
      home: TeacherMarksScreen(
        classData: {
          'courseId': 'math',
          'class': 'Grade 8',
          'section': 'A',
        },
        teacherId: 'teacher-1',
        marksDataSource: source,
        watchRoster: ({
          required String courseId,
          required String className,
          required String section,
        }) =>
            Stream.value([
          {
            'studentId': 'student-1',
            'studentName': 'Student One',
            'rollNumber': '08',
          },
        ]),
      ),
    ),
  );
  await tester.pump();
  await tester.pump();

  await tester.enterText(find.byType(TextField).first, 'Unit Test');
  await tester.tap(find.text('Load existing marks'));
  await tester.pump();
}

void main() {
  testWidgets(
    'shows malformed-record warning while retaining valid student scores',
    (tester) async {
      final marks = StreamController<TeacherMarksResult>.broadcast();
      addTearDown(marks.close);

      await _openAssessment(tester, marks.stream);
      marks.add(TeacherMarksResult(
        records: [_mark()],
        invalidRecordCount: 1,
      ));
      await tester.pump();
      await tester.pump();

      expect(
        find.textContaining(
          '1 saved mark record(s) could not be displayed',
        ),
        findsOneWidget,
      );
      expect(find.text('Student One'), findsOneWidget);
      expect(find.text('Existing assessment loaded — edit scores and save your changes.'), findsOneWidget);

      final scoreFields = tester.widgetList<TextField>(find.byType(TextField));
      expect(scoreFields.any((field) => field.controller?.text == '8.0'), isTrue);
      expect(find.text('Load existing marks'), findsOneWidget);
    },
  );

  testWidgets('does not show malformed-record warning for clean assessment', (tester) async {
    final marks = StreamController<TeacherMarksResult>.broadcast();
    addTearDown(marks.close);

    await _openAssessment(tester, marks.stream);
    marks.add(TeacherMarksResult(records: [_mark()], invalidRecordCount: 0));
    await tester.pump();
    await tester.pump();

    expect(find.textContaining('saved mark record(s) could not be displayed'), findsNothing);
    expect(find.text('Student One'), findsOneWidget);
    final scoreFields = tester.widgetList<TextField>(find.byType(TextField));
    expect(scoreFields.any((field) => field.controller?.text == '8.0'), isTrue);
  });

  testWidgets('shows warning count when every saved record is malformed', (tester) async {
    final marks = StreamController<TeacherMarksResult>.broadcast();
    addTearDown(marks.close);

    await _openAssessment(tester, marks.stream);
    marks.add(TeacherMarksResult(records: const [], invalidRecordCount: 3));
    await tester.pump();
    await tester.pump();

    expect(
      find.textContaining('3 saved mark record(s) could not be displayed'),
      findsOneWidget,
    );
    expect(find.text('No saved marks found for this assessment. Enter scores below.'), findsOneWidget);
  });
}
