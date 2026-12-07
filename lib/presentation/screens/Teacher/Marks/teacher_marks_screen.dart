import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:school_system/data/models/mark_record.dart';
import 'package:school_system/data/repositories/course_repository.dart';
import 'package:school_system/data/repositories/marks_repository.dart';
import 'package:school_system/data/utils/assessment_identifier.dart';
import 'package:school_system/data/utils/assessment_score_prefill.dart';
import 'package:school_system/data/utils/teacher_marks_data_source.dart';
import 'package:school_system/data/models/teacher_marks_result.dart';
import 'package:school_system/presentation/viewmodels/auth_viewmodel.dart';

class TeacherMarksScreen extends StatefulWidget {
  final Map<String, dynamic> classData;
  final TeacherMarksDataSource? marksDataSource;
  final Stream<List<Map<String, dynamic>>> Function({
    required String courseId,
    required String className,
    required String section,
  })? watchRoster;
  final String? teacherId;

  const TeacherMarksScreen({
    super.key,
    required this.classData,
    this.marksDataSource,
    this.watchRoster,
    this.teacherId,
  });

  @override
  State<TeacherMarksScreen> createState() => _TeacherMarksScreenState();
}

class _TeacherMarksScreenState extends State<TeacherMarksScreen> {
  final _title = TextEditingController();
  final _type = TextEditingController(text: 'Exam');
  final _max = TextEditingController(text: '100');
  final Map<String, TextEditingController> _scores = {};
  bool _saving = false;
  DateTime _date = DateTime.now();
  String? _loadedAssessmentId;
  bool _lookupRequested = false;
  late final MarksRepository? _marksRepository;
  late final TeacherMarksDataSource _marksDataSource;
  late Stream<List<Map<String, dynamic>>> _rosterStream;
  int _rosterRevision = 0;
  String? _boundTeacherId;

  @override
  void initState() {
    super.initState();
    if (widget.marksDataSource == null) {
      _marksRepository = MarksRepository();
    } else {
      _marksRepository = null;
    }
    _marksDataSource = widget.marksDataSource ??
        TeacherMarksDataSource(
          watchMarks: _marksRepository!.watchClassMarksWithDiagnostics,
        );
    _boundTeacherId = widget.teacherId;
    _bindRosterStream();
  }

  String _rosterIdentity(Map<String, dynamic> data) =>
      '${data['courseId'] ?? ''}|'
      '${data['class'] ?? data['className'] ?? ''}|'
      '${data['section'] ?? ''}';

  Stream<List<Map<String, dynamic>>> _createRosterStream() {
    final data = widget.classData;
    final courseId = (data['courseId'] ?? '').toString();
    final className = (data['class'] ?? data['className'] ?? '').toString();
    final section = (data['section'] ?? '').toString();
    final injectedRoster = widget.watchRoster;
    if (injectedRoster != null) {
      return injectedRoster(
        courseId: courseId,
        className: className,
        section: section,
      );
    }
    // Construct Firestore-backed dependencies only on the production path.
    // Widget tests can inject a roster stream without initializing Firebase.
    return CourseRepository().watchAssignedRoster(
      courseId: courseId,
      className: className,
      section: section,
    );
  }

  void _bindRosterStream({bool clearAssessment = false}) {
    _rosterRevision++;
    if (clearAssessment) {
      _loadedAssessmentId = null;
      _lookupRequested = false;
      _title.clear();
      _type.text = 'Exam';
      _max.text = '100';
      for (final controller in _scores.values) {
        controller.clear();
      }
    }
    _rosterStream = _createRosterStream();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final currentTeacherId = widget.teacherId ??
        Provider.of<AuthViewModel>(context, listen: false).userData?.uid;
    if (_boundTeacherId != currentTeacherId) {
      _boundTeacherId = currentTeacherId;
      _bindRosterStream(clearAssessment: true);
    }
  }

