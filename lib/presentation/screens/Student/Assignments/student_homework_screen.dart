import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:school_system/data/models/homework_assignment.dart';
import 'package:school_system/data/models/homework_submission.dart';
import 'package:school_system/data/repositories/homework_repository.dart';

enum _HomeworkFilter { all, upcoming, overdue, undated }

class StudentHomeworkScreen extends StatefulWidget {
  const StudentHomeworkScreen({
    super.key,
    this.authUid,
    this.assignments,
    this.submissions,
    this.watchAssignments,
    this.watchSubmissions,
    this.clock,
    this.loadSubmissionResponse,
    this.submitResponse,
  });

  final String? authUid;
  final Stream<List<HomeworkAssignment>>? assignments;
  final Stream<List<HomeworkSubmission>>? submissions;
  final Stream<List<HomeworkAssignment>> Function()? watchAssignments;
  final Stream<List<HomeworkSubmission>> Function()? watchSubmissions;
  final DateTime Function()? clock;
  final Future<String?> Function(String homeworkId)? loadSubmissionResponse;
  final Future<void> Function(String homeworkId, String response)? submitResponse;

  @override
  State<StudentHomeworkScreen> createState() => _StudentHomeworkScreenState();
}

class _StudentHomeworkScreenState extends State<StudentHomeworkScreen> {
  late Stream<List<HomeworkAssignment>> _assignments;
  late Stream<List<HomeworkSubmission>> _submissions;
  HomeworkRepository? _repository;
  HomeworkRepository get _homeworkRepository =>
      _repository ??= HomeworkRepository();
  _HomeworkFilter _filter = _HomeworkFilter.all;

  @override
  void initState() {
    super.initState();
    _bindAssignments();
    _bindSubmissions();
  }

  void _bindAssignments() {
    if (widget.watchAssignments != null) {
      _assignments = widget.watchAssignments!();
      return;
    }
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
    _assignments = _homeworkRepository.watchPublishedForStudent(uid);
  }

  void _bindSubmissions() {
    if (widget.watchSubmissions != null) {
      _submissions = widget.watchSubmissions!();
      return;
    }
    if (widget.submissions != null) {
      _submissions = widget.submissions!;
      return;
    }
    // Keep injected-assignment widget tests independent of Firebase unless
    // they explicitly provide a submission stream too.
    if (widget.assignments != null) {
      _submissions = Stream.value(const <HomeworkSubmission>[]);
      return;
    }
    final uid = widget.authUid ?? FirebaseAuth.instance.currentUser?.uid;
    if (uid == null || uid.trim().isEmpty) {
      _submissions = Stream.error(
        StateError('A signed-in student account is required to view submissions.'),
      );
      return;
    }
    _submissions = _homeworkRepository.watchStudentSubmissions(uid);
  }

  bool get _canRefresh =>
      widget.watchAssignments != null ||
      widget.watchSubmissions != null ||
      widget.assignments == null;

  void _retry() {
    if (!_canRefresh) return;
    setState(() {
      if (widget.watchAssignments != null || widget.assignments == null) {
        _bindAssignments();
      }
      if (widget.watchSubmissions != null ||
          (widget.assignments == null && widget.submissions == null)) {
        _bindSubmissions();
      }
    });
  }

  Future<void> _openSubmission(HomeworkAssignment assignment) async {
    final uid = widget.authUid ?? FirebaseAuth.instance.currentUser?.uid;
    if (uid == null || uid.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('A signed-in student account is required.')),
      );
      return;
    }
    var response = '';
    try {
      final previous = widget.loadSubmissionResponse != null
          ? await widget.loadSubmissionResponse!(assignment.id)
          : (await HomeworkRepository().getStudentSubmission(
              authUid: uid,
              homeworkId: assignment.id,
            ))?.response;
      response = previous ?? '';
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Unable to load your saved response: $error')),
        );
      }
      return;
    }
    if (!mounted) return;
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
                TextFormField(
                  initialValue: response,
                  onChanged: (value) {
                    response = value;
                    setDialogState(() {});
                  },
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
              onPressed: saving || response.trim().isEmpty
                  ? null
                  : () async {
                      setDialogState(() => saving = true);
                      try {
                        if (widget.submitResponse != null) {
                          await widget.submitResponse!(assignment.id, response);
                        } else {
                          await HomeworkRepository().submitStudentResponse(
                            authUid: uid,
                            homeworkId: assignment.id,
                            response: response,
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
      appBar: AppBar(
        title: const Text('My Homework'),
        actions: [
          IconButton(
            tooltip: 'Refresh homework',
            onPressed: _canRefresh ? _retry : null,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: StreamBuilder<List<HomeworkSubmission>>(
        stream: _submissions,
        builder: (context, submissionSnapshot) {
          final submissionsByHomeworkId = {
            for (final submission in submissionSnapshot.data ?? const <HomeworkSubmission>[])
              submission.homeworkId: submission,
          };
          return StreamBuilder<List<HomeworkAssignment>>(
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
                          final submission = submissionsByHomeworkId[assignment.id];
                          final submissionStatus = submissionSnapshot.hasError
                              ? 'Submission status unavailable'
                              : !submissionSnapshot.hasData
                                  ? 'Checking submission status…'
                                  : submission == null
                                      ? 'Not submitted'
                                      : 'Submitted ${_formatSubmissionDate(submission.submittedAt)}';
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
                                  Text(
                                    submissionStatus,
                                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                      color: submission == null
                                          ? Theme.of(context).colorScheme.onSurfaceVariant
                                          : Theme.of(context).colorScheme.primary,
                                      fontWeight: submission == null ? FontWeight.normal : FontWeight.w600,
                                    ),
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
      );
        },
      ),
    );
  }

  String _formatSubmissionDate(DateTime date) {
    final local = date.toLocal();
    return '${local.day.toString().padLeft(2, '0')}/'
        '${local.month.toString().padLeft(2, '0')}/${local.year}';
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
