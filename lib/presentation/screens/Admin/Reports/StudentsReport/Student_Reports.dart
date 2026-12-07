import 'package:flutter/material.dart';
import 'package:school_system/presentation/widgets/Admin/Common/admin_bottom_nav.dart';
import 'package:school_system/routes/app_routes.dart';
import '../../../../../data/utils/csv_exporter.dart';
import '../../../../../data/utils/csv_encoder.dart';
import '../../../../../data/models/attendance_record.dart';
import '../../../../../data/models/attendance_report_summary.dart';
import '../../../../../data/models/mark_record.dart';
import '../../../../../data/models/student_data_model.dart';
import '../../../../../data/repositories/attendance_repository.dart';
import '../../../../../data/repositories/marks_repository.dart';
import '../../../../../data/repositories/student_repository.dart';
import '../../../../../data/repositories/class_registry_repository.dart';
import '../../../../../data/models/student_marks_result.dart';
import 'student_progress_summary.dart';

class StudentReportScreen extends StatefulWidget {
  const StudentReportScreen({super.key});
  @override
  State<StudentReportScreen> createState() => _StudentReportScreenState();
}

class _StudentReportScreenState extends State<StudentReportScreen> {
  final _studentsRepo = StudentRepository();
  final _classRegistryRepo = ClassRegistryRepository();
  Map<String, List<String>> _activeClasses = {};
  final _attendanceRepo = AttendanceRepository();
  final _marksRepo = MarksRepository();
  List<StudentDataModel> _students = [];
  String? _className, _section, _studentId;
  DateTimeRange? _range;
  List<AttendanceRecord> _records = [];
  List<MarkRecord> _marks = [];
  int _invalidMarkCount = 0;
  bool _loadingStudents = false, _loadingReport = false;
  String? _error;
  int _generation = 0;
  bool _hasGeneratedReport = false;

  List<String> get _classes => _activeClasses.keys.toList()..sort();
  List<String> get _sections => _className == null ? <String>[] : (_activeClasses[_className] ?? <String>[]);
  List<StudentDataModel> get _filtered => _students.where((s) => s.studentClass == _className && s.section == _section).toList()..sort((a,b) => a.rollNumber.compareTo(b.rollNumber));
  StudentDataModel? get _selectedStudent {
    for (final s in _filtered) { if (s.uid == _studentId) return s; }
    return null;
  }

  @override
  void initState() { super.initState(); _loadStudents(); }

  Future<void> _loadStudents() async {
    setState(() => _loadingStudents = true);
    try {
      final registry = await _classRegistryRepo.watchActiveClasses().first;
      final list = await _studentsRepo.getAllStudents(forceRefresh: true);
      if (mounted) setState(() {
        _activeClasses = registry;
        _students = list;
        if (!_activeClasses.containsKey(_className)) {
          _className = null;
          _section = null;
          _studentId = null;
          _clearReport();
        } else if (!(_activeClasses[_className] ?? []).contains(_section)) {
          _section = null;
          _studentId = null;
          _clearReport();
        }
        _error = null;
      });
    } catch (e) {
      if (mounted) setState(() => _error = 'Class or student registry load failed: $e');
    } finally { if (mounted) setState(() => _loadingStudents = false); }
  }

  Future<void> _pickRange() async {
    final now = DateTime.now();
    final picked = await showDateRangePicker(context: context, firstDate: DateTime(2000), lastDate: DateTime(now.year + 1), initialDateRange: _range);
    if (picked != null && mounted) setState(() { _clearReport(); _range = picked; });
  }

  void _clearReport() {
    _generation++;
    _records = [];
    _marks = [];
    _invalidMarkCount = 0;
    _hasGeneratedReport = false;
    _error = null;
    _loadingReport = false;
  }

