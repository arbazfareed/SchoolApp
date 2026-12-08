import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:school_system/config/theme.dart';
import 'package:school_system/data/models/mark_record.dart';
import 'package:school_system/presentation/screens/Teacher/Classes/teacher_class_assessment_report_screen.dart';

MarkRecord mark({
  required String studentId,
  required String assessmentId,
  required String title,
  required String type,
  required double score,
  required double maxScore,
  required DateTime date,
}) {
  return MarkRecord(
    id: '${studentId}_${assessmentId}',
    studentId: studentId,
    courseId: 'math',
    className: 'Grade 6',
    section: 'A',
    assessmentId: assessmentId,
    assessmentTitle: title,
    assessmentType: type,
    teacherId: 'teacher-1',
    score: score,
    maxScore: maxScore,
    date: date,
    createdAt: date,
    updatedAt: date,
  );
}

void main() {
  const classData = <String, dynamic>{
    'courseId': 'math',
    'class': 'Grade 6',
    'section': 'A',
  };

  Widget app(TeacherClassAssessmentReportLoader loader) => MaterialApp(
        theme: AppTheme.lightTheme,
        home: TeacherClassAssessmentReportScreen(
          classData: classData,
          reportLoader: loader,
        ),
      );

  testWidgets('groups class results by assessment and calculates averages',
      (tester) async {
    DateTime? requestedStart;
    DateTime? requestedEnd;
    String? requestedCourse;
    String? requestedClass;
    String? requestedSection;
    await tester.pumpWidget(app(({
      required courseId,
      required className,
      required section,
      required start,
      required end,
    }) async {
      requestedStart = start;
      requestedEnd = end;
      requestedCourse = courseId;
      requestedClass = className;
      requestedSection = section;
      return [
        mark(
          studentId: 'student-1',
          assessmentId: 'quiz-1',
          title: 'Fractions Quiz',
          type: 'Quiz',
          score: 80,
          maxScore: 100,
          date: DateTime(2026, 12, 7),
        ),
        mark(
          studentId: 'student-2',
          assessmentId: 'quiz-1',
          title: 'Fractions Quiz',
          type: 'Quiz',
          score: 90,
          maxScore: 100,
          date: DateTime(2026, 12, 7),
        ),
        mark(
          studentId: 'student-3',
          assessmentId: 'exam-1',
          title: 'Term Exam',
          type: 'Exam',
          score: 70,
          maxScore: 100,
          date: DateTime(2026, 12, 6),
        ),
      ];
    }));
    await tester.pumpAndSettle();

    expect(find.text('2 assessment(s) • 3 student result(s)'), findsOneWidget);
    expect(find.text('Class average'), findsOneWidget);
    expect(find.text('80.0%'), findsNWidgets(2));
    expect(find.text('Student performance summary'), findsOneWidget);
    expect(find.text('student-1'), findsOneWidget);
    expect(find.text('student-2'), findsOneWidget);
    expect(find.text('student-3'), findsOneWidget);
    expect(find.text('90.0%'), findsOneWidget);
    expect(find.text('70.0%'), findsOneWidget);
    expect(find.text('1 assessment result(s)'), findsNWidgets(3));
    // Assessment cards are below the new per-student summary in a lazy ListView.
    // Scroll them into the widget tree before asserting their titles.
    expect(requestedCourse, 'math');
    expect(requestedClass, 'Grade 6');
    expect(requestedSection, 'A');
    expect(requestedStart, isNotNull);
    expect(requestedEnd, isNotNull);
    expect(requestedEnd!.difference(requestedStart!).inDays, 29);

    final reportList = find.byType(Scrollable).last;
    await tester.scrollUntilVisible(
      find.text('Fractions Quiz'),
      250,
      scrollable: reportList,
    );
    await tester.pumpAndSettle();
    expect(find.text('Fractions Quiz'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Term Exam'),
      200,
      scrollable: reportList,
    );
    await tester.pumpAndSettle();
    expect(find.text('Term Exam'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Fractions Quiz'),
      200,
      scrollable: reportList,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Fractions Quiz'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Student ID: student-1'),
      200,
      scrollable: reportList,
    );
    await tester.pumpAndSettle();
    expect(find.text('Student ID: student-1'), findsOneWidget);
    expect(find.text('Student ID: student-2'), findsOneWidget);
  });

  testWidgets('shows empty state when no class assessment results exist',
      (tester) async {
    await tester.pumpWidget(app(({
      required courseId,
      required className,
      required section,
      required start,
      required end,
    }) async => <MarkRecord>[]));
    await tester.pumpAndSettle();

    expect(
      find.text('No assessment results were found for this class and date range.'),
      findsOneWidget,
    );
  });

  testWidgets('retries a failed class assessment report', (tester) async {
    var attempts = 0;
    await tester.pumpWidget(app(({
      required courseId,
      required className,
      required section,
      required start,
      required end,
    }) async {
      attempts++;
      if (attempts == 1) throw StateError('temporary failure');
      return [
        mark(
          studentId: 'student-1',
          assessmentId: 'quiz-1',
          title: 'Fractions Quiz',
          type: 'Quiz',
          score: 80,
          maxScore: 100,
          date: DateTime(2026, 12, 7),
        ),
      ];
    }));
    await tester.pumpAndSettle();

    expect(find.textContaining('Class assessment results could not be loaded'), findsOneWidget);
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();

    expect(attempts, 2);
    expect(find.text('1 assessment(s) • 1 student result(s)'), findsOneWidget);
  });
}
