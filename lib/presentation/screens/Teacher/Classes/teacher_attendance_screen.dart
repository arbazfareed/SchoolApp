import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:school_system/data/models/attendance_record.dart';
import 'package:school_system/data/repositories/attendance_repository.dart';
import 'package:school_system/data/repositories/course_repository.dart';
import 'package:school_system/data/utils/teacher_attendance_save_policy.dart';

typedef TeacherAttendanceRosterStreamFactory = Stream<List<Map<String, dynamic>>> Function(
  String courseId,
  String className,
  String section,
);
typedef TeacherAttendanceLoader = Future<List<AttendanceRecord>> Function(
  String courseId,
  String className,
  String section,
  String dateKey,
);
typedef TeacherAttendanceSaver = Future<void> Function(
  List<AttendanceRecord> records,
);

class TeacherAttendanceScreen extends StatefulWidget {
  final Map<String, dynamic> classData;
  final TeacherAttendanceRosterStreamFactory? rosterStreamFactory;
  final TeacherAttendanceLoader? existingAttendanceLoader;
  final TeacherAttendanceSaver? attendanceSaver;
  final String? teacherId;

  const TeacherAttendanceScreen({
    super.key,
    required this.classData,
    this.rosterStreamFactory,
    this.existingAttendanceLoader,
    this.attendanceSaver,
    this.teacherId,
  });

  @override
  State<TeacherAttendanceScreen> createState() => _TeacherAttendanceScreenState();
}

class _TeacherAttendanceScreenState extends State<TeacherAttendanceScreen> {
  late Stream<List<Map<String, dynamic>>> _rosterStream;
  int _rosterRevision = 0;
  DateTime _date = DateTime.now();
  bool _saving = false, _loadingExisting = true;
  String? _loadError;
  int _loadToken = 0;
  final Map<String, AttendanceStatus> _status = {};
  final Map<String, TextEditingController> _noteControllers = {};
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  List<Map<String, dynamic>> _students = [];
  List<AttendanceRecord> _existing = [];

  int get _unmarkedCount => _students.where((student) {
        final id = (student['studentId'] ?? student['id'] ?? '').toString().trim();
        return id.isEmpty || (_status[id] == null && _existingStatusFor(id) == null);
      }).length;

  bool get _canSave => canSaveTeacherAttendance(
        rosterCount: _students.length,
        unmarkedCount: _unmarkedCount,
        saving: _saving,
        loadingExisting: _loadingExisting,
        existingAttendanceLoadFailed: _loadError != null,
      );

  String get _dateKey => AttendanceRecord.dateKeyFor(_date);
  String get _course => (widget.classData['courseId'] ?? '').toString();
  String get _class => (widget.classData['class'] ?? widget.classData['className'] ?? '').toString();
  String get _section => (widget.classData['section'] ?? '').toString();

  String _rosterIdentity(Map<String, dynamic> data) =>
      '${data['courseId'] ?? ''}|'
      '${data['class'] ?? data['className'] ?? ''}|'
      '${data['section'] ?? ''}';

  Future<void> _loadExisting() async {
    final token = ++_loadToken;
    final requestedDate = _dateKey;
    if (mounted) {
      setState(() {
        _loadingExisting = true;
        _loadError = null;
      });
    }
    try {
      final loader = widget.existingAttendanceLoader;
      final records = loader != null
          ? await loader(_course, _class, _section, requestedDate)
          : await AttendanceRepository().classDate(
              _course, _class, _section, requestedDate);
      if (!mounted || token != _loadToken || requestedDate != _dateKey) return;
      _existing = records;
      _status.clear();
      for (final controller in _noteControllers.values) {
        controller.dispose();
      }
      _noteControllers.clear();
      for (final record in records) {
        _status[record.studentId] = record.status;
        _noteControllers[record.studentId] =
            TextEditingController(text: record.note ?? '');
      }
    } catch (_) {
      if (mounted && token == _loadToken) {
        setState(() {
          _loadError = 'Could not load saved attendance. Retry before marking or saving.';
        });
      }
    } finally {
      if (mounted && token == _loadToken) setState(() => _loadingExisting = false);
    }
  }

