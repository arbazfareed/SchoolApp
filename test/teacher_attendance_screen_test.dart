import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:school_system/config/theme.dart';
import 'package:school_system/data/models/attendance_record.dart';
import 'package:school_system/presentation/screens/Teacher/Classes/teacher_attendance_screen.dart';

void main() {
  const classA = <String, dynamic>{
    'courseId': 'math',
    'class': 'Grade 6',
    'section': 'A',
  };
  const classB = <String, dynamic>{
    'courseId': 'science',
    'class': 'Grade 7',
    'section': 'B',
  };

  Widget app({
    required Map<String, dynamic> classData,
    required TeacherAttendanceRosterStreamFactory streamFactory,
    required TeacherAttendanceLoader attendanceLoader,
    TeacherAttendanceSaver? attendanceSaver,
    String? teacherId,
  }) =>
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: TeacherAttendanceScreen(
          classData: classData,
          rosterStreamFactory: streamFactory,
          existingAttendanceLoader: attendanceLoader,
          attendanceSaver: attendanceSaver,
          teacherId: teacherId,
        ),
      );

  Future<List<AttendanceRecord>> noSavedAttendance(
    String courseId,
    String className,
    String section,
    String dateKey,
  ) async =>
      <AttendanceRecord>[];

  testWidgets('changing class replaces the roster and clears previous students',
      (tester) async {
    final gradeSix = StreamController<List<Map<String, dynamic>>>.broadcast(
      sync: true,
    );
    final gradeSeven = StreamController<List<Map<String, dynamic>>>.broadcast(
      sync: true,
    );
    final streams = <String, StreamController<List<Map<String, dynamic>>>>{
      'Grade 6': gradeSix,
      'Grade 7': gradeSeven,
    };
    Stream<List<Map<String, dynamic>>> factory(
      String courseId,
      String className,
      String section,
    ) =>
        streams[className]!.stream;

    await tester.pumpWidget(app(
      classData: classA,
      streamFactory: factory,
      attendanceLoader: noSavedAttendance,
    ));
    gradeSix.add([
      {
        'studentId': 'student-old',
        'studentName': 'Old Class Student',
        'rollNumber': '06',
      },
    ]);
    await tester.pump();
    expect(find.text('Old Class Student'), findsOneWidget);

    await tester.pumpWidget(app(
      classData: classB,
      streamFactory: factory,
      attendanceLoader: noSavedAttendance,
    ));
    await tester.pump();
    expect(find.text('Old Class Student'), findsNothing);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    gradeSeven.add([
      {
        'studentId': 'student-new',
        'studentName': 'New Class Student',
        'rollNumber': '07',
      },
    ]);
    await tester.pump();
    expect(find.text('New Class Student'), findsOneWidget);
    expect(find.text('Old Class Student'), findsNothing);

    await gradeSix.close();
    await gradeSeven.close();
  });

  testWidgets('search filters visible students while status totals cover full roster',
      (tester) async {
    final roster = StreamController<List<Map<String, dynamic>>>.broadcast(
      sync: true,
    );
    Stream<List<Map<String, dynamic>>> factory(
      String courseId,
      String className,
      String section,
    ) => roster.stream;

    await tester.pumpWidget(app(
      classData: classA,
      streamFactory: factory,
      attendanceLoader: noSavedAttendance,
    ));
    roster.add([
      {
        'studentId': 'student-1',
        'studentName': 'Amina Khan',
        'rollNumber': '06-01',
      },
      {
        'studentId': 'student-2',
        'studentName': 'Bilal Ahmed',
        'rollNumber': '06-02',
      },
      {
        'studentId': 'student-3',
        'studentName': 'Sara Ali',
        'rollNumber': '06-03',
      },
    ]);
    await tester.pump();

    expect(find.text('Amina Khan'), findsOneWidget);
    expect(find.text('Present 0'), findsOneWidget);
    expect(find.text('Not marked 3'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Bilal Ahmed'),
      300,
      scrollable: find.byType(Scrollable).last,
    );
    expect(find.text('Bilal Ahmed'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Sara Ali'),
      300,
      scrollable: find.byType(Scrollable).last,
    );
    expect(find.text('Sara Ali'), findsOneWidget);

    await tester.enterText(
      find.byType(TextField).first,
      '06-02',
    );
    await tester.pump();

    expect(find.text('Bilal Ahmed'), findsOneWidget);
    expect(find.text('Amina Khan'), findsNothing);
    expect(find.text('Sara Ali'), findsNothing);
    // The totals describe the complete roster, not just the filtered rows.
    expect(find.text('Present 0'), findsOneWidget);
    expect(find.text('Not marked 3'), findsOneWidget);

    await tester.enterText(find.byType(TextField).first, 'not-a-student');
    await tester.pump();
    expect(find.text('No students match this search.'), findsOneWidget);

    await tester.tap(find.byTooltip('Clear search'));
    await tester.pump();
    expect(find.text('Amina Khan'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Bilal Ahmed'),
      300,
      scrollable: find.byType(Scrollable).last,
    );
    expect(find.text('Bilal Ahmed'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Sara Ali'),
      300,
      scrollable: find.byType(Scrollable).last,
    );
    expect(find.text('Sara Ali'), findsOneWidget);

    await roster.close();
  });

  testWidgets('loads existing note and saves edited per-student reason',
      (tester) async {
    final roster = StreamController<List<Map<String, dynamic>>>.broadcast(
      sync: true,
    );
    Stream<List<Map<String, dynamic>>> factory(
      String courseId,
      String className,
      String section,
    ) => roster.stream;

    final dateKey = AttendanceRecord.dateKeyFor(DateTime.now());
    Future<List<AttendanceRecord>> existing(
      String courseId,
      String className,
      String section,
      String requestedDate,
    ) async => [
      AttendanceRecord(
        studentId: 'student-note',
        courseId: courseId,
        className: className,
        section: section,
        dateKey: requestedDate,
        status: AttendanceStatus.absent,
        markedBy: 'teacher-1',
        createdAt: DateTime(2026, 1, 1),
        updatedAt: DateTime(2026, 1, 1),
        note: 'Parent reported illness',
      ),
    ];

    List<AttendanceRecord>? savedRecords;
    Future<void> save(List<AttendanceRecord> records) async {
      savedRecords = records;
    }

    await tester.pumpWidget(app(
      classData: classA,
      streamFactory: factory,
      attendanceLoader: existing,
      attendanceSaver: save,
      teacherId: 'teacher-1',
    ));
    roster.add([
      {
        'studentId': 'student-note',
        'studentName': 'Amina Khan',
        'rollNumber': '06-01',
      },
    ]);
    await tester.pumpAndSettle();

    final noteField = find.byType(TextField).last;
    expect(
      (tester.widget<TextField>(noteField).controller!).text,
      'Parent reported illness',
    );
    await tester.enterText(noteField, 'Parent confirmed fever');
    await tester.tap(find.text('Save Attendance'));
    await tester.pumpAndSettle();

    expect(savedRecords, isNotNull);
    expect(savedRecords, hasLength(1));
    expect(savedRecords!.single.studentId, 'student-note');
    expect(savedRecords!.single.note, 'Parent confirmed fever');
    expect(savedRecords!.single.status, AttendanceStatus.absent);
    expect(dateKey, isNotEmpty);

    await roster.close();
  });

  testWidgets('roster retry resets the failed snapshot and recovers',
      (tester) async {
    final first = StreamController<List<Map<String, dynamic>>>.broadcast(
      sync: true,
    );
    final second = StreamController<List<Map<String, dynamic>>>.broadcast(
      sync: true,
    );
    var creations = 0;
    Stream<List<Map<String, dynamic>>> factory(
      String courseId,
      String className,
      String section,
    ) {
      creations++;
      return creations == 1 ? first.stream : second.stream;
    }

    await tester.pumpWidget(app(
      classData: classA,
      streamFactory: factory,
      attendanceLoader: noSavedAttendance,
    ));
    first.addError(StateError('temporary roster failure'));
    await tester.pump();

    expect(
      find.text(
        'Could not load the enrolled student roster. Check your connection and class assignment, then retry.',
      ),
      findsOneWidget,
    );
    await tester.tap(find.text('Retry roster'));
    await tester.pump();
    expect(creations, 2);

    second.add([
      {
        'studentId': 'student-recovered',
        'studentName': 'Recovered Student',
        'rollNumber': '08',
      },
    ]);
    await tester.pump();
    expect(find.text('Recovered Student'), findsOneWidget);
    expect(find.text('Retry roster'), findsNothing);

    await first.close();
    await second.close();
  });
  testWidgets('new students remain unmarked and cannot be saved until selected',
      (tester) async {
    final roster = StreamController<List<Map<String, dynamic>>>.broadcast(sync: true);
    Stream<List<Map<String, dynamic>>> factory(String courseId, String className, String section) => roster.stream;
    var saveCalls = 0;
    Future<void> save(List<AttendanceRecord> records) async { saveCalls++; }

    await tester.pumpWidget(app(
      classData: classA,
      streamFactory: factory,
      attendanceLoader: noSavedAttendance,
      attendanceSaver: save,
      teacherId: 'teacher-1',
    ));
    roster.add([
      {'studentId': 'student-1', 'studentName': 'Amina Khan', 'rollNumber': '06-01'},
      {'studentId': 'student-2', 'studentName': 'Bilal Ahmed', 'rollNumber': '06-02'},
    ]);
    await tester.pumpAndSettle();

    expect(find.text('Not marked 2'), findsOneWidget);
    expect(find.text('Not marked'), findsNWidgets(2));
    final saveButton = tester.widget<ElevatedButton>(find.byWidgetPredicate((widget) => widget is ElevatedButton));
    expect(saveButton.onPressed, isNull);
    expect(saveCalls, 0);

    await tester.ensureVisible(find.text('PRESENT').first);
    await tester.tap(find.text('PRESENT').first);
    await tester.pump();
    expect(find.text('Not marked 1'), findsOneWidget);
    expect(tester.widget<ElevatedButton>(find.byWidgetPredicate((widget) => widget is ElevatedButton)).onPressed, isNull);

    await tester.ensureVisible(find.text('PRESENT').last);
    await tester.tap(find.text('PRESENT').last);
    await tester.pump();
    expect(find.text('Not marked 0'), findsOneWidget);
    expect(tester.widget<ElevatedButton>(find.byWidgetPredicate((widget) => widget is ElevatedButton)).onPressed, isNotNull);

    await tester.tap(find.text('Save Attendance'));
    await tester.pumpAndSettle();
    expect(saveCalls, 1);
    await roster.close();
  });


  testWidgets('saved attendance reloads with the same statuses and notes', (tester) async {
    final roster = StreamController<List<Map<String, dynamic>>>.broadcast(sync: true);
    Stream<List<Map<String, dynamic>>> factory(
      String courseId,
      String className,
      String section,
    ) => roster.stream;

    var persisted = <AttendanceRecord>[];
    var loadCalls = 0;
    Future<List<AttendanceRecord>> load(
      String courseId,
      String className,
      String section,
      String dateKey,
    ) async {
      loadCalls++;
      return persisted
          .where((record) =>
              record.courseId == courseId &&
              record.className == className &&
              record.section == section &&
              record.dateKey == dateKey)
          .toList();
    }

    Future<void> save(List<AttendanceRecord> records) async {
      persisted = List<AttendanceRecord>.from(records);
    }

    await tester.pumpWidget(app(
      classData: classA,
      streamFactory: factory,
      attendanceLoader: load,
      attendanceSaver: save,
      teacherId: 'teacher-1',
    ));
    roster.add([
      {
        'studentId': 'student-present',
        'studentName': 'Amina Khan',
        'rollNumber': '06-01',
      },
      {
        'studentId': 'student-absent',
        'studentName': 'Bilal Ahmed',
        'rollNumber': '06-02',
      },
    ]);
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('PRESENT').first);
    await tester.tap(find.text('PRESENT').first);
    await tester.pump();

    // The second student's row may be below the viewport on CI's screen size.
    await tester.scrollUntilVisible(
      find.text('Bilal Ahmed'),
      300,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.ensureVisible(find.text('ABSENT').last);
    await tester.tap(find.text('ABSENT').last);
    await tester.pump();

    final noteField = find.byType(TextField).last;
    await tester.ensureVisible(noteField);
    await tester.enterText(noteField, 'Reported sick');
    await tester.ensureVisible(find.text('Save Attendance'));
    await tester.tap(find.text('Save Attendance'));
    await tester.pumpAndSettle();

    expect(persisted, hasLength(2));
    expect(loadCalls, greaterThanOrEqualTo(2));
    expect(persisted.firstWhere((r) => r.studentId == 'student-present').status,
        AttendanceStatus.present);
    expect(persisted.firstWhere((r) => r.studentId == 'student-absent').status,
        AttendanceStatus.absent);
    expect(persisted.firstWhere((r) => r.studentId == 'student-absent').note,
        'Reported sick');
    expect(find.text('2 saved'), findsOneWidget);
    expect(find.text('Present 1'), findsOneWidget);
    expect(find.text('Absent 1'), findsOneWidget);
    expect(
      tester.widget<ChoiceChip>(
        find.ancestor(
          of: find.text('PRESENT').first,
          matching: find.byType(ChoiceChip),
        ).first,
      ).selected,
      isTrue,
    );
    await roster.close();
  });

}
