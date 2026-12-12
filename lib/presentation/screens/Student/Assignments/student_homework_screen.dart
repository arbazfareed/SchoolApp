import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:school_system/data/models/homework_assignment.dart';
import 'package:school_system/data/repositories/homework_repository.dart';

enum _HomeworkFilter { all, upcoming, overdue, undated }

class StudentHomeworkScreen extends StatefulWidget {
  const StudentHomeworkScreen({
    super.key,
    this.authUid,
    this.assignments,
    this.clock,
    this.loadSubmissionResponse,
    this.submitResponse,
  });

  final String? authUid;
  final Stream<List<HomeworkAssignment>>? assignments;
  final DateTime Function()? clock;
  final Future<String?> Function(String homeworkId)? loadSubmissionResponse;
  final Future<void> Function(String homeworkId, String response)? submitResponse;

  @override
  State<StudentHomeworkScreen> createState() => _StudentHomeworkScreenState();
}

class _StudentHomeworkScreenState extends State<StudentHomeworkScreen> {
  late Stream<List<HomeworkAssignment>> _assignments;
  _HomeworkFilter _filter = _HomeworkFilter.all;

  @override
  void initState() {
    super.initState();
    _bindAssignments();
  }

  void _bindAssignments() {
    if (widget.assignments != null) {
      _assignments = widget.assignments!;
      return;
    }
    final uid = widget.authUid ?? FirebaseAuth.instance.currentUser?.uid;
    if (uid == null || uid.trim().isEmpty) {
      _assignments = Stream.error(
        StateError('A signed-in student account is required to view homework.'),
      );
      return;
    }
    _assignments = HomeworkRepository().watchPublishedForStudent(uid);
  }

  void _retry() => setState(_bindAssignments);

