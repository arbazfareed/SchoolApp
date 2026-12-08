import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:school_system/config/theme.dart';
import 'package:school_system/data/models/attendance_record.dart';
import 'package:school_system/presentation/screens/Teacher/Classes/teacher_class_attendance_report_screen.dart';

AttendanceRecord record({
  required String studentId,
  required String dateKey,
  required AttendanceStatus status,
}) {
  final date = DateTime.parse(dateKey);
  return AttendanceRecord(
    studentId: studentId,
    courseId: 'math',
    className: 'Grade 6',
    section: 'A',
    dateKey: dateKey,
    status: status,
    markedBy: 'teacher-1',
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

  Widget app(TeacherClassAttendanceReportLoader loader) => MaterialApp(
        theme: AppTheme.lightTheme,
        home: TeacherClassAttendanceReportScreen(
          classData: classData,
          reportLoader: loader,
        ),
      );

  testWidgets('shows date-range class attendance summary and records',
      (tester) async {
    DateTime? requestedStart;
    DateTime? requestedEnd;
    String? requestedCourse;
    await tester.pumpWidget(app(({
      required className,
      required section,
      required start,
      required end,
      required courseId,
    }) async {
      requestedStart = start;
      requestedEnd = end;
      requestedCourse = courseId;
      return [
        record(studentId: 'student-1', dateKey: '2026-12-07', status: AttendanceStatus.present),
        record(studentId: 'student-2', dateKey: '2026-12-06', status: AttendanceStatus.absent),
        record(studentId: 'student-3', dateKey: '2026-12-05', status: AttendanceStatus.late),
        record(studentId: 'student-4', dateKey: '2026-12-04', status: AttendanceStatus.excused),
        record(studentId: 'student-1', dateKey: '2026-12-03', status: AttendanceStatus.absent),
        record(studentId: 'student-1', dateKey: '2026-12-02', status: AttendanceStatus.excused),
      ];
    }));
    await tester.pumpAndSettle();

    expect(find.text('6 attendance record(s)'), findsOneWidget);
    expect(find.text('Present: 1'), findsOneWidget);
    expect(find.text('Absent: 2'), findsOneWidget);
    expect(find.text('Late: 1'), findsOneWidget);
    expect(find.text('Excused: 2'), findsOneWidget);

    // The student summary is rendered before the detailed records. Verify it
    // while it is in the viewport, before scrolling to lazily built record rows.
    expect(find.text('Student attendance summary'), findsOneWidget);
    expect(find.text('student-1'), findsOneWidget);
    expect(find.text('50.0%'), findsOneWidget);
    expect(find.textContaining('Present: 1 • Late: 0 • Absent: 1 • Excused: 1'), findsOneWidget);

    // ListView builds off-screen record rows lazily, so scroll until the
    // matching rows exist instead of calling ensureVisible on an unbuilt row.
    final reportList = find.byType(Scrollable).last;
    await tester.scrollUntilVisible(
      find.text('Student ID: student-1'),
      250,
      scrollable: reportList,
    );
    await tester.pumpAndSettle();
    expect(find.text('Student ID: student-1'), findsNWidgets(3));

    await tester.scrollUntilVisible(
      find.text('Student ID: student-4'),
      250,
      scrollable: reportList,
    );
    await tester.pumpAndSettle();
    expect(find.text('Student ID: student-4'), findsOneWidget);
    expect(requestedCourse, 'math');
    expect(requestedStart, isNotNull);
    expect(requestedEnd, isNotNull);
    expect(requestedEnd!.difference(requestedStart!).inDays, 29);
  });

  testWidgets('shows empty state when no class records exist', (tester) async {
    await tester.pumpWidget(app(({
      required className,
      required section,
      required start,
      required end,
      required courseId,
    }) async => <AttendanceRecord>[]));
    await tester.pumpAndSettle();

    expect(
      find.text('No attendance records were found for this class and date range.'),
      findsOneWidget,
    );
  });

  testWidgets('retries a failed class attendance report', (tester) async {
    var attempts = 0;
    await tester.pumpWidget(app(({
      required className,
      required section,
      required start,
      required end,
      required courseId,
    }) async {
      attempts++;
      if (attempts == 1) throw StateError('temporary failure');
      return [
        record(studentId: 'student-1', dateKey: '2026-12-07', status: AttendanceStatus.present),
      ];
    }));
    await tester.pumpAndSettle();

    expect(find.textContaining('Class attendance could not be loaded'), findsOneWidget);
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();

    expect(attempts, 2);
    expect(find.text('1 attendance record(s)'), findsOneWidget);
  });
}
