import 'package:cloud_firestore/cloud_firestore.dart';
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

  testWidgets('monthly history expands to show each dated attendance record',
      (tester) async {
    AttendanceRecord record({
      required String dateKey,
      required String courseId,
      required AttendanceStatus status,
      String? note,
    }) =>
        AttendanceRecord(
          studentId: 'student-1',
          courseId: courseId,
          className: 'Grade 5',
          section: 'A',
          dateKey: dateKey,
          status: status,
          markedBy: 'teacher-1',
          createdAt: DateTime(2026, 12, 10),
          updatedAt: DateTime(2026, 12, 10),
          note: note,
        );

    await tester.pumpWidget(MaterialApp(
      home: StudentAttendanceScreen(
        authUid: 'auth-student-1',
        loadAttendance: (_) async => [
          record(
            dateKey: '2026-12-12',
            courseId: 'math',
            status: AttendanceStatus.present,
          ),
          record(
            dateKey: '2026-12-11',
            courseId: 'science',
            status: AttendanceStatus.late,
            note: 'Arrived after assembly',
          ),
          record(
            dateKey: '2026-12-10',
            courseId: 'english',
            status: AttendanceStatus.excused,
          ),
        ],
      ),
    ));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Monthly'));
    await tester.pumpAndSettle();

    expect(find.text('December 2026'), findsOneWidget);
    expect(find.text('2026-12-12'), findsOneWidget);
    // Each status is shown once in the filter chip and once in its daily row.
    expect(find.text('Present'), findsNWidgets(2));
    expect(find.text('2026-12-11'), findsOneWidget);
    expect(find.text('Late'), findsNWidgets(2));
    expect(find.text('Arrived after assembly'), findsOneWidget);
    expect(find.text('2026-12-10'), findsOneWidget);
    expect(find.text('Excused'), findsNWidgets(2));
    expect(find.textContaining('math • Grade 5/A'), findsOneWidget);
  });

  testWidgets('monthly status filter limits daily rows without changing totals',
      (tester) async {
    AttendanceRecord record(String dateKey, AttendanceStatus status) =>
        AttendanceRecord(
          studentId: 'student-1',
          courseId: 'math',
          className: 'Grade 5',
          section: 'A',
          dateKey: dateKey,
          status: status,
          markedBy: 'teacher-1',
          createdAt: DateTime(2026, 12, 10),
          updatedAt: DateTime(2026, 12, 10),
        );

    await tester.pumpWidget(MaterialApp(
      home: StudentAttendanceScreen(
        authUid: 'auth-student-1',
        loadAttendance: (_) async => [
          record('2026-12-12', AttendanceStatus.present),
          record('2026-12-11', AttendanceStatus.late),
          record('2026-12-10', AttendanceStatus.absent),
          record('2026-12-09', AttendanceStatus.excused),
        ],
      ),
    ));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Monthly'));
    await tester.pumpAndSettle();
    expect(find.text('December 2026'), findsOneWidget);
    expect(find.textContaining('67% • 2 of 3 non-excused records'), findsOneWidget);

    await tester.tap(find.widgetWithText(ChoiceChip, 'Late'));
    await tester.pumpAndSettle();

    expect(find.text('2026-12-11'), findsOneWidget);
    // "Late" remains visible in the selected filter chip and daily row.
    expect(find.text('Late'), findsNWidgets(2));
    expect(find.text('2026-12-12'), findsNothing);
    expect(find.text('2026-12-10'), findsNothing);
    expect(find.text('2026-12-09'), findsNothing);
    expect(find.textContaining('67% • 2 of 3 non-excused records'), findsOneWidget);

    await tester.tap(find.widgetWithText(ChoiceChip, 'All'));
    await tester.pumpAndSettle();
    expect(find.text('2026-12-12'), findsOneWidget);
    expect(find.text('2026-12-10'), findsOneWidget);
    expect(find.text('2026-12-09'), findsOneWidget);
  });

  testWidgets('unlinked student sees the exact admin linking steps', (tester) async {
    const message =
        'This login is not linked to a school student record yet. Ask the administrator to open Manage Students, edit your school student record, choose “Link student login account”, select your login account, and save. Then return here and tap Retry.';
    await tester.pumpWidget(
      MaterialApp(
        home: StudentAttendanceScreen(
          authUid: 'auth-student-unlinked',
          loadAttendance: (_) async => throw StateError(message),
        ),
      ),
    );
    await tester.pumpAndSettle();
  
    expect(find.textContaining('Manage Students'), findsOneWidget);
    expect(find.textContaining('Link student login account'), findsOneWidget);
    expect(find.text('Retry'), findsOneWidget);
  });
  testWidgets('permission errors are not mislabeled as internet failures',
      (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: StudentAttendanceScreen(
        authUid: 'auth-student-1',
        loadAttendance: (_) async => throw FirebaseException(
          plugin: 'cloud_firestore',
          code: 'permission-denied',
          message: 'Missing or insufficient permissions.',
        ),
      ),
    ));
    await tester.pumpAndSettle();

    expect(find.textContaining('security rules'), findsOneWidget);
    expect(find.textContaining('permission-denied'), findsOneWidget);
    expect(find.textContaining('Check your connection'), findsNothing);
    expect(find.text('Retry'), findsOneWidget);
  });

  testWidgets('missing Firestore index is explained distinctly',
      (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: StudentAttendanceScreen(
        authUid: 'auth-student-1',
        loadAttendance: (_) async => throw FirebaseException(
          plugin: 'cloud_firestore',
          code: 'failed-precondition',
          message: 'The query requires an index.',
        ),
      ),
    ));
    await tester.pumpAndSettle();

    expect(find.textContaining('required Firestore index'), findsOneWidget);
    expect(find.textContaining('failed-precondition'), findsOneWidget);
    expect(find.textContaining('Check your connection'), findsNothing);
  });

  testWidgets('only transient service errors suggest checking connection',
      (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: StudentAttendanceScreen(
        authUid: 'auth-student-1',
        loadAttendance: (_) async => throw FirebaseException(
          plugin: 'cloud_firestore',
          code: 'unavailable',
          message: 'Service unavailable.',
        ),
      ),
    ));
    await tester.pumpAndSettle();

    expect(find.textContaining('temporarily unavailable'), findsOneWidget);
    expect(find.textContaining('Check your connection'), findsOneWidget);
  });

}