  Future<void> _generate() async {
    if (_studentId == null || _range == null) {
      setState(() => _error = 'Select a class, section, student and date range.');
      return;
    }
    final generation = ++_generation;
    final id = _studentId!, range = _range!;
    setState(() { _loadingReport = true; _error = null; _records = []; _marks = []; _invalidMarkCount = 0; _hasGeneratedReport = false; });
    try {
      // Both histories are scoped to the selected school student. Mark dates
      // are filtered locally because legacy marks do not have a uniform date index.
      final results = await Future.wait<Object>([
        _attendanceRepo.studentHistory(id, start: range.start, end: range.end),
        _marksRepo.watchStudentMarksWithDiagnostics(id).first,
      ]);
      final attendance = results[0] as List<AttendanceRecord>;
      final markResult = results[1] as StudentMarksResult;
      final start = DateTime(range.start.year, range.start.month, range.start.day);
      final end = DateTime(range.end.year, range.end.month, range.end.day, 23, 59, 59, 999);
      final marks = markResult.records.where((mark) =>
          !mark.date.isBefore(start) && !mark.date.isAfter(end)).toList()
        ..sort((a, b) => b.date.compareTo(a.date));
      if (mounted && generation == _generation) {
        setState(() {
          _records = attendance;
          _marks = marks;
          _invalidMarkCount = markResult.invalidRecordCount;
          _hasGeneratedReport = true;
        });
      }
    } catch (e) {
      if (mounted && generation == _generation) setState(() { _error = 'Student progress report failed: $e'; _hasGeneratedReport = false; });
    } finally {
      if (mounted && generation == _generation) setState(() => _loadingReport = false);
    }
  }

  String _csv() {
    final student = _selectedStudent;
    return encodeCsvRows([
      ['Record type', 'Student', 'Roll', 'Class', 'Section', 'Course', 'Assessment', 'Assessment type', 'Date', 'Score', 'Maximum', 'Percentage', 'Attendance status', 'Note'],
      ..._marks.map((mark) => [
        'Academic mark', student?.fullName ?? '', student?.rollNumber ?? '',
        mark.className, mark.section, mark.courseId, mark.assessmentTitle,
        mark.assessmentType, AttendanceRecord.dateKeyFor(mark.date),
        mark.score.toString(), mark.maxScore.toString(),
        mark.percentage.toStringAsFixed(1) + '%', '', '',
      ]),
      ..._records.map((record) => [
        'Attendance', student?.fullName ?? '', student?.rollNumber ?? '',
        record.className, record.section, record.courseId, '', '',
        record.dateKey, '', '', '', record.status.name, record.note ?? '',
      ]),
    ]);
  }

