import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:school_system/config/theme.dart';
import 'package:school_system/data/models/attendance_record.dart';
import 'package:school_system/data/models/mark_record.dart';
import 'package:school_system/presentation/screens/Teacher/Classes/student_detail_screen.dart';

void main() {
  const student = <String, dynamic>{
    'id': 'student-1',
    'name': 'Ayesha Khan',
    'rollNo': '06',
  };
  const classData = <String, dynamic>{
    'courseId': 'math',
    'class': 'Grade 8',
    'section': 'A',
    'subject': 'Mathematics',
  };

  AttendanceRecord record(String date, AttendanceStatus status) =>
      AttendanceRecord(
        studentId: 'student-1',
        courseId: 'math',
        className: 'Grade 8',
        section: 'A',
        dateKey: date,
        status: status,
        markedBy: 'teacher-1',
        createdAt: DateTime(2026, 12, 1),
        updatedAt: DateTime(2026, 12, 1),
      );

  MarkRecord mark({
    required String title,
    required double score,
    required double maxScore,
    DateTime? date,
  }) =>
      MarkRecord(
        id: title,
        studentId: 'student-1',
        courseId: 'math',
        className: 'Grade 8',
        section: 'A',
        assessmentId: title,
        assessmentTitle: title,
        assessmentType: 'Quiz',
        teacherId: 'teacher-1',
        score: score,
        maxScore: maxScore,
        date: date ?? DateTime(2026, 12, 7),
        createdAt: date ?? DateTime(2026, 12, 7),
        updatedAt: date ?? DateTime(2026, 12, 7),
      );

  testWidgets('shows attendance summary and recent records for this class',
      (tester) async {
    String? loadedStudent;
    String? loadedCourse;
    String? loadedClass;
    String? loadedSection;

    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.lightTheme,
      home: StudentDetailScreen(
        studentData: student,
        classData: classData,
        contactPhoneLoader: (_, __, ___, ____) async => '+92 300 1234567',
        assessmentMarksStream: Stream.value([
          mark(title: 'Unit Test', score: 18, maxScore: 20),
          mark(title: 'Quiz 1', score: 8, maxScore: 10,
              date: DateTime(2026, 12, 6)),
          mark(title: 'Midterm', score: 15, maxScore: 20,
              date: DateTime(2026, 12, 5)),
        ]),
        attendanceHistoryLoader: (studentId, courseId, className, section) async {
          loadedStudent = studentId;
          loadedCourse = courseId;
          loadedClass = className;
          loadedSection = section;
          return [
            record('2026-12-07', AttendanceStatus.present),
            record('2026-12-06', AttendanceStatus.absent),
            record('2026-12-05', AttendanceStatus.late),
            record('2026-12-04', AttendanceStatus.excused),
            record('2026-11-30', AttendanceStatus.present),
            record('2026-11-29', AttendanceStatus.absent),
          ];
        },
      ),
    ));
    await tester.pumpAndSettle();

    expect(loadedStudent, 'student-1');
    expect(loadedCourse, 'math');
    expect(loadedClass, 'Grade 8');
    expect(loadedSection, 'A');
    expect(find.text('Attendance history'), findsOneWidget);
    expect(find.text('Present: 2'), findsOneWidget);
    expect(find.text('Absent: 2'), findsOneWidget);
    expect(find.text('Late: 1'), findsOneWidget);
    expect(find.text('Excused: 1'), findsOneWidget);
    expect(find.text('Attendance rate: 60.0%'), findsOneWidget);
    expect(find.text('3 attended out of 5 eligible days; 1 excused day excluded.'), findsOneWidget);
    expect(find.text('Monthly attendance trend'), findsOneWidget);
    expect(find.text('December 2026'), findsOneWidget);
    expect(find.text('November 2026'), findsOneWidget);
    expect(find.text('66.7% (2/3)'), findsOneWidget);
    expect(find.text('50.0% (1/2)'), findsOneWidget);
    expect(find.text('07/12/2026'), findsOneWidget);
    expect(find.text('06/12/2026'), findsOneWidget);
    expect(find.text('Saved contact'), findsOneWidget);
    expect(find.text('+92 300 1234567'), findsOneWidget);
    expect(find.text('Call contact'), findsOneWidget);
    expect(find.text('Message'), findsOneWidget);
    expect(find.text('Assessment results'), findsOneWidget);
    expect(find.text('Assessment performance trend'), findsOneWidget);
    expect(find.text('Unit Test'), findsNWidgets(2));
    expect(find.text('Midterm'), findsNWidgets(2));
    expect(find.text('18 / 20'), findsOneWidget);
    expect(find.text('90.0%'), findsNWidgets(2));
    expect(find.text('75.0%'), findsNWidgets(2));
    expect(find.text('Average: 81.7%'), findsOneWidget);
    expect(tester.getTopLeft(find.text('Unit Test').first).dy,
        lessThan(tester.getTopLeft(find.text('Quiz 1').first).dy));
    expect(tester.getTopLeft(find.text('Quiz 1').first).dy,
        lessThan(tester.getTopLeft(find.text('Midterm').first).dy));
  });

  testWidgets('attendance history failure can be retried', (tester) async {
    var attempts = 0;

    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.lightTheme,
      home: StudentDetailScreen(
        studentData: student,
        classData: classData,
        contactPhoneLoader: (_, __, ___, ____) async => null,
        assessmentMarksStream: Stream.value([
          mark(title: 'Quiz 1', score: 8, maxScore: 10),
        ]),
        attendanceHistoryLoader: (_, __, ___, ____) async {
          attempts++;
          if (attempts == 1) throw StateError('temporary failure');
          return [record('2026-12-07', AttendanceStatus.present)];
        },
      ),
    ));
    await tester.pumpAndSettle();

    expect(find.text('Attendance history could not be loaded. Please retry.'),
        findsOneWidget);
    expect(find.text('Retry'), findsOneWidget);

    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();

    expect(attempts, 2);
    expect(find.text('Present: 1'), findsOneWidget);
    expect(find.text('Retry'), findsNothing);
  });
  testWidgets('contact phone load failure can be retried', (tester) async {
    var attempts = 0;
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.lightTheme,
      home: StudentDetailScreen(
        studentData: student,
        classData: classData,
        assessmentMarksStream: Stream.value(const <MarkRecord>[]),
        attendanceHistoryLoader: (_, __, ___, ____) async => const [],
        contactPhoneLoader: (_, __, ___, ____) async {
          attempts++;
          if (attempts == 1) throw StateError('temporary failure');
          return '+92 300 7654321';
        },
      ),
    ));
    await tester.pumpAndSettle();

    expect(find.text('Saved contact could not be loaded. Please retry.'),
        findsOneWidget);
    final retry = find.descendant(
      of: find.ancestor(
        of: find.text('Saved contact'),
        matching: find.byType(Card),
      ).first,
      matching: find.text('Retry'),
    );
    await tester.ensureVisible(retry);
    await tester.tap(retry);
    await tester.pumpAndSettle();

    expect(attempts, 2);
    expect(find.text('+92 300 7654321'), findsOneWidget);
    expect(find.text('Call contact'), findsOneWidget);
  });

}
