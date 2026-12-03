import 'package:flutter/material.dart';
import 'package:school_system/presentation/widgets/Admin/Common/admin_bottom_nav.dart';
import 'package:school_system/routes/app_routes.dart';
import '../../../../../data/utils/csv_exporter.dart';
import '../../../../../data/utils/csv_encoder.dart';
import '../../../../../data/models/attendance_record.dart';
import '../../../../../data/models/attendance_report_summary.dart';
import '../../../../../data/models/student_data_model.dart';
import '../../../../../data/repositories/attendance_repository.dart';
import '../../../../../data/repositories/student_repository.dart';

class StudentReportScreen extends StatefulWidget {
  const StudentReportScreen({super.key});
  @override
  State<StudentReportScreen> createState() => _StudentReportScreenState();
}

class _StudentReportScreenState extends State<StudentReportScreen> {
  final _studentsRepo = StudentRepository();
  final _attendanceRepo = AttendanceRepository();
  List<StudentDataModel> _students = [];
  String? _className, _section, _studentId;
  DateTimeRange? _range;
  List<AttendanceRecord> _records = [];
  bool _loadingStudents = false, _loadingReport = false;
  String? _error;
  int _generation = 0;
  bool _hasGeneratedReport = false;

  List<String> get _classes => _students.map((s) => s.studentClass).toSet().toList()..sort();
  List<String> get _sections => _students.where((s) => s.studentClass == _className).map((s) => s.section).toSet().toList()..sort();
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
      final list = await _studentsRepo.getAllStudents(forceRefresh: true);
      if (mounted) setState(() => _students = list);
    } catch (e) {
      if (mounted) setState(() => _error = 'Student registry load failed: $e');
    } finally { if (mounted) setState(() => _loadingStudents = false); }
  }
  Future<void> _pickRange() async {
    final now = DateTime.now();
    final picked = await showDateRangePicker(context: context, firstDate: DateTime(2000), lastDate: DateTime(now.year + 1), initialDateRange: _range);
    if (picked != null && mounted) setState(() { _generation++; _range = picked; _records = []; _hasGeneratedReport = false; _error = null; _loadingReport = false; });
  }
  Future<void> _generate() async {
    if (_studentId == null || _range == null) { setState(() => _error = 'Select a student and date range.'); return; }
    final generation = ++_generation;
    final id = _studentId!, range = _range!;
    setState(() { _loadingReport = true; _error = null; _records = []; _hasGeneratedReport = false; });
    try {
      final rows = await _attendanceRepo.studentHistory(
        id,
        start: range.start,
        end: range.end,
      );
      if (mounted && generation == _generation) setState(() { _records = rows; _hasGeneratedReport = true; });
    } catch (e) {
      if (mounted && generation == _generation) setState(() { _error = 'Attendance report failed: $e'; _hasGeneratedReport = false; });
    } finally {
      if (mounted && generation == _generation) setState(() => _loadingReport = false);
    }
  }
  String _csv() {
    final student = _selectedStudent;
    return encodeCsvRows([
      ['Student', 'Roll', 'Class', 'Section', 'Course', 'Date', 'Status', 'Note'],
      ..._records.map((record) => [
            student?.fullName ?? '',
            student?.rollNumber ?? '',
            record.className,
            record.section,
            record.courseId,
            record.dateKey,
            record.status.name,
            record.note,
          ]),
    ]);
  }
  Future<void> _shareCsv() async {
    final studentPart = (_selectedStudent?.rollNumber ?? 'student')
        .toString()
        .replaceAll(RegExp(r'[^A-Za-z0-9_-]'), '_');
    try {
      await shareCsvFile(
        csv: _csv(),
        fileName: 'student_attendance_${studentPart}_${AttendanceRecord.dateKeyFor(_range!.start)}_${AttendanceRecord.dateKeyFor(_range!.end)}.csv',
        subject: 'Student attendance report',
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not export CSV: $error')),
      );
    }
  }
  @override
  Widget build(BuildContext context) {
    final student = _selectedStudent;
    final summary = AttendanceReportSummary(_records);
    return Scaffold(
      appBar: AppBar(title: const Text('Student Attendance Report'), actions: [
        IconButton(tooltip: 'Share CSV', icon: const Icon(Icons.share), onPressed: _records.isEmpty ? null : _shareCsv),
      ]),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        if (_loadingStudents) const LinearProgressIndicator(),
        if (!_loadingStudents && _students.isEmpty && _error == null) const Padding(padding: EdgeInsets.only(bottom: 12), child: Text('No students are available in the student registry.')),
        DropdownButtonFormField<String>(value: _className, decoration: const InputDecoration(labelText: 'Class', border: OutlineInputBorder()), items: _classes.map((x) => DropdownMenuItem(value: x, child: Text(x))).toList(), onChanged: (v) => setState(() { _generation++; _className = v; _section = null; _studentId = null; _records = []; _hasGeneratedReport = false; _error = null; _loadingReport = false; })),
        const SizedBox(height: 12),
        DropdownButtonFormField<String>(value: _sections.contains(_section) ? _section : null, decoration: const InputDecoration(labelText: 'Section', border: OutlineInputBorder()), items: _sections.map((x) => DropdownMenuItem(value: x, child: Text(x))).toList(), onChanged: (v) => setState(() { _generation++; _section = v; _studentId = null; _records = []; _hasGeneratedReport = false; _error = null; _loadingReport = false; })),
        const SizedBox(height: 12),
        DropdownButtonFormField<String>(value: _filtered.any((x) => x.uid == _studentId) ? _studentId : null, decoration: const InputDecoration(labelText: 'Student', border: OutlineInputBorder()), items: _filtered.map((x) => DropdownMenuItem(value: x.uid, child: Text('${x.fullName} • Roll ${x.rollNumber}'))).toList(), onChanged: (v) => setState(() { _generation++; _studentId = v; _records = []; _hasGeneratedReport = false; _error = null; _loadingReport = false; })),
        const SizedBox(height: 12),
        OutlinedButton.icon(onPressed: _pickRange, icon: const Icon(Icons.date_range), label: Text(_range == null ? 'Select date range' : '${AttendanceRecord.dateKeyFor(_range!.start)} — ${AttendanceRecord.dateKeyFor(_range!.end)}')),
        const SizedBox(height: 12),
        FilledButton.icon(onPressed: _loadingReport ? null : _generate, icon: const Icon(Icons.analytics), label: const Text('Generate report')),
        if (_loadingReport) const Padding(padding: EdgeInsets.all(16), child: Center(child: CircularProgressIndicator())),
        if (_error != null) Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
        if (_records.isEmpty && !_loadingReport && _error == null && _hasGeneratedReport) const Padding(padding: EdgeInsets.only(top: 12), child: Text('No attendance records found for this student and date range.')),
        if (_records.isEmpty && !_loadingReport && _error == null && !_hasGeneratedReport) const Padding(padding: EdgeInsets.only(top: 12), child: Text('Select a student and date range to generate a report.')),
        if (_records.isNotEmpty) ...[
          Card(child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(student?.fullName ?? 'Student', style: Theme.of(context).textTheme.titleLarge),
            Text('Roll: ${student?.rollNumber ?? '—'} • ${student?.studentClass ?? ''} / ${student?.section ?? ''}'),
            const Divider(),
            Text('Records: ${summary.total}'),
            Text(summary.percentage == null ? 'Attendance rate: N/A' : 'Attendance rate: ${summary.percentage!.toStringAsFixed(1)}%'),
            Text('Present: ${summary.present} • Late: ${summary.late} • Absent: ${summary.absent} • Excused: ${summary.excused}'),
            Text('Eligible: ${summary.eligible} • Attended: ${summary.attended}'),
          ]))),
          ListTile(title: const Text('Share CSV'), subtitle: const Text('Send or save the report as a CSV file'), trailing: IconButton(tooltip: 'Share CSV', onPressed: _shareCsv, icon: const Icon(Icons.share))),
          ..._records.map((r) => Card(child: ListTile(title: Text('${r.dateKey} • ${r.status.name.toUpperCase()}'), subtitle: Text('Course: ${r.courseId}${r.note == null ? '' : '\nNote: ${r.note}'}')))),
        ],
      ]),
      bottomNavigationBar: const AdminBottomNav(currentRoute: AppRoutes.reports),
    );
  }
}