  Future<void> _shareCsv() async {
    final studentPart = (_selectedStudent?.rollNumber ?? 'student').replaceAll(RegExp(r'[^A-Za-z0-9_-]'), '_');
    try {
      await shareCsvFile(
        csv: _csv(),
        fileName: 'student_progress_${studentPart}_${AttendanceRecord.dateKeyFor(_range!.start)}_${AttendanceRecord.dateKeyFor(_range!.end)}.csv',
        subject: 'Student academic progress and attendance report',
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Could not export CSV: $error')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final student = _selectedStudent;
    final attendance = AttendanceReportSummary(_records);
    final progress = StudentProgressSummary(_marks);
    final hasRows = _records.isNotEmpty || _marks.isNotEmpty;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Student Progress Report'),
        actions: [
          IconButton(tooltip: 'Share progress report CSV', icon: const Icon(Icons.share), onPressed: hasRows ? _shareCsv : null),
        ],
      ),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        if (_loadingStudents) const LinearProgressIndicator(),
        if (!_loadingStudents && _activeClasses.isEmpty && _error == null)
          const Padding(padding: EdgeInsets.only(bottom: 12), child: Text('No active classes or sections are configured in the class registry.')),
        if (!_loadingStudents && _activeClasses.isNotEmpty && _students.isEmpty && _error == null)
          const Padding(padding: EdgeInsets.only(bottom: 12), child: Text('No students are available in the student registry.')),
        DropdownButtonFormField<String>(
          value: _classes.contains(_className) ? _className : null,
          decoration: const InputDecoration(labelText: 'Class', border: OutlineInputBorder()),
          items: _classes.map((x) => DropdownMenuItem(value: x, child: Text(x))).toList(),
          onChanged: (v) => setState(() { _clearReport(); _className = v; _section = null; _studentId = null; }),
        ),
        const SizedBox(height: 12),
        DropdownButtonFormField<String>(
          value: _sections.contains(_section) ? _section : null,
          decoration: const InputDecoration(labelText: 'Section', border: OutlineInputBorder()),
          items: _sections.map((x) => DropdownMenuItem(value: x, child: Text(x))).toList(),
          onChanged: (v) => setState(() { _clearReport(); _section = v; _studentId = null; }),
        ),
        const SizedBox(height: 12),
        DropdownButtonFormField<String>(
          value: _filtered.any((x) => x.uid == _studentId) ? _studentId : null,
          decoration: const InputDecoration(labelText: 'Student', border: OutlineInputBorder()),
          items: _filtered.map((x) => DropdownMenuItem(value: x.uid, child: Text('${x.fullName} • Roll ${x.rollNumber}'))).toList(),
          onChanged: (v) => setState(() { _clearReport(); _studentId = v; }),
        ),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: _pickRange,
          icon: const Icon(Icons.date_range),
          label: Text(_range == null ? 'Select report date range' : '${AttendanceRecord.dateKeyFor(_range!.start)} — ${AttendanceRecord.dateKeyFor(_range!.end)}'),
        ),
        const SizedBox(height: 12),
        FilledButton.icon(onPressed: _loadingReport ? null : _generate, icon: const Icon(Icons.analytics), label: const Text('Generate progress report')),
        if (_loadingReport) const Padding(padding: EdgeInsets.all(16), child: Center(child: CircularProgressIndicator())),
        if (_error != null) Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
        if (!hasRows && _invalidMarkCount == 0 && !_loadingReport && _error == null && _hasGeneratedReport)
          const Padding(padding: EdgeInsets.only(top: 12), child: Text('No marks or attendance records were found for this student and date range.')),
        if (!hasRows && !_loadingReport && _error == null && !_hasGeneratedReport)
          const Padding(padding: EdgeInsets.only(top: 12), child: Text('Select a student and date range to generate a progress report.')),
        if (hasRows || _invalidMarkCount > 0) ...[
          _studentHeader(student),
          _academicProgress(progress),
          _courseProgress(progress),
          _assessmentHistory(progress),
          _attendanceProgress(attendance),
          if (_invalidMarkCount > 0)
            Card(color: Theme.of(context).colorScheme.errorContainer, child: Padding(
              padding: const EdgeInsets.all(12),
              child: Text('$_invalidMarkCount saved mark record(s) could not be read and are excluded from academic totals.'),
            )),
          Card(child: ListTile(
            leading: const Icon(Icons.share_outlined),
            title: const Text('Export complete progress report'),
            subtitle: const Text('Includes assessment marks and attendance records in one CSV file'),
            trailing: IconButton(tooltip: 'Share CSV', onPressed: _shareCsv, icon: const Icon(Icons.share)),
          )),
        ],
      ]),
      bottomNavigationBar: const AdminBottomNav(currentRoute: AppRoutes.reports),
    );
  }

  Widget _studentHeader(StudentDataModel? student) => Card(
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(student?.fullName ?? 'Student', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 4),
        Text('Roll: ${student?.rollNumber ?? '—'}  •  Class: ${student?.studentClass ?? '—'}  •  Section: ${student?.section ?? '—'}'),
        Text('Report period: ${AttendanceRecord.dateKeyFor(_range!.start)} to ${AttendanceRecord.dateKeyFor(_range!.end)}'),
      ]),
    ),
  );

  Widget _academicProgress(StudentProgressSummary progress) {
    final theme = Theme.of(context);
    final percent = progress.percentage;
    return Card(child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('Academic performance', style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
        const SizedBox(height: 12),
        Wrap(spacing: 22, runSpacing: 12, children: [
          _metric('Assessments', progress.assessmentCount.toString()),
          _metric('Marks earned', progress.earnedScore.toStringAsFixed(1)),
          _metric('Total possible', progress.possibleScore.toStringAsFixed(1)),
          _metric('Overall percentage', percent == null ? 'N/A' : '${percent.toStringAsFixed(1)}%'),
        ]),
        if (percent != null) ...[
          const SizedBox(height: 12),
          LinearProgressIndicator(value: (percent / 100).clamp(0.0, 1.0).toDouble(), minHeight: 9),
        ],
        if (progress.latest != null)
          Padding(padding: const EdgeInsets.only(top: 10), child: Text('Latest assessment: ${progress.latest!.assessmentTitle} • ${progress.latest!.percentage.toStringAsFixed(1)}%')),
      ]),
    ));
  }

  Widget _courseProgress(StudentProgressSummary progress) => Card(
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('Subject / course performance', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
        const SizedBox(height: 8),
        if (progress.courseSummaries.isEmpty) const Text('No academic marks in this period.'),
        ...progress.courseSummaries.map((course) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Expanded(child: Text(course.courseId, style: const TextStyle(fontWeight: FontWeight.w600))),
              Text(course.percentage == null ? 'N/A' : '${course.percentage!.toStringAsFixed(1)}%'),
            ]),
            const SizedBox(height: 5),
            LinearProgressIndicator(value: ((course.percentage ?? 0) / 100).clamp(0.0, 1.0).toDouble()),
            Text('${course.records.length} assessment(s) • ${course.earnedScore.toStringAsFixed(1)} / ${course.possibleScore.toStringAsFixed(1)}'),
          ]),
        )),
      ]),
    ),
  );

  Widget _assessmentHistory(StudentProgressSummary progress) => Card(
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('Assessment history', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
        const SizedBox(height: 8),
        if (progress.records.isEmpty) const Text('No assessments were recorded in this period.'),
        ...progress.records.reversed.map((mark) => ListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(mark.assessmentTitle),
          subtitle: Text('${mark.courseId} • ${mark.assessmentType} • ${AttendanceRecord.dateKeyFor(mark.date)}'),
          trailing: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.end, children: [
            Text('${mark.score.toStringAsFixed(1)} / ${mark.maxScore.toStringAsFixed(1)}', style: const TextStyle(fontWeight: FontWeight.w600)),
            Text('${mark.percentage.toStringAsFixed(1)}%'),
          ]),
        )),
      ]),
    ),
  );

  Widget _attendanceProgress(AttendanceReportSummary summary) => Card(
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('Attendance progress', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
        const SizedBox(height: 8),
        Wrap(spacing: 16, runSpacing: 10, children: [
          _metric('Attendance rate', summary.percentage == null ? 'N/A' : '${summary.percentage!.toStringAsFixed(1)}%'),
          _metric('Present', summary.present.toString()),
          _metric('Late', summary.late.toString()),
          _metric('Absent', summary.absent.toString()),
          _metric('Excused', summary.excused.toString()),
          _metric('Total records', summary.total.toString()),
        ]),
        const Divider(height: 22),
        if (_records.isEmpty) const Text('No attendance records in this period.'),
        ..._records.map((record) => ListTile(
          dense: true,
          contentPadding: EdgeInsets.zero,
          title: Text('${record.dateKey} • ${record.status.name.toUpperCase()}'),
          subtitle: Text('Course: ${record.courseId}${record.note == null ? '' : ' • ${record.note}'}'),
        )),
      ]),
    ),
  );

  Widget _metric(String label, String value) => SizedBox(
    width: 132,
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(value, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
      Text(label, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: Theme.of(context).colorScheme.onSurface.withOpacity(.65))),
    ]),
  );
}
