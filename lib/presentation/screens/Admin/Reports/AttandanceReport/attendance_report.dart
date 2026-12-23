import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import 'package:school_system/presentation/widgets/Admin/Common/admin_bottom_nav.dart';
import 'package:school_system/routes/app_routes.dart';
import '../../../../../data/utils/csv_exporter.dart';
import '../../../../../data/utils/csv_encoder.dart';
import '../../../../../data/utils/attendance_daily_summary_csv.dart';
import '../../../../../data/utils/attendance_period_summary_csv.dart';
import '../../../../../data/utils/attendance_section_summary_csv.dart';
import '../../../../../data/utils/attendance_student_summary_csv.dart';
import '../../../../../data/utils/absence_followup_csv.dart';
import '../../../../../data/models/attendance_record.dart';
import '../../../../../data/models/student_data_model.dart';
import '../../../../../data/utils/attendance_pdf_exporter.dart';
import '../../../../../data/models/attendance_report_summary.dart';
import '../../../../../data/models/attendance_report_range.dart';
import '../../../../../data/models/attendance_daily_report.dart';
import '../../../../../data/models/attendance_period_report.dart';
import '../../../../../data/models/attendance_student_report.dart';
import '../../../../../data/models/attendance_section_report.dart';
import '../../../../../data/repositories/attendance_repository.dart';
import '../../../../../data/repositories/absence_followup_repository.dart';
import '../../../../../data/repositories/class_registry_repository.dart';
import '../../../../../data/repositories/student_repository.dart';
import '../../../../../data/utils/report_request_guard.dart';

class AttendanceReportScreen extends StatefulWidget {
  const AttendanceReportScreen({super.key});

  @override
  State<AttendanceReportScreen> createState() => _AttendanceReportScreenState();
}

class _AttendanceReportScreenState extends State<AttendanceReportScreen> {
  final _repo = AttendanceRepository();
  final _classRegistry = ClassRegistryRepository();
  final _studentRepository = StudentRepository();
  final _absenceFollowups = AbsenceFollowupRepository();
  final Map<String, String> _savedFollowups = {};
  final _courseController = TextEditingController();
  DateTime _anchor = DateTime.now();
  DateTimeRange? _customRange;
  String _period = 'Daily';
  String? _selectedClass;
  String? _selectedSection;
  bool _loading = false;
  List<AttendanceRecord> _records = [];
  Map<String, String> _studentNames = const {};
  Map<String, StudentDataModel> _studentProfiles = const {};
  bool _studentNamesUnavailable = false;
  int _skippedInvalidRecords = 0;
  int _skippedDuplicateRecords = 0;
  int _duplicateRecordGroups = 0;
  String? _error;
  final _requestGuard = ReportRequestGuard();
  String? _reportScope;
  bool _hasGeneratedReport = false;

  AttendanceReportRange get _range =>
      AttendanceReportRange(
        period: _period,
        anchor: _anchor,
        customStart: _customRange?.start,
        customEnd: _customRange?.end,
      );
  DateTime get _start => _range.start;
  DateTime get _end => _range.end;

  void _invalidateReport() {
    _requestGuard.invalidate();
    setState(() {
      _records = [];
      _studentNames = const {};
      _studentProfiles = const {};
      _studentNamesUnavailable = false;
      _skippedInvalidRecords = 0;
      _skippedDuplicateRecords = 0;
      _duplicateRecordGroups = 0;
      _reportScope = null;
      _hasGeneratedReport = false;
      _error = null;
      _loading = false;
    });
  }

