import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:school_system/data/models/homework_assignment.dart';
import 'package:school_system/data/models/homework_submission.dart';
import 'package:school_system/data/repositories/course_repository.dart';
import 'package:school_system/data/repositories/homework_repository.dart';
import 'package:school_system/presentation/viewmodels/auth_viewmodel.dart';

typedef TeacherHomeworkAssignmentStreamFactory =
    Stream<List<Map<String, dynamic>>> Function(String teacherId);
typedef TeacherHomeworkStreamFactory =
    Stream<List<HomeworkAssignment>> Function(String teacherId);
typedef TeacherHomeworkCreator = Future<String> Function({
  required String teacherId,
  required String courseId,
  required String className,
  required String section,
  required String title,
  required String instructions,
  DateTime? dueAt,
  bool isPublished,
});
typedef TeacherHomeworkUpdater = Future<void> Function(HomeworkAssignment assignment);
typedef TeacherHomeworkSubmissionStreamFactory = Stream<List<HomeworkSubmission>> Function({
  required String teacherId,
  required String homeworkId,
});

class TeacherHomeworkScreen extends StatefulWidget {
  const TeacherHomeworkScreen({
    super.key,
    this.teacherId,
    this.assignmentStreamFactory,
    this.homeworkStreamFactory,
    this.createHomework,
    this.updateHomework,
    this.submissionStreamFactory,
  });

  final String? teacherId;
  final TeacherHomeworkAssignmentStreamFactory? assignmentStreamFactory;
  final TeacherHomeworkStreamFactory? homeworkStreamFactory;
  final TeacherHomeworkCreator? createHomework;
  final TeacherHomeworkUpdater? updateHomework;
  final TeacherHomeworkSubmissionStreamFactory? submissionStreamFactory;

  @override
  State<TeacherHomeworkScreen> createState() => _TeacherHomeworkScreenState();
}

class _TeacherHomeworkScreenState extends State<TeacherHomeworkScreen> {
  String? _teacherId;
  Stream<List<Map<String, dynamic>>>? _assignments;
  Stream<List<HomeworkAssignment>>? _homework;
  int _revision = 0;
  bool _openingForm = false;

