import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:school_system/config/theme.dart';
import 'package:school_system/data/models/attendance_record.dart';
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
        attendanceHistoryLoader: (studentId, courseId, className, section) async {
          loadedStudent = studentId;
          loadedCourse = courseId;
          loadedClass = className;
          loadedSection = section;
          return [
            record('2026-12-07', AttendanceStatus.present),
            record('2026-12-06', AttendanceStatus.absent),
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
    expect(find.text('Present: 1'), findsOneWidget);
    expect(find.text('Absent: 1'), findsOneWidget);
    expect(find.text('07/12/2026'), findsOneWidget);
    expect(find.text('06/12/2026'), findsOneWidget);
  });

  testWidgets('attendance history failure can be retried', (tester) async {
    var attempts = 0;

    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.lightTheme,
      home: StudentDetailScreen(
        studentData: student,
        classData: classData,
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
}
