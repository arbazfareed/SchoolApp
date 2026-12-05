import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:school_system/data/models/attendance_record.dart';
import 'package:school_system/presentation/screens/Admin/Dashboard/admin_dashboard_daily_attendance.dart';

class _FakeDailyAttendanceSource
    implements AdminDashboardDailyAttendanceSource {
  _FakeDailyAttendanceSource(this.responses, this.rows, {this.outsideCount = 0});

  final List<Stream<Map<String, List<String>>>> responses;
  final Map<String, AdminClassDailyAttendance> rows;
  final int outsideCount;
  int outsideCountCalls = 0;
  int watchCalls = 0;
  int loadCalls = 0;
  String? lastDateKey;

  @override
  Stream<Map<String, List<String>>> watchClasses() =>
      responses[watchCalls++];

  @override
  Future<AdminClassDailyAttendance> loadOutsideActiveClassAttendance({
    required String dateKey,
    required Map<String, AdminClassDailyAttendance> summaries,
  }) async {
    outsideCountCalls++;
    final records = List.generate(outsideCount, (index) => _record(
      studentId: 'outside-${index + 1}',
      className: 'Legacy Class',
      section: 'Unconfigured',
      status: index.isEven ? AttendanceStatus.present : AttendanceStatus.absent,
    ));
    return AdminClassDailyAttendance(
      records: records,
      studentNames: const {'outside-1': 'Sara Ali'},
    );
  }

  @override
  Future<Map<String, AdminClassDailyAttendance>> loadForDate({
    required String dateKey,
    required Iterable<String> classNames,
  }) async {
    loadCalls++;
    lastDateKey = dateKey;
    return rows;
  }
}

AttendanceRecord _record({
  required String studentId,
  required String className,
  required String section,
  required AttendanceStatus status,
}) {
  final timestamp = DateTime(2026, 12, 5, 8);
  return AttendanceRecord(
    studentId: studentId,
    courseId: 'math',
    className: className,
    section: section,
    dateKey: '2026-12-05',
    status: status,
    markedBy: 'teacher-1',
    createdAt: timestamp,
    updatedAt: timestamp,
  );
}