  Future<void> _openSubmission(HomeworkAssignment assignment) async {
    final uid = widget.authUid ?? FirebaseAuth.instance.currentUser?.uid;
    if (uid == null || uid.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('A signed-in student account is required.')),
      );
      return;
    }
    HomeworkRepository? repository;
    final controller = TextEditingController();
    try {
      final previous = widget.loadSubmissionResponse != null
          ? await widget.loadSubmissionResponse!(assignment.id)
          : (await (repository = HomeworkRepository()).getStudentSubmission(
              authUid: uid,
              homeworkId: assignment.id,
            ))?.response;
      controller.text = previous ?? '';
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Unable to load your saved response: $error')),
        );
      }
      controller.dispose();
      return;
    }
    if (!mounted) {
      controller.dispose();
      return;
    }
    var saving = false;
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text('Submit: ${assignment.title}'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Enter your written answer (up to 5,000 characters).'),
                const SizedBox(height: 12),
                TextField(
                  controller: controller,
                  onChanged: (_) => setDialogState(() {}),
                  minLines: 5,
                  maxLines: 9,
                  maxLength: 5000,
                  enabled: !saving,
                  decoration: const InputDecoration(
                    labelText: 'Your response',
                    border: OutlineInputBorder(),
                    alignLabelWithHint: true,
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: saving ? null : () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: saving || controller.text.trim().isEmpty
                  ? null
                  : () async {
                      setDialogState(() => saving = true);
                      try {
                        if (widget.submitResponse != null) {
                          await widget.submitResponse!(assignment.id, controller.text);
                        } else {
                          repository ??= HomeworkRepository();
                          await repository!.submitStudentResponse(
                            authUid: uid,
                            homeworkId: assignment.id,
                            response: controller.text,
                          );
                        }
                        if (dialogContext.mounted) Navigator.pop(dialogContext);
                        if (mounted) {
                          ScaffoldMessenger.of(this.context).showSnackBar(
                            const SnackBar(content: Text('Homework response submitted.')),
                          );
                        }
                      } catch (error) {
                        setDialogState(() => saving = false);
                        ScaffoldMessenger.of(dialogContext).showSnackBar(
                          SnackBar(content: Text('Submission failed: $error')),
                        );
                      }
                    },
              child: saving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Submit response'),
            ),
          ],
        ),
      ),
    );
    controller.dispose();
  }

  DateTime get _today {
    final value = (widget.clock ?? DateTime.now)();
    return DateTime(value.year, value.month, value.day);
  }

  DateTime? _dueDay(HomeworkAssignment assignment) {
    final dueAt = assignment.dueAt;
    if (dueAt == null) return null;
    final local = dueAt.toLocal();
    return DateTime(local.year, local.month, local.day);
  }

  bool _isOverdue(HomeworkAssignment assignment) {
    final due = _dueDay(assignment);
    return due != null && due.isBefore(_today);
  }

  bool _isUpcoming(HomeworkAssignment assignment) {
    final due = _dueDay(assignment);
    return due != null && !due.isBefore(_today);
  }

  List<HomeworkAssignment> _filtered(List<HomeworkAssignment> assignments) {
    switch (_filter) {
      case _HomeworkFilter.all:
        return assignments;
      case _HomeworkFilter.upcoming:
        return assignments.where(_isUpcoming).toList();
      case _HomeworkFilter.overdue:
        return assignments.where(_isOverdue).toList();
      case _HomeworkFilter.undated:
        return assignments.where((item) => item.dueAt == null).toList();
    }
  }

  String _dueLabel(DateTime? dueAt) {
    if (dueAt == null) return 'No due date';
    final local = dueAt.toLocal();
    final date = '${local.day.toString().padLeft(2, '0')}/'
        '${local.month.toString().padLeft(2, '0')}/${local.year}';
    return 'Due $date';
  }

  String _statusLabel(HomeworkAssignment assignment) {
    if (assignment.dueAt == null) return 'No due date';
    if (_isOverdue(assignment)) return 'Overdue';
    if (_dueDay(assignment) == _today) return 'Due today';
    return 'Upcoming';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('My Homework')),
      body: StreamBuilder<List<HomeworkAssignment>>(
        stream: _assignments,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.error_outline, size: 40),
                    const SizedBox(height: 12),
                    const Text('Unable to load your homework.'),
                    const SizedBox(height: 8),
                    Text(snapshot.error.toString(), textAlign: TextAlign.center),
                    const SizedBox(height: 16),
                    OutlinedButton.icon(
                      onPressed: _retry,
                      icon: const Icon(Icons.refresh),
                      label: const Text('Retry'),
                    ),
                  ],
                ),
              ),
            );
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final assignments = snapshot.data!;
          if (assignments.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.menu_book_outlined, size: 48),
                    SizedBox(height: 12),
                    Text('No published homework yet.', textAlign: TextAlign.center),
                    SizedBox(height: 6),
                    Text(
                      'New homework from your teachers will appear here.',
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            );
          }

          final upcomingCount = assignments.where(_isUpcoming).length;
          final overdueCount = assignments.where(_isOverdue).length;
          final undatedCount = assignments.where((item) => item.dueAt == null).length;
          final visibleAssignments = _filtered(assignments);

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                child: Text(
                  '${assignments.length} published ${assignments.length == 1 ? 'task' : 'tasks'}',
                  style: Theme.of(context).textTheme.titleSmall,
                ),
              ),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                child: Row(
                  children: [
                    _filterChip(_HomeworkFilter.all, 'All', assignments.length),
                    _filterChip(_HomeworkFilter.upcoming, 'Upcoming', upcomingCount),
                    _filterChip(_HomeworkFilter.overdue, 'Overdue', overdueCount),
                    _filterChip(_HomeworkFilter.undated, 'No due date', undatedCount),
                  ],
                ),
              ),
              Expanded(
                child: visibleAssignments.isEmpty
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.task_alt, size: 44),
                              const SizedBox(height: 12),
                              Text(
                                _filter == _HomeworkFilter.overdue
                                    ? 'No overdue homework.'
                                    : _filter == _HomeworkFilter.upcoming
                                        ? 'No upcoming homework.'
                                        : 'No homework without a due date.',
                                textAlign: TextAlign.center,
                              ),
                            ],
                          ),
                        ),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.all(16),
                        itemCount: visibleAssignments.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 10),
                        itemBuilder: (context, index) {
                          final assignment = visibleAssignments[index];
                          final overdue = _isOverdue(assignment);
                          return Card(
                            child: Padding(
                              padding: const EdgeInsets.all(16),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      const Icon(Icons.assignment_outlined),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: Text(
                                          assignment.title,
                                          style: Theme.of(context).textTheme.titleMedium,
                                        ),
                                      ),
                                      Chip(
                                        label: Text(_statusLabel(assignment)),
                                        visualDensity: VisualDensity.compact,
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 8),
                                  Text(assignment.instructions),
                                  const SizedBox(height: 12),
                                  Text(
                                    '${assignment.className} • Section ${assignment.section}',
                                    style: Theme.of(context).textTheme.bodySmall,
                                  ),
                                  const SizedBox(height: 4),
                                  Row(
                                    children: [
                                      Icon(
                                        overdue ? Icons.warning_amber_outlined : Icons.event_outlined,
                                        size: 16,
                                        color: overdue ? Theme.of(context).colorScheme.error : null,
                                      ),
                                      const SizedBox(width: 6),
                                      Text(
                                        _dueLabel(assignment.dueAt),
                                        style: overdue
                                            ? TextStyle(color: Theme.of(context).colorScheme.error)
                                            : null,
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 8),
                                  Align(
                                    alignment: Alignment.centerRight,
                                    child: OutlinedButton.icon(
                                      onPressed: () => _openSubmission(assignment),
                                      icon: const Icon(Icons.edit_note),
                                      label: const Text('Submit / edit response'),
                                    ),
                                  ),
                                ],
                              ),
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

  Widget _filterChip(_HomeworkFilter filter, String label, int count) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: ChoiceChip(
        label: Text('$label ($count)'),
        selected: _filter == filter,
        onSelected: (_) => setState(() => _filter = filter),
      ),
    );
  }
}