  String? _resolveTeacherId() => widget.teacherId ??
      Provider.of<AuthViewModel>(context, listen: false).userData?.uid;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final id = _resolveTeacherId()?.trim();
    if (id != _teacherId) _bind(id);
  }

  @override
  void didUpdateWidget(covariant TeacherHomeworkScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.teacherId != widget.teacherId ||
        oldWidget.assignmentStreamFactory != widget.assignmentStreamFactory ||
        oldWidget.homeworkStreamFactory != widget.homeworkStreamFactory) {
      _bind(_resolveTeacherId()?.trim());
    }
  }

  void _bind(String? id) {
    _revision++;
    _teacherId = id;
    if (id == null || id.isEmpty) {
      _assignments = null;
      _homework = null;
      return;
    }
    _assignments = widget.assignmentStreamFactory?.call(id) ??
        CourseRepository().watchTeacherAssignments(id);
    _homework = widget.homeworkStreamFactory?.call(id) ??
        HomeworkRepository().watchTeacherAssignments(id);
  }

  void _retry() => setState(() => _bind(_teacherId));

  Future<void> _showHomeworkDialog(
    List<Map<String, dynamic>> assignments, {
    HomeworkAssignment? existing,
  }) async {
    if (_openingForm || assignments.isEmpty || _teacherId == null) return;
    _openingForm = true;
    var titleValue = existing?.title ?? '';
    var instructionsValue = existing?.instructions ?? '';
    final formKey = GlobalKey<FormState>();
    var selected = existing == null
        ? _assignmentKey(assignments.first)
        : '${existing.courseId}|${existing.className}|${existing.section}';
    DateTime? dueAt = existing?.dueAt;
    var isPublished = existing?.isPublished ?? true;
    var saving = false;
    try {
      await showDialog<void>(
        context: context,
        builder: (dialogContext) => StatefulBuilder(
          builder: (context, setDialogState) {
            Future<void> saveHomework({required bool publish}) async {
              if (!formKey.currentState!.validate()) return;
              setDialogState(() => saving = true);
              try {
                if (existing != null) {
                  final updated = HomeworkAssignment(
                    id: existing.id,
                    teacherId: existing.teacherId,
                    courseId: existing.courseId,
                    className: existing.className,
                    section: existing.section,
                    title: titleValue.trim(),
                    instructions: instructionsValue.trim(),
                    dueAt: dueAt,
                    isPublished: isPublished,
                    createdAt: existing.createdAt,
                    updatedAt: DateTime.now(),
                  );
                  final update = widget.updateHomework;
                  if (update != null) {
                    await update(updated);
                  } else {
                    await HomeworkRepository().update(updated);
                  }
                } else {
                  final assignment = assignments.firstWhere(
                    (item) => _assignmentKey(item) == selected,
                  );
                  final create = widget.createHomework;
                  if (create != null) {
                    await create(
                      teacherId: _teacherId!,
                      courseId: (assignment['courseId'] ?? '').toString(),
                      className: (assignment['class'] ?? assignment['className'] ?? '').toString(),
                      section: (assignment['section'] ?? '').toString(),
                      title: titleValue.trim(),
                      instructions: instructionsValue.trim(),
                      dueAt: dueAt,
                      isPublished: publish,
                    );
                  } else {
                    await HomeworkRepository().create(
                      teacherId: _teacherId!,
                      courseId: (assignment['courseId'] ?? '').toString(),
                      className: (assignment['class'] ?? assignment['className'] ?? '').toString(),
                      section: (assignment['section'] ?? '').toString(),
                      title: titleValue.trim(),
                      instructions: instructionsValue.trim(),
                      dueAt: dueAt,
                      isPublished: publish,
                    );
                  }
                }
                if (dialogContext.mounted) Navigator.pop(dialogContext);
                if (mounted) {
                  final message = existing == null
                      ? (publish ? 'Homework published successfully.' : 'Draft saved successfully.')
                      : (existing.isPublished != isPublished
                          ? (isPublished ? 'Homework published successfully.' : 'Homework moved to drafts.')
                          : 'Homework updated successfully.');
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(message)),
                  );
                }
              } catch (_) {
                if (dialogContext.mounted) {
                  setDialogState(() => saving = false);
                }
                if (mounted) {
                  final message = existing == null
                      ? (publish ? 'Could not publish homework. Check your assignment and try again.' : 'Could not save draft. Check your assignment and try again.')
                      : 'Could not update homework. Please try again.';
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(message)),
                  );
                }
              }
            }

            return AlertDialog(
            title: Text(existing == null ? 'Create homework' : 'Edit homework'),
            content: SizedBox(
              width: 440,
              child: SingleChildScrollView(
                child: Form(
                  key: formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (existing == null)
                        DropdownButtonFormField<String>(
                        value: selected,
                        isExpanded: true,
                        decoration: const InputDecoration(labelText: 'Assigned class and section'),
                        items: assignments.map((item) {
                          final key = _assignmentKey(item);
                          return DropdownMenuItem(
                            value: key,
                            child: Text('${item['class'] ?? item['className'] ?? 'Class'} • ${item['section'] ?? ''}'),
                          );
                        }).toList(),
                        onChanged: saving || existing != null ? null : (value) {
                          if (value != null) setDialogState(() => selected = value);
                        },
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        initialValue: titleValue,
                        onChanged: (value) => titleValue = value,
                        maxLength: 160,
                        decoration: const InputDecoration(labelText: 'Homework title'),
                        validator: (value) => (value ?? '').trim().isEmpty
                            ? 'Enter a homework title.'
                            : null,
                      ),
                      TextFormField(
                        initialValue: instructionsValue,
                        onChanged: (value) => instructionsValue = value,
                        maxLength: 5000,
                        minLines: 3,
                        maxLines: 6,
                        decoration: const InputDecoration(
                          labelText: 'Instructions',
                          alignLabelWithHint: true,
                        ),
                        validator: (value) => (value ?? '').trim().isEmpty
                            ? 'Enter the homework instructions.'
                            : null,
                      ),
                      if (existing != null)
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text('Published'),
                          subtitle: const Text('Turn off to keep this homework as a draft.'),
                          value: isPublished,
                          onChanged: saving
                              ? null
                              : (value) => setDialogState(() => isPublished = value),
                        ),
                      const SizedBox(height: 8),
                      OutlinedButton.icon(
                        onPressed: saving ? null : () async {
                          final picked = await showDatePicker(
                            context: context,
                            initialDate: dueAt ?? DateTime.now(),
                            firstDate: DateTime.now(),
                            lastDate: DateTime.now().add(const Duration(days: 3650)),
                          );
                          if (picked != null) setDialogState(() => dueAt = picked);
                        },
                        icon: const Icon(Icons.event),
                        label: Text(dueAt == null ? 'Add due date (optional)' : 'Due ${_formatDate(dueAt!)}'),
                      ),
                      if (dueAt != null)
                        TextButton(
                          onPressed: saving ? null : () => setDialogState(() => dueAt = null),
                          child: const Text('Remove due date'),
                        ),
                    ],
                  ),
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: saving ? null : () => Navigator.pop(dialogContext),
                child: const Text('Cancel'),
              ),
              if (existing == null)
                TextButton(
                  onPressed: saving ? null : () => saveHomework(publish: false),
                  child: const Text('Save draft'),
                ),
              FilledButton(
                onPressed: saving ? null : () => saveHomework(publish: true),
                child: saving
                    ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                    : Text(existing == null ? 'Publish' : 'Save changes'),
              ),
            ],
          );
          },
        ),
      );
    } finally {
      _openingForm = false;
    }
  }

  Future<void> _showSubmissionsDialog(HomeworkAssignment assignment) async {
    final factory = widget.submissionStreamFactory;
    final submissions = factory != null
        ? factory(teacherId: _teacherId!, homeworkId: assignment.id)
        : HomeworkRepository().watchTeacherSubmissions(
            teacherId: _teacherId!,
            homeworkId: assignment.id,
          );
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('Submissions • ${assignment.title}'),
        content: SizedBox(
          width: 520,
          height: 420,
          child: StreamBuilder<List<HomeworkSubmission>>(
            stream: submissions,
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return const Center(
                  child: Text('Could not load student submissions. Please retry.'),
                );
              }
              if (!snapshot.hasData) {
                return const Center(child: CircularProgressIndicator());
              }
              final items = snapshot.data!;
              if (items.isEmpty) {
                return const Center(
                  child: Text('No students have submitted this homework yet.'),
                );
              }
              return ListView.separated(
                itemCount: items.length,
                separatorBuilder: (_, __) => const Divider(),
                itemBuilder: (context, index) {
                  final submission = items[index];
                  return ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text('Student record: ${submission.studentId}'),
                    subtitle: Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(submission.response),
                          const SizedBox(height: 6),
                          Text('Submitted ${_formatDate(submission.submittedAt)}'),
                        ],
                      ),
                    ),
                    isThreeLine: true,
                  );
                },
              );
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  String _assignmentKey(Map<String, dynamic> item) =>
      '${item['courseId'] ?? ''}|${item['class'] ?? item['className'] ?? ''}|${item['section'] ?? ''}';

  @override
  Widget build(BuildContext context) {
    if (_teacherId == null || _teacherId!.isEmpty) {
      return const Scaffold(body: Center(child: Text('Teacher account information is not available.')));
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Homework')),
      body: StreamBuilder<List<Map<String, dynamic>>>(
        key: ValueKey('assignments-$_revision'),
        stream: _assignments,
        builder: (context, assignmentSnapshot) {
          if (assignmentSnapshot.hasError) {
            return _state('Could not load your active class assignments.', retry: true);
          }
          if (!assignmentSnapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final assignments = assignmentSnapshot.data!
              .where((item) => (item['courseId'] ?? '').toString().isNotEmpty &&
                  (item['class'] ?? item['className'] ?? '').toString().isNotEmpty &&
                  (item['section'] ?? '').toString().isNotEmpty)
              .toList();
          return Column(
            children: [
              if (assignments.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                  child: Align(
                    alignment: Alignment.centerRight,
                    child: FilledButton.icon(
                      onPressed: () => _showHomeworkDialog(assignments),
                      icon: const Icon(Icons.add),
                      label: const Text('Create homework'),
                    ),
                  ),
                ),
              Expanded(
                child: assignments.isEmpty
                    ? _state('No active class assignments are available. Ask an administrator to assign a class first.')
                    : StreamBuilder<List<HomeworkAssignment>>(
            key: ValueKey('homework-$_revision'),
            stream: _homework,
            builder: (context, homeworkSnapshot) {
              if (homeworkSnapshot.hasError) {
                return _state('Could not load homework assignments.', retry: true);
              }
              if (!homeworkSnapshot.hasData) {
                return const Center(child: CircularProgressIndicator());
              }
              final homework = homeworkSnapshot.data!;
              if (homework.isEmpty) {
                return _state('No homework published yet. Create the first task for one of your assigned classes.');
              }
              return RefreshIndicator(
                onRefresh: () async => _retry(),
                child: ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
                  itemCount: homework.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final item = homework[index];
                    return Card(
                      child: ListTile(
                        leading: CircleAvatar(child: Icon(item.isPublished ? Icons.menu_book : Icons.edit_note)),
                        title: Text(item.title, style: const TextStyle(fontWeight: FontWeight.w600)),
                        subtitle: Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Text(
                            '${item.className} • ${item.section}\n'
                            '${item.isPublished ? 'Published' : 'Draft'}'
                            '${item.dueAt == null ? '' : ' • Due ${_formatDate(item.dueAt!)}'}\n'
                            '${item.instructions}',
                            maxLines: 4,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        isThreeLine: true,
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              tooltip: 'View submissions',
                              icon: const Icon(Icons.inbox_outlined),
                              onPressed: () => _showSubmissionsDialog(item),
                            ),
                            IconButton(
                              tooltip: 'Edit homework',
                              icon: const Icon(Icons.edit_outlined),
                              onPressed: () => _showHomeworkDialog(assignments, existing: item),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              );
            },
          ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _state(String message, {bool retry = false}) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(message, textAlign: TextAlign.center),
              if (retry) ...[
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: _retry,
                  icon: const Icon(Icons.refresh),
                  label: const Text('Retry'),
                ),
              ],
            ],
          ),
        ),
      );

  String _formatDate(DateTime date) {
    final value = date.toLocal();
    return '${value.day.toString().padLeft(2, '0')}/'
        '${value.month.toString().padLeft(2, '0')}/${value.year}';
  }
}
