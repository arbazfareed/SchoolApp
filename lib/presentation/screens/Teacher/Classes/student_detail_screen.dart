import 'package:flutter/material.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:school_system/data/models/attendance_record.dart';
import 'package:school_system/data/models/mark_record.dart';
import 'package:school_system/data/repositories/attendance_repository.dart';
import 'package:school_system/data/repositories/marks_repository.dart';
import 'package:school_system/presentation/screens/Teacher/Classes/Widget/student_detail_header.dart';
import 'package:school_system/presentation/screens/Teacher/Classes/Widget/student_info_sections.dart';

typedef ParentContactLoader = Future<String?> Function(
  String studentId,
  String courseId,
  String className,
  String section,
);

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
  final ParentContactLoader? parentContactLoader;

  const StudentDetailScreen({
    super.key,
    required this.studentData,
    required this.classData,
    this.attendanceHistoryLoader,
    this.assessmentMarksStream,
    this.parentContactLoader,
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
  String? _parentPhone;
  bool _parentContactLoading = true;
  String? _parentContactError;
  int _parentContactRevision = 0;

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
    _loadParentContact();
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
    if (_studentId(oldWidget.studentData) != _studentId(widget.studentData) ||
        _courseId(oldWidget.classData) != _courseId(widget.classData) ||
        _className(oldWidget.classData) != _className(widget.classData) ||
        _section(oldWidget.classData) != _section(widget.classData) ||
        oldWidget.parentContactLoader != widget.parentContactLoader) {
      _loadParentContact();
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

  Future<String?> _fetchParentPhone(
    String studentId,
    String courseId,
    String className,
    String section,
  ) async {
    final result = await FirebaseFunctions.instance
        .httpsCallable('getAssignedStudentParentContact')
        .call(<String, dynamic>{
      'studentId': studentId,
      'courseId': courseId,
      'className': className,
      'section': section,
    });
    final data = Map<String, dynamic>.from(result.data as Map);
    final phone = data['phone'];
    return phone is String && phone.trim().isNotEmpty ? phone.trim() : null;
  }

  Future<void> _loadParentContact() async {
    final revision = ++_parentContactRevision;
    final studentId = _studentId(widget.studentData);
    final courseId = _courseId(widget.classData);
    final className = _className(widget.classData);
    final section = _section(widget.classData);
    setState(() {
      _parentPhone = null;
      _parentContactLoading = true;
      _parentContactError = null;
    });
    if ([studentId, courseId, className, section].any((value) => value.isEmpty)) {
      if (!mounted || revision != _parentContactRevision) return;
      setState(() {
        _parentContactLoading = false;
        _parentContactError = 'Parent contact is unavailable because student or class details are missing.';
      });
      return;
    }
    try {
      final loader = widget.parentContactLoader ?? _fetchParentPhone;
      final phone = await loader(studentId, courseId, className, section);
      if (!mounted || revision != _parentContactRevision) return;
      setState(() {
        _parentPhone = phone;
        _parentContactLoading = false;
      });
    } catch (_) {
      if (!mounted || revision != _parentContactRevision) return;
      setState(() {
        _parentContactLoading = false;
        _parentContactError = 'Parent contact could not be loaded. Please retry.';
      });
    }
  }

  Future<void> _openParentContact(String scheme) async {
    final phone = _parentPhone;
    if (phone == null || phone.isEmpty) return;
    final uri = Uri(scheme: scheme, path: phone);
    try {
      final opened = await launchUrl(uri);
      if (!opened && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('This device cannot open the contact action.')),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('This device cannot open the contact action.')),
        );
      }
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
                  parentPhone: _parentPhone,
                  parentContactLoading: _parentContactLoading,
                  parentContactError: _parentContactError,
                  onRetryParentContact: _loadParentContact,
                  onCallParent: () => _openParentContact('tel'),
                  onMessageParent: () => _openParentContact('sms'),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