  Future<void> _load() async {
    final request = _requestGuard.begin();
    final className = _selectedClass;
    final section = _selectedSection;
    if (className == null || section == null) {
      setState(() {
        _error = 'Select a registered class and section.';
        _records = [];
        _skippedInvalidRecords = 0;
        _skippedDuplicateRecords = 0;
        _duplicateRecordGroups = 0;
        _reportScope = null;
        _hasGeneratedReport = false;
        _loading = false;
      });
      return;
    }
    final courseId = _courseController.text.trim().isEmpty
        ? null
        : _courseController.text.trim();
    final start = _start;
    final end = _end;
    setState(() {
      _loading = true;
      _error = null;
      _records = [];
      _skippedInvalidRecords = 0;
      _skippedDuplicateRecords = 0;
      _duplicateRecordGroups = 0;
      _reportScope = null;
      _hasGeneratedReport = false;
    });
    try {
      final result = section == '*'
          ? await _repo.classRangeForClassWithDiagnostics(
              className: className,
              start: start,
              end: end,
              courseId: courseId,
            )
          : await _repo.classRangeWithDiagnostics(
              className: className,
              section: section,
              start: start,
              end: end,
              courseId: courseId,
            );
      Map<String, String> studentNames = const {};
      Map<String, StudentDataModel> studentProfiles = const {};
      var namesUnavailable = false;
      try {
        final students = await _studentRepository.getStudentsByIds(
          result.records.map((record) => record.studentId),
        );
        studentProfiles = students;
        studentNames = {
          for (final entry in students.entries)
            if (entry.value.fullName.trim().isNotEmpty)
              entry.key: entry.value.fullName.trim(),
        };
      } catch (_) {
        // Attendance remains usable when the optional identity lookup fails.
        // The UI and CSV retain the stable student ID as a fallback.
        namesUnavailable = true;
      }
      if (mounted && _requestGuard.isCurrent(request)) {
        setState(() {
          _records = result.records;
          _studentNames = studentNames;
          _studentProfiles = studentProfiles;
          _studentNamesUnavailable = namesUnavailable;
          _skippedInvalidRecords = result.skippedInvalidRecords;
          _skippedDuplicateRecords = result.skippedDuplicateRecords;
          _duplicateRecordGroups = result.duplicateRecordGroups;
          _hasGeneratedReport = true;
          _reportScope =
              '$className / ${section == '*' ? 'All sections' : section}${courseId == null ? '' : ' / $courseId'} • ${AttendanceRecord.dateKeyFor(start)} — ${AttendanceRecord.dateKeyFor(end)}';
        });
      }
    } catch (error) {
      if (mounted && _requestGuard.isCurrent(request)) {
        setState(() {
          _error = 'Could not load report: $error';
          _records = [];
          _skippedInvalidRecords = 0;
          _skippedDuplicateRecords = 0;
          _duplicateRecordGroups = 0;
          _hasGeneratedReport = false;
        });
      }
    } finally {
      if (mounted && _requestGuard.isCurrent(request)) {
        setState(() => _loading = false);
      }
    }
  }

  String get _csv => encodeCsvRows([
        ['Student Name', 'Student ID', 'Course ID', 'Class', 'Section', 'Date', 'Status', 'Marked By', 'Note'],
        ..._records.map((record) => [
              attendanceStudentDisplayName(record.studentId, _studentNames),
              record.studentId,
              record.courseId,
              record.className,
              record.section,
              record.dateKey,
              record.status.name,
              record.markedBy,
              record.note,
            ]),
      ]);

  Future<void> _shareCsv() async {
    try {
      await shareCsvFile(
        csv: _csv,
        fileName:
            'attendance_report_${AttendanceRecord.dateKeyFor(_start)}_${AttendanceRecord.dateKeyFor(_end)}.csv',
        subject: 'Attendance report',
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not export CSV: $error')),
      );
    }
  }

  Future<void> _shareSectionSummaryCsv() async {
    try {
      await shareCsvFile(
        csv: encodeSectionAttendanceSummaryCsv(_records),
        fileName:
            'attendance_section_summary_${AttendanceRecord.dateKeyFor(_start)}_${AttendanceRecord.dateKeyFor(_end)}.csv',
        subject: 'Section attendance summary',
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not export section summary: $error')),
      );
    }
  }

  Future<void> _shareDailySummaryCsv() async {
    try {
      await shareCsvFile(
        csv: encodeDailyAttendanceSummaryCsv(_records),
        fileName:
            'attendance_daily_summary_${AttendanceRecord.dateKeyFor(_start)}_${AttendanceRecord.dateKeyFor(_end)}.csv',
        subject: 'Daily attendance summary',
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not export daily summary: $error')),
      );
    }
  }

  Future<void> _shareWeeklySummaryCsv() async {
    try {
      await shareCsvFile(
        csv: encodeWeeklyAttendanceSummaryCsv(_records),
        fileName:
            'attendance_weekly_summary_${AttendanceRecord.dateKeyFor(_start)}_${AttendanceRecord.dateKeyFor(_end)}.csv',
        subject: 'Weekly attendance summary',
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not export weekly summary: $error')),
      );
    }
  }