  @override
  void didUpdateWidget(covariant TeacherMarksScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    final classChanged = _rosterIdentity(oldWidget.classData) !=
        _rosterIdentity(widget.classData);
    final teacherChanged = oldWidget.teacherId != widget.teacherId;
    if (classChanged || teacherChanged ||
        oldWidget.watchRoster != widget.watchRoster) {
      _boundTeacherId = widget.teacherId ??
          Provider.of<AuthViewModel>(context, listen: false).userData?.uid;
      // Never carry a previous class/teacher's roster snapshot or scores into
      // the replacement context.
      _bindRosterStream(clearAssessment: true);
    }
  }

  void _retryRoster() {
    setState(_bindRosterStream);
  }

  @override
  void dispose() {
    _title.dispose();
    _type.dispose();
    _max.dispose();
    for (final controller in _scores.values) {
      controller.dispose();
    }
    super.dispose();
  }

  String? get _currentAssessmentId {
    if (_title.text.trim().isEmpty || _type.text.trim().isEmpty) return null;
    try {
      return assessmentIdentifier(title: _title.text, type: _type.text, date: _date);
    } on ArgumentError {
      return null;
    }
  }

  void _assessmentDetailsChanged() {
    setState(() {
      _loadedAssessmentId = null;
      _lookupRequested = false;
      for (final controller in _scores.values) {
        controller.clear();
      }
    });
  }

  void _loadExistingScores(String assessmentId, List<MarkRecord> records) {
    if (_loadedAssessmentId == assessmentId) return;
    _loadedAssessmentId = assessmentId;
    for (final controller in _scores.values) {
      controller.clear();
    }
    final scores = assessmentScoresByStudent(records);
    for (final entry in scores.entries) {
      _scores.putIfAbsent(entry.key, TextEditingController.new).text = entry.value;
    }
    if (records.isNotEmpty) {
      _max.text = records.first.maxScore.toString();
    }
  }