void main() {
  test('student name lookup failure falls back without failing attendance', () async {
    final records = [
      _record(
        studentId: 'student-legacy',
        className: 'Grade 1',
        section: 'A',
        status: AttendanceStatus.present,
      ),
    ];

    final names = await loadStudentNamesOrEmpty(
      records: records,
      load: (_) async => throw StateError('permission-denied'),
    );

    expect(names, isEmpty);
    final attendance = AdminClassDailyAttendance(
      records: records,
      studentNames: names,
    );
    expect(attendance.summary.present, 1);
    expect(attendance.records.single.studentId, 'student-legacy');
  });


  testWidgets('shows date-wise totals and section summaries by class',
      (tester) async {
    final records = [
      _record(studentId: 's1', className: 'Grade 1', section: 'A',
          status: AttendanceStatus.present),
      _record(studentId: 's2', className: 'Grade 1', section: 'A',
          status: AttendanceStatus.absent),
      _record(studentId: 's3', className: 'Grade 1', section: 'B',
          status: AttendanceStatus.late),
      _record(studentId: 's4', className: 'Grade 2', section: 'C',
          status: AttendanceStatus.excused),
    ];
    final source = _FakeDailyAttendanceSource(
      [
        Stream.value({'Grade 1': ['A', 'B'], 'Grade 2': ['C']}),
        Stream.value({'Grade 1': ['A', 'B'], 'Grade 2': ['C']}),
      ],
      {
        'Grade 1': AdminClassDailyAttendance(
          records: records.where((r) => r.className == 'Grade 1'),
          studentNames: const {'s1': 'Aisha Khan', 's2': 'Bilal Ahmed'},
        ),
        'Grade 2': AdminClassDailyAttendance(
          records: records.where((r) => r.className == 'Grade 2'),
        ),
      },
      outsideCount: 2,
    );

    await tester.pumpWidget(MaterialApp(
      home: Scaffold(body: AdminDashboardDailyAttendance(source: source)),
    ));
    await tester.pumpAndSettle();

    expect(find.text('Daily attendance by class'), findsOneWidget);
    expect(find.text('Grade 1'), findsOneWidget);
    expect(find.text('Grade 2'), findsOneWidget);
    expect(find.text('Present: 1'), findsOneWidget);
    expect(find.text('Absent: 1'), findsOneWidget);
    expect(find.text('Late: 1'), findsOneWidget);
    expect(find.text('Excused: 1'), findsOneWidget);
    expect(find.text('A'), findsOneWidget);
    expect(find.text('B'), findsOneWidget);
    expect(find.text('Attendance outside active classes'), findsOneWidget);
    expect(find.text('2'), findsOneWidget);
    expect(find.text('View 3 student attendance records'), findsOneWidget);
    final outsideDetailsFinder =
        find.text('View 2 student attendance records');
    await tester.ensureVisible(outsideDetailsFinder);
    await tester.pumpAndSettle();
    await tester.tap(outsideDetailsFinder);
    await tester.pumpAndSettle();
    expect(find.text('Sara Ali'), findsOneWidget);
    expect(find.text('Student ID: outside-2'), findsOneWidget);
    expect(find.text('PRESENT'), findsWidgets);
    expect(find.text('ABSENT'), findsWidgets);
    final classDetailsFinder =
        find.text('View 3 student attendance records');
    await tester.ensureVisible(classDetailsFinder);
    await tester.pumpAndSettle();
    await tester.tap(classDetailsFinder);
    await tester.pumpAndSettle();
    expect(find.text('Aisha Khan'), findsOneWidget);
    expect(find.text('Bilal Ahmed'), findsOneWidget);
    expect(find.text('Student ID: s3'), findsOneWidget);
    // Both outside-class and configured-class records are expanded here,
    // so PRESENT and ABSENT legitimately appear in more than one row.
    expect(find.text('PRESENT'), findsWidgets);
    expect(find.text('ABSENT'), findsWidgets);
    expect(find.text('LATE'), findsOneWidget);
    expect(source.outsideCountCalls, 1);
    expect(source.lastDateKey, AttendanceRecord.dateKeyFor(DateTime.now()));
  });


  testWidgets('refresh reloads class attendance and outside-class count',
      (tester) async {
    final source = _FakeDailyAttendanceSource(
      [
        Stream.value({'Grade 1': ['A']}),
        Stream.value({'Grade 1': ['A']}),
      ],
      {
        'Grade 1': AdminClassDailyAttendance(
          records: [
            _record(studentId: 's1', className: 'Grade 1', section: 'A',
                status: AttendanceStatus.present),
          ],
        ),
      },
      outsideCount: 3,
    );

    await tester.pumpWidget(MaterialApp(
      home: Scaffold(body: AdminDashboardDailyAttendance(source: source)),
    ));
    await tester.pumpAndSettle();

    expect(source.watchCalls, 1);
    expect(source.loadCalls, 1);
    expect(source.outsideCountCalls, 1);

    await tester.tap(find.byTooltip('Refresh daily attendance'));
    await tester.pumpAndSettle();

    expect(source.watchCalls, 2);
    expect(source.loadCalls, 2);
    expect(source.outsideCountCalls, 2);
    expect(find.text('Attendance outside active classes'), findsOneWidget);
    expect(find.text('3'), findsOneWidget);
    expect(find.text('Grade 1'), findsOneWidget);
  });

  testWidgets('distinguishes a day with no attendance records',
      (tester) async {
    final source = _FakeDailyAttendanceSource(
      [Stream.value({'Grade 4': ['A']})],
      {
        'Grade 4': AdminClassDailyAttendance(records: const []),
      },
    );

    await tester.pumpWidget(MaterialApp(
      home: Scaffold(body: AdminDashboardDailyAttendance(source: source)),
    ));
    await tester.pumpAndSettle();

    expect(find.textContaining('No attendance has been recorded for'), findsOneWidget);
    expect(find.text('Grade 4'), findsNothing);
  });


  testWidgets('shows outside-class attendance when no active classes exist',
      (tester) async {
    final source = _FakeDailyAttendanceSource(
      [Stream.value(<String, List<String>>{})],
      const {},
      outsideCount: 4,
    );

    await tester.pumpWidget(MaterialApp(
      home: Scaffold(body: AdminDashboardDailyAttendance(source: source)),
    ));
    await tester.pumpAndSettle();

    expect(find.text('No active classes are configured yet.'), findsOneWidget);
    expect(find.text('Attendance outside active classes'), findsOneWidget);
    expect(find.text('4'), findsOneWidget);
    expect(source.outsideCountCalls, 1);
  });

  testWidgets('shows registry errors and retries the read',
      (tester) async {
    final source = _FakeDailyAttendanceSource(
      [
        Stream<Map<String, List<String>>>.error(StateError('permission-denied')),
        Stream.value({'Grade 3': ['A']}),
      ],
      {
        'Grade 3': AdminClassDailyAttendance(
          records: [
            _record(studentId: 's3', className: 'Grade 3', section: 'A',
                status: AttendanceStatus.present),
          ],
        ),
      },
    );

    await tester.pumpWidget(MaterialApp(
      home: Scaffold(body: AdminDashboardDailyAttendance(source: source)),
    ));
    await tester.pumpAndSettle();

    expect(find.text('Class information could not be loaded.'), findsOneWidget);
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();

    expect(find.text('Grade 3'), findsOneWidget);
    expect(source.watchCalls, 2);
  });

  testWidgets('dashboard refresh signal reloads selected-date attendance',
      (tester) async {
    final signal = ValueNotifier<int>(0);
    final source = _FakeDailyAttendanceSource(
      [
        Stream.value({'Grade 1': ['A']}),
        Stream.value({'Grade 1': ['A']}),
      ],
      {
        'Grade 1': AdminClassDailyAttendance(records: [
          _record(
            studentId: 's1',
            className: 'Grade 1',
            section: 'A',
            status: AttendanceStatus.present,
          ),
        ]),
      },
      outsideCount: 1,
    );

    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: AdminDashboardDailyAttendance(
          source: source,
          refreshSignal: signal,
        ),
      ),
    ));
    await tester.pumpAndSettle();
    expect(source.watchCalls, 1);
    expect(source.loadCalls, 1);
    expect(source.outsideCountCalls, 1);

    signal.value++;
    await tester.pumpAndSettle();

    expect(source.watchCalls, 2);
    expect(source.loadCalls, 2);
    expect(source.outsideCountCalls, 2);
    await tester.pumpWidget(const SizedBox.shrink());
    signal.dispose();
  });

}