  Future<void> _chooseDate() async {
    if (_saving) return;
    final selected = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
    );
    if (selected != null && mounted && AttendanceRecord.dateKeyFor(selected) != _dateKey) {
      setState(() {
        _date = selected;
        _existing = [];
        _status.clear();
      });
      await _loadExisting();
    }
  }

  AttendanceStatus? _existingStatusFor(String studentId) {
    for (final record in _existing) {
      if (record.studentId == studentId) return record.status;
    }
    return null;
  }

  Future<void> _save() async {
    if (!_canSave) return;
    final uid = widget.teacherId ?? FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please sign in again.')),
      );
      return;
    }
    final targetDate = _dateKey;
    final roster = List<Map<String, dynamic>>.from(_students);
    final priorRecords = {for (final record in _existing) record.studentId: record};
    final chosenStatuses = Map<String, AttendanceStatus>.from(_status);
    setState(() => _saving = true);
    var saved = 0;
    try {
      final now = DateTime.now();
      final records = <AttendanceRecord>[];
      for (final student in roster) {
        final id = (student['studentId'] ?? student['id'] ?? '').toString().trim();
        if (id.isEmpty) continue;
        final prior = priorRecords[id];
        final status = chosenStatuses[id] ?? prior?.status;
        if (status == null) {
          throw StateError('Select an attendance status for every student before saving.');
        }
        records.add(AttendanceRecord(
          studentId: id,
          courseId: _course,
          className: _class,
          section: _section,
          dateKey: targetDate,
          status: status,
          markedBy: uid,
          createdAt: prior?.createdAt ?? now,
          updatedAt: now,
          note: _noteControllers[id]?.text.trim().isEmpty == true
              ? null
              : _noteControllers[id]?.text.trim(),
        ));
      }
      final saver = widget.attendanceSaver;
      if (saver != null) {
        await saver(records);
      } else {
        await AttendanceRepository().saveAll(records);
      }
      saved = records.length;
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Attendance saved for $saved students.')),
        );
      }
      if (targetDate == _dateKey) await _loadExisting();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Attendance save failed. No changes were saved. Please retry. Details: $e')),
        );
      }
      if (targetDate == _dateKey) await _loadExisting();
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    for (final controller in _noteControllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    _bindRosterStream();
    _loadExisting();
  }

  Stream<List<Map<String, dynamic>>> _createRosterStream() {
    final factory = widget.rosterStreamFactory;
    return factory != null
        ? factory(_course, _class, _section)
        : CourseRepository().watchAssignedRoster(
            courseId: _course,
            className: _class,
            section: _section,
          );
  }

  void _bindRosterStream() {
    _rosterRevision++;
    for (final controller in _noteControllers.values) {
      controller.dispose();
    }
    _noteControllers.clear();
    _loadToken++;
    _students = [];
    _existing = [];
    _status.clear();
    _searchController.clear();
    _searchQuery = '';
    _loadError = null;
    _loadingExisting = true;
    _rosterStream = _createRosterStream();
  }

  @override
  void didUpdateWidget(covariant TeacherAttendanceScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_rosterIdentity(oldWidget.classData) != _rosterIdentity(widget.classData) ||
        oldWidget.rosterStreamFactory != widget.rosterStreamFactory ||
        oldWidget.existingAttendanceLoader != widget.existingAttendanceLoader) {
      _bindRosterStream();
      _loadExisting();
    }
  }

  TextEditingController _noteControllerFor(String studentId) =>
      _noteControllers.putIfAbsent(
        studentId,
        () => TextEditingController(),
      );

  void _retryRoster() {
    setState(_bindRosterStream);
    _loadExisting();
  }

  @override
  Widget build(BuildContext context) {
    if (_course.isEmpty || _class.isEmpty || _section.isEmpty) {
      return const Scaffold(body: Center(child: Text('Class assignment details are missing.')));
    }
    return Scaffold(
      appBar: AppBar(
        title: Text('Attendance • $_class $_section'),
        actions: [IconButton(icon: const Icon(Icons.calendar_month), tooltip: 'Choose date', onPressed: _saving ? null : _chooseDate)],
      ),
      body: StreamBuilder<List<Map<String, dynamic>>>(
        key: ValueKey(_rosterRevision),
        stream: _rosterStream,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.cloud_off_outlined, size: 44),
                    const SizedBox(height: 12),
                    const Text(
                      'Could not load the enrolled student roster. Check your connection and class assignment, then retry.',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                      onPressed: _saving ? null : _retryRoster,
                      icon: const Icon(Icons.refresh),
                      label: const Text('Retry roster'),
                    ),
                  ],
                ),
              ),
            );
          }
          if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
          _students = snapshot.data ?? [];
          if (_students.isEmpty) return const Center(child: Text('No enrolled students in this class.'));
          final query = _searchQuery.trim().toLowerCase();
          final visibleStudents = _students.where((student) {
            if (query.isEmpty) return true;
            final name = (student['studentName'] ?? 'Student').toString().toLowerCase();
            final roll = (student['rollNumber'] ?? '').toString().toLowerCase();
            return name.contains(query) || roll.contains(query);
          }).toList();
          var presentCount = 0;
          var absentCount = 0;
          var lateCount = 0;
          var excusedCount = 0;
          for (final student in _students) {
            final id = (student['studentId'] ?? student['id'] ?? '').toString();
            switch (_status[id] ?? _existingStatusFor(id)) {
              case null:
                break;
              case AttendanceStatus.present:
                presentCount++;
                break;
              case AttendanceStatus.absent:
                absentCount++;
                break;
              case AttendanceStatus.late:
                lateCount++;
                break;
              case AttendanceStatus.excused:
                excusedCount++;
                break;
            }
          }
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
                child: Row(children: [
                  Expanded(child: Text('Date: $_dateKey', style: Theme.of(context).textTheme.titleMedium)),
                  Text('${_existing.length} saved'),
                ]),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: TextField(
                  controller: _searchController,
                  onChanged: (value) => setState(() => _searchQuery = value),
                  decoration: InputDecoration(
                    prefixIcon: const Icon(Icons.search),
                    hintText: 'Search students by name or roll number',
                    suffixIcon: _searchQuery.isEmpty
                        ? null
                        : IconButton(
                            tooltip: 'Clear search',
                            icon: const Icon(Icons.clear),
                            onPressed: () {
                              _searchController.clear();
                              setState(() => _searchQuery = '');
                            },
                          ),
                    border: const OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
              ),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                child: Row(
                  children: [
                    Chip(label: Text('Present $presentCount')),
                    const SizedBox(width: 6),
                    Chip(label: Text('Absent $absentCount')),
                    const SizedBox(width: 6),
                    Chip(label: Text('Late $lateCount')),
                    const SizedBox(width: 6),
                    Chip(label: Text('Excused $excusedCount')),
                    Chip(label: Text('Not marked $_unmarkedCount')),
                  ],
                ),
              ),
              if (_loadingExisting) const LinearProgressIndicator(),
              if (_loadError != null)
                MaterialBanner(
                  content: Text(_loadError!),
                  actions: [
                    TextButton(
                      onPressed: _saving ? null : _loadExisting,
                      child: const Text('Retry'),
                    ),
                  ],
                ),
              Expanded(
                child: visibleStudents.isEmpty
                    ? Center(
                        child: Text(query.isEmpty
                            ? 'No enrolled students in this class.'
                            : 'No students match this search.'),
                      )
                    : ListView.builder(
                  itemCount: visibleStudents.length,
                  itemBuilder: (context, index) {
                    final student = visibleStudents[index];
                    final id = (student['studentId'] ?? student['id'] ?? '').toString();
                    final name = (student['studentName'] ?? 'Student').toString();
                    final roll = (student['rollNumber'] ?? '—').toString();
                    final value = _status[id] ?? _existingStatusFor(id);
                    return Card(
                      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(name, style: const TextStyle(fontWeight: FontWeight.w600)),
                          Text('Roll No. $roll'),
                          const SizedBox(height: 8),
                          TextField(
                            controller: _noteControllerFor(id),
                            maxLength: 500,
                            maxLines: 2,
                            minLines: 1,
                            decoration: const InputDecoration(
                              labelText: 'Reason / note (optional)',
                              hintText: 'Add context for this attendance record',
                              border: OutlineInputBorder(),
                              isDense: true,
                            ),
                          ),
                          if (value == null)
                            const Padding(
                              padding: EdgeInsets.only(bottom: 8),
                              child: Text('Not marked', style: TextStyle(fontWeight: FontWeight.w600)),
                            ),
                          Wrap(
                            spacing: 6,
                            children: AttendanceStatus.values.map((status) => ChoiceChip(
                              label: Text(status.name.toUpperCase()),
                              selected: value == status,
                              onSelected: _saving || _loadingExisting || _loadError != null
                                ? null
                                : (_) => setState(() => _status[id] = status),
                            )).toList(),
                          ),
                        ]),
                      ),
                    );
                  },
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(12),
                child: SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: _canSave ? _save : null,
                    icon: _saving ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.save),
                    label: Text(_saving
                        ? 'Saving...'
                        : _unmarkedCount > 0
                            ? 'Mark $_unmarkedCount remaining'
                            : 'Save Attendance'),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
