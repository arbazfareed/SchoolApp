import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:school_system/data/models/attendance_record.dart';
import 'package:school_system/presentation/screens/Student/Attendance/student_attendance_screen.dart';

AttendanceRecord _record(AttendanceStatus status) => AttendanceRecord(
      studentId: 'student-1',
      courseId: 'math',
      className: 'Grade 5',
      section: 'A',
      dateKey: '2026-12-12',
      status: status,
      markedBy: 'teacher-1',
      createdAt: DateTime(2026, 12, 12),
      updatedAt: DateTime(2026, 12, 12),
    );

void main() {
  testWidgets('refresh reloads attendance and updates the summary',
      (tester) async {
    var loads = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: StudentAttendanceScreen(
          authUid: 'auth-student-1',
          loadAttendance: (_) async {
            loads++;
            return [_record(
              loads == 1 ? AttendanceStatus.absent : AttendanceStatus.present,
            )];
          },
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(loads, 1);
    expect(find.text('0%'), findsOneWidget);

    await tester.tap(find.byTooltip('Refresh attendance'));
    await tester.pumpAndSettle();

    expect(loads, 2);
    expect(find.text('100%'), findsOneWidget);
    expect(find.text('0%'), findsNothing);
  });

  testWidgets('retry reloads attendance after an initial failure',
      (tester) async {
    var attempts = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: StudentAttendanceScreen(
          authUid: 'auth-student-1',
          loadAttendance: (_) async {
            attempts++;
            if (attempts == 1) throw StateError('temporary network failure');
            return [_record(AttendanceStatus.present)];
          },
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('temporary network failure'), findsOneWidget);
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();

    expect(attempts, 2);
    expect(find.text('100%'), findsOneWidget);
  });
}
