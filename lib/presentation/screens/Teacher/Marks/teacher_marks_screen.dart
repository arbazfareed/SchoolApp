import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:school_system/data/repositories/course_repository.dart';
import 'package:school_system/data/utils/assessment_identifier.dart';
import 'package:school_system/data/repositories/marks_repository.dart';
import 'package:school_system/presentation/viewmodels/auth_viewmodel.dart';

class TeacherMarksScreen extends StatefulWidget {
  final Map<String, dynamic> classData;
  const TeacherMarksScreen({super.key, required this.classData});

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

  @override
  Widget build(BuildContext context) {
    final data = widget.classData;
    final course = (data['courseId'] ?? '').toString();
    final cls = (data['class'] ?? data['className'] ?? '').toString();
    final section = (data['section'] ?? '').toString();
    final teacher = context.watch<AuthViewModel>().userData?.uid;

    if (course.isEmpty || cls.isEmpty || section.isEmpty || teacher == null) {
      return const Scaffold(
        body: Center(child: Text('Missing teacher or class assignment information.')),
      );
    }

    return Scaffold(
      appBar: AppBar(title: Text('Marks • $cls $section')),
      body: StreamBuilder<List<Map<String, dynamic>>>(
        stream: CourseRepository().watchAssignedRoster(
          courseId: course,
          className: cls,
          section: section,
        ),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(
              child: Text('Roster access failed. Check teacher assignment and enrollment permissions.'),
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
            _scores.putIfAbsent(id, () => TextEditingController());
          }

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              TextField(
                controller: _title,
                decoration: const InputDecoration(labelText: 'Assessment title', border: OutlineInputBorder()),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _type,
                decoration: const InputDecoration(labelText: 'Assessment type (Quiz, Exam, etc.)', border: OutlineInputBorder()),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _max,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(labelText: 'Maximum score', border: OutlineInputBorder()),
              ),
              const SizedBox(height: 12),
              ListTile(
                title: Text('Date: ${_date.toLocal().toString().split(' ')[0]}'),
                trailing: const Icon(Icons.calendar_month),
                onTap: () async {
                  final picked = await showDatePicker(
                    context: context,
                    initialDate: _date,
                    firstDate: DateTime(2000),
                    lastDate: DateTime.now().add(const Duration(days: 365)),
                  );
                  if (picked != null && mounted) setState(() => _date = picked);
                },
              ),
              const Divider(),
              Text('Student scores', style: Theme.of(context).textTheme.titleLarge),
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
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        decoration: const InputDecoration(labelText: 'Score', border: OutlineInputBorder()),
                      ),
                    ),
                  ),
                );
              }),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: _saving ? null : () => _save(teacher, course, cls, section, students),
                icon: _saving
                    ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                    : const Icon(Icons.save),
                label: Text(_saving ? 'Saving...' : 'Save marks for class'),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _save(
    String teacher,
    String course,
    String cls,
    String section,
    List<Map<String, dynamic>> students,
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
        assessmentId: assessmentIdentifier(title: title, type: type, date: _date),
        assessmentTitle: title,
        assessmentType: type,
        date: _date,
        studentScores: entries,
        maxScore: max,
      );
      if (mounted) {
        _message('Saved marks for ${entries.length} students.');
        for (final entry in entries) {
          _scores[entry['studentId'] as String]?.clear();
        }
      }
    } catch (error) {
      _message(error is FormatException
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
