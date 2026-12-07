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
  TeacherMarksResult marksResult,
) async {
  final source = TeacherMarksDataSource(
    watchMarks: ({
      required String courseId,
      required String className,
      required String section,
      required String assessmentId,
    }) =>
        Stream.value(marksResult),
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
  // Let the roster StreamBuilder receive its one-shot stream before interacting.
  await tester.pumpAndSettle();

  await tester.enterText(find.byType(TextField).first, 'Unit Test');
  await tester.pumpAndSettle();
  await tester.tap(find.text('Load existing marks'));
  // Loading the assessment creates a second StreamBuilder asynchronously.
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('explains that blank scores are left unchanged', (tester) async {
    final source = TeacherMarksDataSource(
      watchMarks: ({
        required String courseId,
        required String className,
        required String section,
        required String assessmentId,
      }) => const Stream<TeacherMarksResult>.empty(),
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
          }) => Stream.value([
            {
              'studentId': 'student-1',
              'studentName': 'Student One',
              'rollNumber': '08',
            },
          ]),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.text(
        'Only students with a score entered are saved. Blank scores are left unchanged.',
      ),
      findsOneWidget,
    );
    // The save action is below the roster in a scrollable form; build it before asserting.
    await tester.scrollUntilVisible(
      find.text('Save entered scores'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    expect(find.text('Save entered scores'), findsOneWidget);
  });

  testWidgets(
    'shows malformed-record warning while retaining valid student scores',
    (tester) async {
      await _openAssessment(
        tester,
        TeacherMarksResult(records: [_mark()], invalidRecordCount: 1),
      );
      await tester.pump();
      await tester.pump();

      expect(
        find.textContaining(
          '1 saved mark record(s) could not be displayed',
        ),
        findsOneWidget,
      );
      // The warning card can push the student row below the ListView viewport.
      // Scroll it into view before asserting the lazily-built row and score field.
      await tester.scrollUntilVisible(
        find.text('Student One'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      expect(find.text('Student One'), findsOneWidget);
      expect(find.text('Existing assessment loaded — edit scores and save your changes.'), findsOneWidget);

      final scoreFields = tester.widgetList<TextField>(find.byType(TextField));
      expect(scoreFields.any((field) => field.controller?.text == '8.0'), isTrue);
      expect(find.text('Load existing marks'), findsOneWidget);
    },
  );

  testWidgets('does not show malformed-record warning for clean assessment', (tester) async {
    await _openAssessment(
      tester,
      TeacherMarksResult(records: [_mark()], invalidRecordCount: 0),
    );
    await tester.pump();
    await tester.pump();

    expect(find.textContaining('saved mark record(s) could not be displayed'), findsNothing);
    // Student rows are lazily built and may sit below the assessment form.
    await tester.scrollUntilVisible(
      find.text('Student One'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    expect(find.text('Student One'), findsOneWidget);
    final scoreFields = tester.widgetList<TextField>(find.byType(TextField));
    expect(scoreFields.any((field) => field.controller?.text == '8.0'), isTrue);
  });

  testWidgets('shows warning count when every saved record is malformed', (tester) async {
    await _openAssessment(
      tester,
      TeacherMarksResult(records: const [], invalidRecordCount: 3),
    );
    await tester.pump();
    await tester.pump();

    expect(
      find.textContaining('3 saved mark record(s) could not be displayed'),
      findsOneWidget,
    );
    expect(find.text('No saved marks found for this assessment. Enter scores below.'), findsOneWidget);
  });

  testWidgets('retries the class roster after a stream failure', (tester) async {
    final rosterControllers = <StreamController<List<Map<String, dynamic>>>>[];
    Stream<List<Map<String, dynamic>>> watchRoster({
      required String courseId,
      required String className,
      required String section,
    }) {
      final controller = StreamController<List<Map<String, dynamic>>>.broadcast();
      rosterControllers.add(controller);
      return controller.stream;
    }

    addTearDown(() async {
      for (final controller in rosterControllers) {
        await controller.close();
      }
    });

    final source = TeacherMarksDataSource(
      watchMarks: ({
        required String courseId,
        required String className,
        required String section,
        required String assessmentId,
      }) => const Stream<TeacherMarksResult>.empty(),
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
          watchRoster: watchRoster,
        ),
      ),
    );
    await tester.pump();
    expect(rosterControllers, hasLength(1));

    rosterControllers.first.addError(StateError('temporary roster failure'));
    await tester.pump();
    expect(
      find.text('Roster access failed. Check teacher assignment and enrollment permissions.'),
      findsOneWidget,
    );
    expect(find.text('Retry roster'), findsOneWidget);

    await tester.tap(find.text('Retry roster'));
    await tester.pump();
    expect(rosterControllers, hasLength(2));

    rosterControllers[1].add([
      {
        'studentId': 'student-1',
        'studentName': 'Student One',
        'rollNumber': '08',
      },
    ]);
    await tester.pump();
    await tester.pumpAndSettle();

    expect(find.text('Student One'), findsOneWidget);
    expect(find.text('Roster access failed. Check teacher assignment and enrollment permissions.'), findsNothing);
  });
  testWidgets('changing class rebinds roster and clears previous student scores',
      (tester) async {
    final gradeEight = StreamController<List<Map<String, dynamic>>>.broadcast(
      sync: true,
    );
    final gradeNine = StreamController<List<Map<String, dynamic>>>.broadcast(
      sync: true,
    );
    final rosterStreams = <String, StreamController<List<Map<String, dynamic>>>>{
      'Grade 8': gradeEight,
      'Grade 9': gradeNine,
    };
    final requestedClasses = <String>[];
    Stream<List<Map<String, dynamic>>> watchRoster({
      required String courseId,
      required String className,
      required String section,
    }) {
      requestedClasses.add(className);
      return rosterStreams[className]!.stream;
    }

    final source = TeacherMarksDataSource(
      watchMarks: ({
        required String courseId,
        required String className,
        required String section,
        required String assessmentId,
      }) => const Stream<TeacherMarksResult>.empty(),
    );

    Widget app(Map<String, dynamic> classData) => MaterialApp(
          home: TeacherMarksScreen(
            classData: classData,
            teacherId: 'teacher-1',
            marksDataSource: source,
            watchRoster: watchRoster,
          ),
        );

    await tester.pumpWidget(app({
      'courseId': 'math',
      'class': 'Grade 8',
      'section': 'A',
    }));
    expect(requestedClasses, ['Grade 8']);
    gradeEight.add([
      {
        'studentId': 'student-old',
        'studentName': 'Old Class Student',
        'rollNumber': '08',
      },
    ]);
    await tester.pump();
    expect(find.text('Old Class Student'), findsOneWidget);

    await tester.pumpWidget(app({
      'courseId': 'science',
      'class': 'Grade 9',
      'section': 'B',
    }));
    await tester.pump();
    expect(requestedClasses, ['Grade 8', 'Grade 9']);
    expect(find.text('Old Class Student'), findsNothing);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    gradeNine.add([
      {
        'studentId': 'student-new',
        'studentName': 'New Class Student',
        'rollNumber': '09',
      },
    ]);
    await tester.pump();
    expect(find.text('New Class Student'), findsOneWidget);
    expect(find.text('Old Class Student'), findsNothing);

    await gradeEight.close();
    await gradeNine.close();
  });

}