  @override
  Widget build(BuildContext context) {
    final data = widget.classData;
    final course = (data['courseId'] ?? '').toString();
    final cls = (data['class'] ?? data['className'] ?? '').toString();
    final section = (data['section'] ?? '').toString();
    final teacher = widget.teacherId ?? context.watch<AuthViewModel>().userData?.uid;

    if (course.isEmpty || cls.isEmpty || section.isEmpty || teacher == null) {
      return const Scaffold(
        body: Center(child: Text('Missing teacher or class assignment information.')),
      );
    }

    return Scaffold(
      appBar: AppBar(title: Text('Marks • $cls $section')),
      body: StreamBuilder<List<Map<String, dynamic>>>(
        key: ValueKey(_rosterRevision),
        stream: _rosterStream,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 24),
                    child: Text(
                      'Roster access failed. Check teacher assignment and enrollment permissions.',
                      textAlign: TextAlign.center,
                    ),
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: _retryRoster,
                    icon: const Icon(Icons.refresh),
                    label: const Text('Retry roster'),
                  ),
                ],
              ),
            );
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final students = snapshot.data!;
          if (students.isEmpty) {
            return const Center(child: Text('No active enrolled students in this class.'));
          }
          for (final student in students) {
            final id = (student['studentId'] ?? '').toString();
            if (id.isNotEmpty) {
              _scores.putIfAbsent(id, TextEditingController.new);
            }
          }

          final assessmentId = _lookupRequested ? _currentAssessmentId : null;
          if (assessmentId == null) {
            return _buildForm(
              teacher: teacher,
              course: course,
              cls: cls,
              section: section,
              students: students,
              assessmentId: null,
              marks: const [],
              invalidRecordCount: 0,
              loading: false,
              loadError: false,
              identityMismatch: false,
              onRetryMarks: null,
            );
          }

          return StreamBuilder<TeacherMarksResult>(
            key: ValueKey(assessmentId),
            stream: _marksDataSource.marksFor(
              courseId: course,
              className: cls,
              section: section,
              assessmentId: assessmentId,
            ),
            builder: (context, marksSnapshot) {
              final loading = marksSnapshot.connectionState == ConnectionState.waiting &&
                  !marksSnapshot.hasData;
              final result = marksSnapshot.data;
              final records = result?.records ?? const <MarkRecord>[];
              final invalidRecordCount = result?.invalidRecordCount ?? 0;
              final identityMismatch = records.any((record) =>
                  record.assessmentTitle.trim() != _title.text.trim() ||
                  record.assessmentType.trim() != _type.text.trim());
              final loadError = marksSnapshot.hasError || identityMismatch;
              if (!loading && !loadError && marksSnapshot.hasData) {
                _loadExistingScores(assessmentId, records);
              }
              return _buildForm(
                teacher: teacher,
                course: course,
                cls: cls,
                section: section,
                students: students,
                assessmentId: assessmentId,
                marks: records,
                invalidRecordCount: invalidRecordCount,
                loading: loading,
                loadError: loadError,
                identityMismatch: identityMismatch,
                onRetryMarks: identityMismatch
                    ? null
                    : () {
                        setState(() => _marksDataSource.retryMarks(
                              courseId: course,
                              className: cls,
                              section: section,
                              assessmentId: assessmentId,
                            ));
                      },
              );
            },
          );
        },
      ),
    );
  }

  Widget _buildForm({
    required String teacher,
    required String course,
    required String cls,
    required String section,
    required List<Map<String, dynamic>> students,
    required String? assessmentId,
    required List<MarkRecord> marks,
    required int invalidRecordCount,
    required bool loading,
    required bool loadError,
    required bool identityMismatch,
    required VoidCallback? onRetryMarks,
  }) {
    final hasExisting = marks.isNotEmpty;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        TextField(
          controller: _title,
          enabled: !_saving,
          onChanged: (_) => _assessmentDetailsChanged(),
          maxLength: 200,
          decoration: const InputDecoration(labelText: 'Assessment title', border: OutlineInputBorder()),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _type,
          enabled: !_saving,
          onChanged: (_) => _assessmentDetailsChanged(),
          maxLength: 50,
          decoration: const InputDecoration(labelText: 'Assessment type (Quiz, Exam, etc.)', border: OutlineInputBorder()),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _max,
          enabled: !hasExisting && !loading && !loadError && !_saving,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: const InputDecoration(labelText: 'Maximum score', border: OutlineInputBorder()),
        ),
        if (hasExisting)
          const Padding(
            padding: EdgeInsets.only(top: 6),
            child: Text(
              'The maximum score is locked because this assessment already has saved marks.',
              style: TextStyle(fontSize: 12),
            ),
          ),
        const SizedBox(height: 12),
        ListTile(
          title: Text('Date: ${_date.toLocal().toString().split(' ')[0]}'),
          trailing: const Icon(Icons.calendar_month),
          onTap: _saving ? null : () async {
            final picked = await showDatePicker(
              context: context,
              initialDate: _date,
              firstDate: DateTime(2000),
              lastDate: DateTime.now().add(const Duration(days: 365)),
            );
            if (picked != null && mounted) {
              setState(() {
                _date = picked;
                _loadedAssessmentId = null;
                _lookupRequested = false;
                for (final controller in _scores.values) {
                  controller.clear();
                }
              });
            }
          },
        ),
        const Divider(),
        if (invalidRecordCount > 0)
          Card(
            color: Theme.of(context).colorScheme.errorContainer,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Text(
                '$invalidRecordCount saved mark record(s) could not be displayed because their data is invalid. Valid student scores remain available; review the affected records before relying on this assessment.',
                style: TextStyle(color: Theme.of(context).colorScheme.onErrorContainer),
              ),
            ),
          ),
        if (assessmentId == null)
          Text(
            _currentAssessmentId == null
                ? 'Enter an assessment title and type, then load saved marks.'
                : 'Load this assessment to check for previously saved scores.',
          )
        else if (loading)
          const LinearProgressIndicator()
        else if (identityMismatch)
          const Text(
            'This long assessment title/type shares an ID with a different saved assessment. Change the title or type to make it unique; existing marks have not been loaded or changed.',
            style: TextStyle(color: Colors.red),
          )
        else if (loadError)
          const Text(
            'Could not load existing marks. Saving is disabled to avoid overwriting an assessment without checking its current scores.',
            style: TextStyle(color: Colors.red),
          )
        else
          Text(
            hasExisting
                ? 'Existing assessment loaded — edit scores and save your changes.'
                : 'No saved marks found for this assessment. Enter scores below.',
            style: TextStyle(color: hasExisting ? Colors.green.shade700 : null),
          ),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: _saving || loading || identityMismatch || _currentAssessmentId == null
              ? null
              : loadError && onRetryMarks != null
                  ? onRetryMarks
                  : () {
                      setState(() {
                        _lookupRequested = true;
                        _loadedAssessmentId = null;
                        for (final controller in _scores.values) {
                          controller.clear();
                        }
                      });
                    },
          icon: Icon(loadError && onRetryMarks != null ? Icons.refresh : Icons.manage_search),
          label: Text(loadError && onRetryMarks != null
              ? 'Retry loading marks'
              : 'Load existing marks'),
        ),
        const SizedBox(height: 12),
        Text('Student scores', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 4),
        Text(
          'Only students with a score entered are saved. Blank scores are left unchanged.',
          style: Theme.of(context).textTheme.bodySmall,
        ),
        ...students.map((student) {
          final id = (student['studentId'] ?? '').toString();
          return Card(
            child: ListTile(
              title: Text((student['studentName'] ?? 'Student').toString()),
              subtitle: Text('Roll: ${student['rollNumber'] ?? '—'}'),
              trailing: SizedBox(
                width: 100,
                child: TextField(
                  controller: _scores[id],
                  enabled: assessmentId != null && !loading && !loadError && !_saving,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(labelText: 'Score', border: OutlineInputBorder()),
                ),
              ),
            ),
          );
        }),
        const SizedBox(height: 16),
        FilledButton.icon(
          onPressed: _saving || assessmentId == null || loading || loadError
              ? null
              : () => _save(teacher, course, cls, section, students, assessmentId),
          icon: _saving
              ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
              : const Icon(Icons.save),
          label: Text(_saving ? 'Saving...' : hasExisting ? 'Update entered scores' : 'Save entered scores'),
        ),
      ],
    );
  }

  Future<void> _save(
    String teacher,
    String course,
    String cls,
    String section,
    List<Map<String, dynamic>> students,
    String assessmentId,
  ) async {
    final title = _title.text.trim();
    final type = _type.text.trim();
    final max = double.tryParse(_max.text.trim());
    if (title.isEmpty || type.isEmpty || max == null || !max.isFinite || max <= 0) {
      _message('Enter assessment title, type and a valid maximum score.');
      return;
    }

    final entries = <Map<String, dynamic>>[];
    try {
      for (final student in students) {
        final id = (student['studentId'] ?? '').toString();
        final scoreText = _scores[id]?.text.trim() ?? '';
        if (scoreText.isEmpty) continue;
        final score = double.tryParse(scoreText);
        if (score == null || !score.isFinite || score < 0 || score > max) {
          throw FormatException('Score for ${student['studentName']} must be between 0 and $max.');
        }
        entries.add({'studentId': id, 'score': score});
      }
      if (entries.isEmpty) {
        _message('Enter at least one student score.');
        return;
      }
      setState(() => _saving = true);
      await MarksRepository().saveAssessment(
        teacherId: teacher,
        courseId: course,
        className: cls,
        section: section,
        assessmentId: assessmentId,
        assessmentTitle: title,
        assessmentType: type,
        date: _date,
        studentScores: entries,
        maxScore: max,
      );
      if (mounted) {
        final unchangedCount = students.length - entries.length;
        _message(
          'Saved scores for ${entries.length} students. '
          '${unchangedCount} blank score(s) were left unchanged.',
        );
      }
    } catch (error) {
      _message(error is FormatException
          ? error.message.toString()
          : error is StateError
              ? error.message.toString()
              : 'Unable to save marks. Please verify your access and try again.');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _message(String message) {
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }
}