  Future<void> _shareMonthlySummaryCsv() async {
    try {
      await shareCsvFile(
        csv: encodeMonthlyAttendanceSummaryCsv(_records),
        fileName:
            'attendance_monthly_summary_${AttendanceRecord.dateKeyFor(_start)}_${AttendanceRecord.dateKeyFor(_end)}.csv',
        subject: 'Monthly attendance summary',
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not export monthly summary: $error')),
      );
    }
  }

  Future<void> _shareAbsenceFollowupCsv() async {
    try {
      final followups = await _absenceFollowups.getForAttendanceRecords(_records);
      if (!mounted) return;
      if (followups.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('No saved absence call follow-ups in this report period.'),
          ),
        );
        return;
      }
      await shareCsvFile(
        csv: encodeAbsenceFollowupCsv(
          followups,
          studentNames: _studentNames,
        ),
        fileName:
            'absence_call_followups_${AttendanceRecord.dateKeyFor(_start)}_${AttendanceRecord.dateKeyFor(_end)}.csv',
        subject: 'Absence call follow-ups',
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not export absence follow-ups: $error')),
      );
    }
  }

  Future<void> _shareStudentSummaryCsv() async {
    try {
      await shareCsvFile(
        csv: encodeStudentAttendanceSummaryCsv(
          _records,
          studentNames: _studentNames,
        ),
        fileName:
            'attendance_student_summary_${AttendanceRecord.dateKeyFor(_start)}_${AttendanceRecord.dateKeyFor(_end)}.csv',
        subject: 'Student attendance summary',
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not export student summary: $error')),
      );
    }
  }


  Future<void> _shareOverallAttendancePdf() async {
    try {
      final followups = await _absenceFollowups.getForAttendanceRecords(_records);
      if (!mounted) return;
      final bytes = await AttendancePdfExporter.buildOverallReport(
        records: _records,
        studentProfiles: _studentProfiles,
        studentNames: _studentNames,
        followups: followups,
        reportScope: _reportScope ?? 'Attendance report',
      );
      final fileName =
          'attendance_overall_${AttendanceRecord.dateKeyFor(_start)}_${AttendanceRecord.dateKeyFor(_end)}.pdf';
      await Share.shareXFiles(
        [XFile.fromData(bytes, mimeType: 'application/pdf', name: fileName)],
        fileName: fileName,
        subject: 'Complete attendance report',
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not export overall PDF: $error')),
      );
    }
  }

  Future<void> _shareStudentAttendancePdf(
    AttendanceStudentReport student,
  ) async {
    try {
      final followups = await _absenceFollowups.getForAttendanceRecords(
        student.records,
      );
      if (!mounted) return;
      final bytes = await AttendancePdfExporter.buildStudentReport(
        records: student.records,
        student: _studentProfiles[student.studentId],
        studentId: student.studentId,
        studentName: attendanceStudentDisplayName(student.studentId, _studentNames),
        followups: followups,
        reportScope: _reportScope ?? 'Attendance report',
      );
      final safeRoll = _studentProfiles[student.studentId]?.rollNumber.trim();
      final identifier = safeRoll == null || safeRoll.isEmpty
          ? student.studentId
          : safeRoll;
      final fileName =
          'attendance_student_${identifier}_${AttendanceRecord.dateKeyFor(_start)}_${AttendanceRecord.dateKeyFor(_end)}.pdf';
      await Share.shareXFiles(
        [XFile.fromData(bytes, mimeType: 'application/pdf', name: fileName)],
        fileName: fileName,
        subject: 'Student attendance report',
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not export student PDF: $error')),
      );
    }
  }

  Future<void> _recordAbsenceFollowup(AttendanceRecord record) async {
    final key = '${record.studentId}_${record.dateKey}';
    final reasonController = TextEditingController();
    try {
      final existing = await _absenceFollowups.get(record.studentId, record.dateKey);
      reasonController.text = existing?.reason ?? '';
      if (!mounted) return;
      final reason = await showDialog<String>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Parent/guardian call follow-up'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Student: ${attendanceStudentDisplayName(record.studentId, _studentNames)}'),
              Text('Absent date: ${record.dateKey}'),
              const SizedBox(height: 12),
              TextField(
                controller: reasonController,
                autofocus: true,
                maxLength: 500,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Reason shared by parent/guardian',
                  hintText: 'Enter why the student did not attend school',
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(reasonController.text),
              child: const Text('Save call record'),
            ),
          ],
        ),
      );
      if (reason == null || !mounted) return;
      await _absenceFollowups.save(
        studentId: record.studentId,
        className: record.className,
        section: record.section,
        dateKey: record.dateKey,
        reason: reason,
      );
      if (!mounted) return;
      setState(() => _savedFollowups[key] = reason.trim());
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Absence call follow-up saved.')),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not save absence follow-up: $error')),
      );
    } finally {
      reasonController.dispose();
    }
  }

  Future<void> _selectCustomRange() async {
    final selected = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
      initialDateRange: _customRange,
      helpText: 'Select attendance report date range',
    );
    if (!mounted) return;
    if (selected == null) {
      setState(() {
        _period = 'Daily';
        _requestGuard.invalidate();
        _records = [];
        _skippedInvalidRecords = 0;
        _skippedDuplicateRecords = 0;
        _duplicateRecordGroups = 0;
        _reportScope = null;
        _hasGeneratedReport = false;
        _error = null;
        _loading = false;
      });
      return;
    }
    setState(() {
      _period = 'Custom';
      _customRange = DateTimeRange(
        start: DateTime(selected.start.year, selected.start.month, selected.start.day),
        end: DateTime(selected.end.year, selected.end.month, selected.end.day),
      );
    });
    _invalidateReport();
  }

  Future<void> _selectDate() async {
    final selected = await showDatePicker(
      context: context,
      initialDate: _anchor,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (selected != null && mounted) {
      setState(() {
        _anchor = selected;
        _requestGuard.invalidate();
        _records = [];
        _skippedInvalidRecords = 0;
        _skippedDuplicateRecords = 0;
        _duplicateRecordGroups = 0;
        _reportScope = null;
        _hasGeneratedReport = false;
        _error = null;
        _loading = false;
      });
    }
  }

  @override
  void dispose() {
    _courseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Attendance Reports'),
        actions: [
          IconButton(
            tooltip: 'Share CSV',
            icon: const Icon(Icons.share),
            onPressed: _records.isEmpty ? null : _shareCsv,
          ),
        ],
      ),
      body: StreamBuilder<Map<String, List<String>>>(
        stream: _classRegistry.watchAllClasses(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  'Unable to load the class and section registry. Check admin access and try again.\n${snapshot.error}',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ),
            );
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final classes = snapshot.data!;
          final classNames = classes.keys.toList()..sort();
          final validClass = classNames.contains(_selectedClass)
              ? _selectedClass
              : null;
          final sections = validClass == null
              ? <String>[]
              : (classes[validClass] ?? <String>[]);
          final validSection = _selectedSection == '*'
              ? '*'
              : sections.contains(_selectedSection)
                  ? _selectedSection
                  : null;

          // If the registry removes the selected class or section while this
          // screen is open, invalidate any report for that stale selection.
          if (_selectedClass != validClass || _selectedSection != validSection) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (!mounted) return;
              if (_selectedClass != validClass ||
                  _selectedSection != validSection) {
                setState(() {
                  _selectedClass = validClass;
                  _selectedSection = validSection;
                  _requestGuard.invalidate();
                  _records = [];
                  _studentNames = const {};
                  _studentNamesUnavailable = false;
                  _skippedInvalidRecords = 0;
                  _skippedDuplicateRecords = 0;
                  _duplicateRecordGroups = 0;
                  _reportScope = null;
                  _hasGeneratedReport = false;
                  _error = null;
                  _loading = false;
                });
              }
            });
          }

          final summary = AttendanceReportSummary(_records);
          final total = summary.total;
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              DropdownButtonFormField<String>(
                value: validClass,
                decoration: const InputDecoration(
                  labelText: 'Class',
                  border: OutlineInputBorder(),
                ),
                items: classNames
                    .map((name) => DropdownMenuItem(
                          value: name,
                          child: Text(name),
                        ))
                    .toList(),
                onChanged: (value) {
                  setState(() {
                    _selectedClass = value;
                    _selectedSection = null;
                  });
                  _invalidateReport();
                },
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                value: validSection,
                decoration: const InputDecoration(
                  labelText: 'Section',
                  border: OutlineInputBorder(),
                ),
                items: [
                  const DropdownMenuItem<String>(
                    value: '*',
                    child: Text('All sections'),
                  ),
                  ...sections.map((section) => DropdownMenuItem(
                        value: section,
                        child: Text(section),
                      )),
                ],
                onChanged: validClass == null || sections.isEmpty
                    ? null
                    : (value) {
                        setState(() => _selectedSection = value);
                        _invalidateReport();
                      },
              ),
              if (classNames.isEmpty)
                const Padding(
                  padding: EdgeInsets.only(top: 8),
                  child: Text('No classes are configured in the class registry.'),
                ),
              if (validClass != null && sections.isEmpty)
                const Padding(
                  padding: EdgeInsets.only(top: 8),
                  child: Text('No sections are configured for this class.'),
                ),
              const SizedBox(height: 10),
              TextField(
                controller: _courseController,
                onChanged: (_) => _invalidateReport(),
                decoration: const InputDecoration(
                  labelText: 'Course ID (optional)',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                children: ['Daily', 'Weekly', 'Monthly', 'Yearly', 'Custom']
                    .map((period) => ChoiceChip(
                          label: Text(period),
                          selected: _period == period,
                          onSelected: (selected) {
                            if (!selected) return;
                            if (period == 'Custom') {
                              _selectCustomRange();
                            } else {
                              setState(() => _period = period);
                              _invalidateReport();
                            }
                          },
                        ))
                    .toList(),
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: _period == 'Custom' ? _selectCustomRange : _selectDate,
                icon: const Icon(Icons.calendar_month),
                label: Text(
                  _period == 'Custom' && _customRange != null
                      ? 'Range: ${AttendanceRecord.dateKeyFor(_start)} — ${AttendanceRecord.dateKeyFor(_end)}'
                      : 'Anchor: ${AttendanceRecord.dateKeyFor(_anchor)}',
                ),
              ),
              const SizedBox(height: 8),
              FilledButton.icon(
                onPressed: _loading || validClass == null || validSection == null
                    ? null
                    : _load,
                icon: const Icon(Icons.search),
                label: const Text('Generate report'),
              ),
              if (_loading)
                const Padding(
                  padding: EdgeInsets.all(16),
                  child: Center(child: CircularProgressIndicator()),
                ),
              if (_error != null)
                Text(
                  _error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              if (!_loading &&
                  _records.isEmpty &&
                  _error == null &&
                  _hasGeneratedReport)
                const Padding(
                  padding: EdgeInsets.only(top: 12),
                  child: Text(
                    'No attendance records found for this class, section, course and date range.',
                  ),
                ),
              if (!_loading &&
                  !_hasGeneratedReport &&
                  _records.isEmpty &&
                  _error == null)
                const Padding(
                  padding: EdgeInsets.only(top: 12),
                  child: Text('Generate a report to see attendance records.'),
                ),
              if (!_loading && _studentNamesUnavailable)
                const Padding(
                  padding: EdgeInsets.only(top: 12),
                  child: Text(
                    'Student names could not be loaded. Attendance is shown with student IDs; retry when the connection is available.',
                  ),
                ),
              if (!_loading && _skippedInvalidRecords > 0)
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Text(
                    'Warning: $_skippedInvalidRecords malformed attendance record(s) were excluded. Totals below include valid records only. Please review the source records before relying on this report.',
                    style: TextStyle(color: Theme.of(context).colorScheme.error),
                  ),
                ),
              if (!_loading && _duplicateRecordGroups > 0)
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Text(
                    'Warning: $_skippedDuplicateRecords attendance record(s) in $_duplicateRecordGroups duplicate student/course/date group(s) were excluded. Resolve these conflicting source records before relying on this report.',
                    style: TextStyle(color: Theme.of(context).colorScheme.error),
                  ),
                ),
              if (_records.isNotEmpty)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (_reportScope != null) Text('Scope: $_reportScope'),
                        Text('Attendance entries: $total'),
                        Text(
                          summary.percentage == null
                              ? 'Attendance rate: N/A (no eligible records)'
                              : 'Attendance rate: ${summary.percentage!.toStringAsFixed(1)}% (present + late ÷ present + late + absent)',
                        ),
                        Text('Present: ${summary.present}  Absent: ${summary.absent}'),
                        Text('Late: ${summary.late}  Excused: ${summary.excused}'),
                        Text(
                          'Eligible records: ${summary.eligible} • Attended: ${summary.attended}',
                        ),
                      ],
                    ),
                  ),
                ),
              if (_records.isNotEmpty)
                ListTile(
                  title: const Text('Share CSV'),
                  subtitle: const Text('Send or save the report as a CSV file'),
                  trailing: IconButton(
                    tooltip: 'Share CSV',
                    icon: const Icon(Icons.share),
                    onPressed: _shareCsv,
                  ),
                ),
              if (_records.isNotEmpty)
                ListTile(
                  title: const Text('Export daily summary'),
                  subtitle: const Text(
                    'Share date-wise totals and attendance rates as CSV',
                  ),
                  trailing: IconButton(
                    tooltip: 'Share daily summary CSV',
                    icon: const Icon(Icons.file_download_outlined),
                    onPressed: _shareDailySummaryCsv,
                  ),
                ),
              if (_records.isNotEmpty) ...[
                ListTile(
                  title: const Text('Export weekly summary'),
                  subtitle: const Text(
                    'Share Monday–Sunday attendance totals as CSV',
                  ),
                  trailing: IconButton(
                    tooltip: 'Share weekly summary CSV',
                    icon: const Icon(Icons.file_download_outlined),
                    onPressed: _shareWeeklySummaryCsv,
                  ),
                ),
                ListTile(
                  title: const Text('Export monthly summary'),
                  subtitle: const Text(
                    'Share calendar-month attendance totals as CSV',
                  ),
                  trailing: IconButton(
                    tooltip: 'Share monthly summary CSV',
                    icon: const Icon(Icons.file_download_outlined),
                    onPressed: _shareMonthlySummaryCsv,
                  ),
                ),
              ],
              if (_records.isNotEmpty && validSection == '*')
                ListTile(
                  title: const Text('Export section summary'),
                  subtitle: const Text(
                    'Share section-wise attendance totals and rates as CSV',
                  ),
                  trailing: IconButton(
                    tooltip: 'Share section summary CSV',
                    icon: const Icon(Icons.file_download_outlined),
                    onPressed: _shareSectionSummaryCsv,
                  ),
                ),
              if (_records.isNotEmpty && validSection == '*') ...[
                const Padding(
                  padding: EdgeInsets.only(top: 12, bottom: 4),
                  child: Text('Section breakdown'),
                ),
                ...AttendanceSectionReport.groupBySection(_records).map((sectionReport) {
                  final sectionSummary = sectionReport.summary;
                  return Card(
                    child: ListTile(
                      title: Text('Section ${sectionReport.section}'),
                      subtitle: Text(
                        'Present ${sectionSummary.present} • Late ${sectionSummary.late} • '
                        'Absent ${sectionSummary.absent} • Excused ${sectionSummary.excused} • '
                        '${sectionSummary.eligible} eligible',
                      ),
                      trailing: Text(
                        sectionSummary.percentage == null
                            ? 'N/A'
                            : '${sectionSummary.percentage!.toStringAsFixed(1)}%',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ),
                  );
                }),
              ],
              if (_records.isNotEmpty) ...[
                const Padding(
                  padding: EdgeInsets.only(top: 12, bottom: 4),
                  child: Text('Daily breakdown'),
                ),
                ...AttendanceDailyReport.groupByDate(_records).map((day) {
                  final daily = day.summary;
                  return Card(
                    child: ListTile(
                      title: Text(day.dateKey),
                      subtitle: Text(
                        'Present ${daily.present} • Late ${daily.late} • '
                        'Absent ${daily.absent} • Excused ${daily.excused}',
                      ),
                      trailing: Text(
                        daily.percentage == null
                            ? 'N/A'
                            : '${daily.percentage!.toStringAsFixed(1)}%',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ),
                  );
                }),
              ],
              if (_records.isNotEmpty &&
                  (_period == 'Custom' || _period == 'Yearly')) ...[
                ExpansionTile(
                  title: const Text('Weekly breakdown'),
                  subtitle: const Text('Grouped Monday through Sunday'),
                  children: AttendancePeriodReport.groupByWeek(_records).map((week) {
                    final s = week.summary;
                    return ListTile(
                      title: Text(week.label),
                      subtitle: Text(
                        'Present ${s.present} • Late ${s.late} • '
                        'Absent ${s.absent} • Excused ${s.excused} • '
                        '${s.eligible} eligible',
                      ),
                      trailing: Text(
                        s.percentage == null
                            ? 'N/A'
                            : '${s.percentage!.toStringAsFixed(1)}%',
                      ),
                    );
                  }).toList(),
                ),
                ExpansionTile(
                  title: const Text('Monthly breakdown'),
                  subtitle: const Text('Grouped by calendar month'),
                  children: AttendancePeriodReport.groupByMonth(_records).map((month) {
                    final s = month.summary;
                    return ListTile(
                      title: Text(month.label),
                      subtitle: Text(
                        'Present ${s.present} • Late ${s.late} • '
                        'Absent ${s.absent} • Excused ${s.excused} • '
                        '${s.eligible} eligible',
                      ),
                      trailing: Text(
                        s.percentage == null
                            ? 'N/A'
                            : '${s.percentage!.toStringAsFixed(1)}%',
                      ),
                    );
                  }).toList(),
                ),
              ],
              if (_records.any((record) => record.status == AttendanceStatus.absent))
                ListTile(
                  title: const Text('Export absence call follow-ups'),
                  subtitle: const Text(
                    'Download saved parent/guardian call outcomes and reasons as CSV',
                  ),
                  trailing: IconButton(
                    tooltip: 'Share absence follow-up CSV',
                    icon: const Icon(Icons.call_outlined),
                    onPressed: _shareAbsenceFollowupCsv,
                  ),
                ),
              if (_records.isNotEmpty)
                ListTile(
                  title: const Text('Export complete attendance PDF'),
                  subtitle: const Text(
                    'One detailed PDF with every student, parent details and attendance history',
                  ),
                  trailing: IconButton(
                    tooltip: 'Share overall attendance PDF',
                    icon: const Icon(Icons.picture_as_pdf_outlined),
                    onPressed: _shareOverallAttendancePdf,
                  ),
                ),
              if (_records.isNotEmpty)
                ListTile(
                  title: const Text('Export student summary'),
                  subtitle: const Text(
                    'Share one attendance totals row per student as CSV',
                  ),
                  trailing: IconButton(
                    tooltip: 'Share student summary CSV',
                    icon: const Icon(Icons.file_download_outlined),
                    onPressed: _shareStudentSummaryCsv,
                  ),
                ),
              if (_records.isNotEmpty) ...[
                const Padding(
                  padding: EdgeInsets.only(top: 12, bottom: 4),
                  child: Text('Student breakdown'),
                ),
                ...AttendanceStudentReport.groupByStudent(_records).map((student) {
                  final s = student.summary;
                  return Card(
                    child: ExpansionTile(
                      title: Text(attendanceStudentDisplayName(student.studentId, _studentNames)),
                      subtitle: Text('${student.studentId} • ${s.percentage == null
                          ? '${s.total} records • No eligible attendance'
                          : '${s.percentage!.toStringAsFixed(1)}% • ${s.attended} attended of ${s.eligible}'}'),
                      children: [
                        ListTile(dense: true, title: Text(
                          'Present ${s.present} • Late ${s.late} • Absent ${s.absent} • Excused ${s.excused}',
                        )),
                        ListTile(
                          dense: true,
                          leading: const Icon(Icons.picture_as_pdf_outlined),
                          title: const Text('Export this student PDF'),
                          onTap: () => _shareStudentAttendancePdf(student),
                        ),
                        ...student.records.map((record) {
                          final followupKey = '${record.studentId}_${record.dateKey}';
                          final followupReason = _savedFollowups[followupKey];
                          return ListTile(
                            dense: true,
                            title: Text('${record.dateKey} • ${record.status.name}'),
                            subtitle: Text(
                              followupReason == null
                                  ? 'Course: ${record.courseId}'
                                  : 'Course: ${record.courseId} • Call recorded: $followupReason',
                            ),
                            trailing: record.status == AttendanceStatus.absent
                                ? TextButton.icon(
                                    onPressed: () => _recordAbsenceFollowup(record),
                                    icon: const Icon(Icons.call_outlined),
                                    label: Text(followupReason == null ? 'Record call' : 'Update call'),
                                  )
                                : null,
                          );
                        }),
                      ],
                    ),
                  );
                }),
              ],
            ],
          );
        },
      ),
      bottomNavigationBar: const AdminBottomNav(currentRoute: AppRoutes.reports),
    );
  }
}
