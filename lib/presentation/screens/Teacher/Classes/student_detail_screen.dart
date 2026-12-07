import 'package:flutter/material.dart';
import 'package:school_system/data/models/attendance_record.dart';
import 'package:school_system/data/repositories/attendance_repository.dart';
import 'package:school_system/data/models/mark_record.dart';
import 'package:school_system/data/repositories/marks_repository.dart';
import 'package:school_system/presentation/screens/Teacher/Classes/Widget/student_detail_header.dart';
import 'package:school_system/presentation/screens/Teacher/Classes/Widget/student_info_sections.dart';

typedef AttendanceHistoryLoader = Future<List<AttendanceRecord>> Function(
  String studentId,
  String courseId,
  String className,
  String section,
);

class StudentDetailScreen extends StatefulWidget {
  final Map<String, dynamic> studentData;
  final Map<String, dynamic> classData;
  final AttendanceHistoryLoader? attendanceHistoryLoader;
  final Stream<List<MarkRecord>>? assessmentMarksStream;

  const StudentDetailScreen({
    super.key,
    required this.studentData,
    required this.classData,
    this.attendanceHistoryLoader,
    this.assessmentMarksStream,
  });

  @override
  State<StudentDetailScreen> createState() => _StudentDetailScreenState();
}

class _StudentDetailScreenState extends State<StudentDetailScreen> {
  List<AttendanceRecord> _attendanceRecords = const [];
  bool _attendanceLoading = true;
  String? _attendanceError;
  int _requestRevision = 0;
  late Stream<List<MarkRecord>> _assessmentMarksStream;
  int _marksRevision = 0;

  String _studentId(Map<String, dynamic> student) =>
      (student['id'] ?? student['studentId'] ?? '').toString().trim();

  String _courseId(Map<String, dynamic> data) =>
      (data['courseId'] ?? '').toString().trim();

  String _className(Map<String, dynamic> data) =>
      (data['class'] ?? data['className'] ?? '').toString().trim();

  String _section(Map<String, dynamic> data) =>
      (data['section'] ?? '').toString().trim();

  @override
  void initState() {
    super.initState();
    _loadAttendanceHistory();
    _bindAssessmentMarks();
  }

  @override
  void didUpdateWidget(covariant StudentDetailScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_studentId(oldWidget.studentData) != _studentId(widget.studentData) ||
        _courseId(oldWidget.classData) != _courseId(widget.classData) ||
        _className(oldWidget.classData) != _className(widget.classData) ||
        _section(oldWidget.classData) != _section(widget.classData) ||
        oldWidget.attendanceHistoryLoader != widget.attendanceHistoryLoader) {
      _loadAttendanceHistory();
    }
    if (_studentId(oldWidget.studentData) != _studentId(widget.studentData) ||
        _courseId(oldWidget.classData) != _courseId(widget.classData) ||
        _className(oldWidget.classData) != _className(widget.classData) ||
        _section(oldWidget.classData) != _section(widget.classData) ||
        oldWidget.assessmentMarksStream != widget.assessmentMarksStream) {
      _bindAssessmentMarks();
    }
  }

  void _bindAssessmentMarks() {
    _marksRevision++;
    final studentId = _studentId(widget.studentData);
    final courseId = _courseId(widget.classData);
    final className = _className(widget.classData);
    final section = _section(widget.classData);
    if (widget.assessmentMarksStream != null) {
      _assessmentMarksStream = widget.assessmentMarksStream!;
    } else if ([studentId, courseId, className, section]
        .any((value) => value.isEmpty)) {
      _assessmentMarksStream = Stream.error(
        StateError('Student and assigned class details are required.'),
      );
    } else {
      _assessmentMarksStream = MarksRepository().watchStudentClassMarks(
        studentId: studentId,
        courseId: courseId,
        className: className,
        section: section,
      );
    }
  }

  void _retryAssessmentMarks() {
    setState(_bindAssessmentMarks);
  }

  Future<void> _loadAttendanceHistory() async {
    final revision = ++_requestRevision;
    final studentId = _studentId(widget.studentData);
    final courseId = _courseId(widget.classData);
    final className = _className(widget.classData);
    final section = _section(widget.classData);

    setState(() {
      _attendanceRecords = const [];
      _attendanceLoading = true;
      _attendanceError = null;
    });

    if (studentId.isEmpty ||
        courseId.isEmpty ||
        className.isEmpty ||
        section.isEmpty) {
      if (!mounted || revision != _requestRevision) return;
      setState(() {
        _attendanceLoading = false;
        _attendanceError =
            'Attendance history is unavailable because student or class details are missing.';
      });
      return;
    }

    try {
      final loader = widget.attendanceHistoryLoader;
      final records = await (loader != null
          ? loader(studentId, courseId, className, section)
          : AttendanceRepository().studentHistory(
              studentId,
              courseId: courseId,
              className: className,
              section: section,
            ));
      if (!mounted || revision != _requestRevision) return;
      setState(() {
        _attendanceRecords = records;
        _attendanceLoading = false;
      });
    } catch (_) {
      if (!mounted || revision != _requestRevision) return;
      setState(() {
        _attendanceLoading = false;
        _attendanceError = 'Attendance history could not be loaded. Please retry.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      body: SafeArea(
        child: Column(
          children: [
            StudentDetailHeader(
              onBackPressed: () => Navigator.pop(context),
              isLoading: false,
            ),
            Expanded(
              child: SingleChildScrollView(
                child: StudentInfoSections(
                  studentData: widget.studentData,
                  classData: widget.classData,
                  attendanceRecords: _attendanceRecords,
                  attendanceLoading: _attendanceLoading,
                  attendanceError: _attendanceError,
                  onRetryAttendance: _loadAttendanceHistory,
                  assessmentMarksStream: _assessmentMarksStream,
                  marksRevision: _marksRevision,
                  onRetryAssessmentMarks: _retryAssessmentMarks,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
