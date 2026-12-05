import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:school_system/data/models/attendance_record.dart';
import 'package:school_system/presentation/screens/Admin/Dashboard/admin_student_attendance_statistics_model.dart';
import 'package:school_system/presentation/screens/Admin/Dashboard/admin_dashboard_student_attendance_statistics.dart';

Map<String, dynamic> _enrollment(
  String studentId,
  String courseId,
  String className,
  String section,
) => {
      'studentId': studentId,
      'courseId': courseId,
      'class': className,
      'section': section,
      'active': true,
    };

Map<String, dynamic> _attendance(
  String studentId,
  String courseId,
  String className,
  String section,
  AttendanceStatus status,
) {
  final now = DateTime(2026, 12, 5, 8);
  return {
    'studentId': studentId,
    'courseId': courseId,
    'class': className,
    'section': section,
    'dateKey': '2026-12-05',
    'status': status.name,
    'markedBy': 'teacher-1',
    'createdAt': now,
    'updatedAt': now,
  };
}

AdminStudentAttendanceStatistics _sampleStats() =>
    AdminStudentAttendanceStatistics.build(
      students: [
        {'id': 's1', 'class': 'Grade 1', 'section': 'A'},
        {'id': 's2', 'class': 'Grade 1', 'section': 'A'},
        {'id': 's3', 'class': 'Grade 1', 'section': 'B'},
        {'id': 's4', 'class': 'Grade 2', 'section': 'C'},
        {'id': 's5', 'class': 'Grade 2', 'section': 'C'},
      ],
      activeClasses: {
        'Grade 1': ['A', 'B', 'Empty'],
        'Grade 2': ['C'],
      },
      activeEnrollments: [
        _enrollment('s1', 'math', 'Grade 1', 'A'),
        _enrollment('s2', 'math', 'Grade 1', 'A'),
        _enrollment('s3', 'math', 'Grade 1', 'B'),
        _enrollment('s4', 'science', 'Grade 2', 'C'),
        _enrollment('s5', 'science', 'Grade 2', 'C'),
        _enrollment('s5', 'english', 'Grade 2', 'C'),
      ],
      attendanceDocuments: [
        _attendance('s1', 'math', 'Grade 1', 'A', AttendanceStatus.present),
        _attendance('s2', 'math', 'Grade 1', 'A', AttendanceStatus.absent),
        _attendance('s4', 'science', 'Grade 2', 'C', AttendanceStatus.late),
        // An orphan record without an active enrollment must not inflate stats.
        _attendance('orphan', 'math', 'Grade 1', 'A', AttendanceStatus.present),
      ],
    );

class _FakeStatisticsSource implements AdminStudentAttendanceStatisticsSource {
  _FakeStatisticsSource(this.stats);

  final AdminStudentAttendanceStatistics stats;
  int watchCalls = 0;
  int loadCalls = 0;
  String? lastDateKey;

  @override
  Stream<Map<String, List<String>>> watchClasses() {
    watchCalls++;
    return Stream.value({'Grade 1': ['A', 'B'], 'Grade 2': ['C']});
  }

  @override
  Future<AdminStudentAttendanceStatistics> loadForDate({
    required String dateKey,
    required Map<String, List<String>> classes,
  }) async {
    loadCalls++;
    lastDateKey = dateKey;
    return stats;
  }
}

void main() {
  test('calculates school, class, section and pending attendance accurately', () {
    final stats = _sampleStats();

    expect(stats.totalStudents, 5);
    expect(stats.enrolledStudents, 5);
    expect(stats.expectedEntries, 6);
    expect(stats.recordedEntries, 3);
    expect(stats.pendingEntries, 3);
    expect(stats.pendingStudents, 2);
    expect(stats.present, 1);
    expect(stats.absent, 1);
    expect(stats.late, 1);
    expect(stats.excused, 0);
    expect(stats.completionRate, 50);
    expect(stats.attendanceRate, closeTo(66.666, 0.01));

    final gradeOne = stats.classes['Grade 1']!;
    expect(gradeOne.registeredStudents, 3);
    expect(gradeOne.expectedEntries, 3);
    expect(gradeOne.recordedEntries, 2);
    expect(gradeOne.pendingEntries, 1);
    expect(gradeOne.sections['A']!.pendingEntries, 0);
    expect(gradeOne.sections['B']!.pendingEntries, 1);
    expect(gradeOne.sections['Empty']!.expectedEntries, 0);

    final gradeTwo = stats.classes['Grade 2']!;
    expect(gradeTwo.registeredStudents, 2);
    expect(gradeTwo.expectedEntries, 3);
    expect(gradeTwo.pendingEntries, 2);
    expect(gradeTwo.sections['C']!.pendingStudents, 1);
  });

  test('students without active enrollments are not marked absent or pending', () {
    final stats = AdminStudentAttendanceStatistics.build(
      students: [
        {'id': 's1', 'class': 'Grade 1', 'section': 'A'},
        {'id': 's2', 'class': 'Grade 1', 'section': 'A'},
      ],
      activeClasses: {'Grade 1': ['A']},
      activeEnrollments: const [],
      attendanceDocuments: const [],
    );

    expect(stats.totalStudents, 2);
    expect(stats.enrolledStudents, 0);
    expect(stats.pendingStudents, 0);
    expect(stats.pendingEntries, 0);
    expect(stats.completionRate, isNull);
    expect(stats.attendanceRate, isNull);
    expect(stats.classes['Grade 1']!.registeredStudents, 2);
  });

  testWidgets('shows overall and class-section pending statistics', (tester) async {
    final source = _FakeStatisticsSource(_sampleStats());

    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: SingleChildScrollView(
          child: AdminDashboardStudentAttendanceStatistics(source: source),
        ),
      ),
    ));
    await tester.pumpAndSettle();

    expect(find.text('Student & attendance statistics'), findsOneWidget);
    expect(find.text('Overall school statistics'), findsOneWidget);
    expect(find.text('Total students'), findsOneWidget);
    expect(find.text('Pending attendance entries'), findsOneWidget);
    expect(find.text('50.0%'), findsOneWidget);
    expect(find.text('Grade 1'), findsOneWidget);
    expect(find.text('Grade 2'), findsOneWidget);

    final gradeOneTile = find.ancestor(
      of: find.text('Grade 1'),
      matching: find.byType(ExpansionTile),
    ).first;
    await tester.ensureVisible(gradeOneTile);
    await tester.pumpAndSettle();
    await tester.tap(gradeOneTile);
    await tester.pumpAndSettle();

    expect(find.text('Section A'), findsOneWidget);
    expect(find.text('Section B'), findsOneWidget);
    expect(find.text('Section Empty'), findsOneWidget);
    expect(find.textContaining('1 pending'), findsWidgets);
    expect(source.loadCalls, 1);
  });

  testWidgets('refresh reloads statistics and registry', (tester) async {
    final source = _FakeStatisticsSource(_sampleStats());
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: SingleChildScrollView(
          child: AdminDashboardStudentAttendanceStatistics(source: source),
        ),
      ),
    ));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Refresh student attendance statistics'));
    await tester.pumpAndSettle();

    expect(source.watchCalls, 2);
    expect(source.loadCalls, 2);
    expect(source.lastDateKey, AttendanceRecord.dateKeyFor(DateTime.now()));
  });
}
