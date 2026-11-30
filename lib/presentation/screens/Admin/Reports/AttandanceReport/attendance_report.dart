import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../../../data/models/attendance_record.dart';
import '../../../../../data/repositories/attendance_repository.dart';

class AttendanceReportScreen extends StatefulWidget {
  const AttendanceReportScreen({super.key});
  @override
  State<AttendanceReportScreen> createState() => _AttendanceReportScreenState();
}
class _AttendanceReportScreenState extends State<AttendanceReportScreen> {
  final _repo = AttendanceRepository();
  final _classController = TextEditingController();
  final _sectionController = TextEditingController();
  final _courseController = TextEditingController();
  DateTime _anchor = DateTime.now();
  String _period = 'Daily';
  bool _loading = false;
  List<AttendanceRecord> _records = [];
  String? _error;
  int _loadGeneration = 0;
  String? _reportScope;

  DateTime get _start {
    final day = DateTime(_anchor.year, _anchor.month, _anchor.day);
    if (_period == 'Weekly') return day.subtract(Duration(days: day.weekday - 1));
    if (_period == 'Monthly') return DateTime(day.year, day.month);
    if (_period == 'Yearly') return DateTime(day.year);
    return day;
  }
  DateTime get _end {
    if (_period == 'Weekly') return _start.add(const Duration(days: 6));
    if (_period == 'Monthly') return DateTime(_start.year, _start.month + 1, 0);
    if (_period == 'Yearly') return DateTime(_start.year, 12, 31);
    return _start;
  }

  Future<void> _load() async {
    if (_classController.text.trim().isEmpty || _sectionController.text.trim().isEmpty) {
      setState(() => _error = 'Enter class and section.');
      return;
    }
    final generation = ++_loadGeneration;
    final className = _classController.text.trim();
    final section = _sectionController.text.trim();
    final courseId = _courseController.text.trim().isEmpty ? null : _courseController.text.trim();
    final start = _start;
    final end = _end;
    setState(() { _loading = true; _error = null; _records = []; _reportScope = null; });
    try {
      final rows = await _repo.classRange(className: className, section: section, start: start, end: end, courseId: courseId);
      if (mounted && generation == _loadGeneration) setState(() {
        _records = rows;
        _reportScope = '$className / $section${courseId == null ? '' : ' / $courseId'} • ${AttendanceRecord.dateKeyFor(start)} — ${AttendanceRecord.dateKeyFor(end)}';
      });
    } catch (error) {
      if (mounted && generation == _loadGeneration) setState(() { _error = 'Could not load report: $error'; _records = []; });
    } finally {
      if (mounted && generation == _loadGeneration) setState(() => _loading = false);
    }
  }
  int _count(AttendanceStatus status) => _records.where((r) => r.status == status).length;
  String get _csv {
    final rows = <String>['Student ID,Course ID,Class,Section,Date,Status,Marked By,Note'];
    for (final record in _records) {
      final values = [record.studentId, record.courseId, record.className, record.section, record.dateKey, record.status.name, record.markedBy, record.note ?? ''];
      rows.add(values.map((v) => '"'+v.replaceAll('"','""')+'"').join(','));
    }
    return rows.join('\n');
  }
  Future<void> _copyCsv() async {
    await Clipboard.setData(ClipboardData(text: _csv));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('CSV copied. Paste into Excel or Sheets.')));
  }
  Future<void> _selectDate() async {
    final selected = await showDatePicker(context: context, initialDate: _anchor, firstDate: DateTime(2000), lastDate: DateTime(2100));
    if (selected != null && mounted) setState(() => _anchor = selected);
  }
  @override
  void dispose() {
    _classController.dispose(); _sectionController.dispose(); _courseController.dispose();
    super.dispose();
  }
  @override
  Widget build(BuildContext context) {
    final total = _records.length;
    final attended = _count(AttendanceStatus.present) + _count(AttendanceStatus.late) + _count(AttendanceStatus.excused);
    final percentage = total == 0 ? 0.0 : 100 * attended / total;
    return Scaffold(
      appBar: AppBar(title: const Text('Attendance Reports'), actions: [
        IconButton(tooltip: 'Copy CSV', icon: const Icon(Icons.download), onPressed: total == 0 ? null : _copyCsv),
      ]),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        TextField(controller: _classController, decoration: const InputDecoration(labelText: 'Class name', border: OutlineInputBorder())),
        const SizedBox(height: 10),
        TextField(controller: _sectionController, decoration: const InputDecoration(labelText: 'Section', border: OutlineInputBorder())),
        const SizedBox(height: 10),
        TextField(controller: _courseController, decoration: const InputDecoration(labelText: 'Course ID (optional)', border: OutlineInputBorder())),
        const SizedBox(height: 12),
        Wrap(spacing: 8, children: ['Daily','Weekly','Monthly','Yearly'].map((period) => ChoiceChip(label: Text(period), selected: _period == period, onSelected: (selected) { if (selected) setState(() => _period = period); })).toList()),
        const SizedBox(height: 12),
        OutlinedButton.icon(onPressed: _selectDate, icon: const Icon(Icons.calendar_month), label: Text('Anchor: ${AttendanceRecord.dateKeyFor(_anchor)}')),
        const SizedBox(height: 8),
        FilledButton.icon(onPressed: _loading ? null : _load, icon: const Icon(Icons.search), label: const Text('Generate report')),
        if (_loading) const Padding(padding: EdgeInsets.all(16), child: Center(child: CircularProgressIndicator())),
        if (_error != null) Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
        if (!_loading && _records.isEmpty && _error == null) const Padding(padding: EdgeInsets.only(top: 12), child: Text('Generate a report to see attendance records.')),
        if (_records.isNotEmpty)
          Card(child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            if (_reportScope != null) Text('Scope: $_reportScope'),
            Text('Attendance entries: $total'),
            Text('Attendance rate: ${percentage.toStringAsFixed(1)}% (present, late or excused entries ÷ all entries)'),
            Text('Present: ${_count(AttendanceStatus.present)}  Absent: ${_count(AttendanceStatus.absent)}'),
            Text('Late: ${_count(AttendanceStatus.late)}  Excused: ${_count(AttendanceStatus.excused)}'),
          ]))),
        if (_records.isNotEmpty) ListTile(title: const Text('Export CSV'), subtitle: const Text('Copy for Excel or Google Sheets'), trailing: IconButton(icon: const Icon(Icons.copy), onPressed: _copyCsv)),
        ..._records.map((r) => ListTile(title: Text(r.studentId), subtitle: Text('${r.dateKey} • ${r.courseId} • ${r.status.name}'))),
      ]),
    );
  }
}
