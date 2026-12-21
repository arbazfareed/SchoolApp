import 'dart:async';

import 'package:flutter/material.dart';
import 'package:school_system/data/repositories/course_repository.dart';
import 'package:school_system/presentation/widgets/common/shimmer_loader.dart';
import 'package:school_system/presentation/screens/Teacher/Classes/student_list_screen.dart';

typedef TeacherAssignmentOverviewStreamFactory = Stream<List<Map<String, dynamic>>> Function(
  String teacherId,
);
typedef TeacherAssignedRosterStreamFactory = Stream<List<Map<String, dynamic>>> Function({
  required String courseId,
  required String className,
  required String section,
});

/// Live, teacher-scoped summary of active course/class/section assignments.
class TeacherAssignmentOverviewSection extends StatefulWidget {
  const TeacherAssignmentOverviewSection({
    super.key,
    required this.teacherId,
    this.streamFactory,
    this.rosterStreamFactory,
    this.refreshRevision = 0,
  });

  final String? teacherId;
  final TeacherAssignmentOverviewStreamFactory? streamFactory;
  final TeacherAssignedRosterStreamFactory? rosterStreamFactory;
  final int refreshRevision;

  @override
  State<TeacherAssignmentOverviewSection> createState() =>
      _TeacherAssignmentOverviewSectionState();
}

class _TeacherAssignmentOverviewSectionState
    extends State<TeacherAssignmentOverviewSection> {
  Stream<List<Map<String, dynamic>>>? _stream;
  final Map<String, Stream<List<Map<String, dynamic>>>> _rosterStreams = {};
  final List<StreamSubscription<List<Map<String, dynamic>>>> _rosterSubscriptions = [];
  int _revision = 0;

  @override
  void initState() {
    super.initState();
    _bind();
  }

  @override
  void didUpdateWidget(covariant TeacherAssignmentOverviewSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.teacherId != widget.teacherId ||
        oldWidget.streamFactory != widget.streamFactory ||
        oldWidget.rosterStreamFactory != widget.rosterStreamFactory ||
        oldWidget.refreshRevision != widget.refreshRevision) {
      _bind();
    }
  }

  @override
  void dispose() {
    for (final subscription in _rosterSubscriptions) {
      subscription.cancel();
    }
    super.dispose();
  }

  void _clearRosterStreams() {
    for (final subscription in _rosterSubscriptions) {
      subscription.cancel();
    }
    _rosterSubscriptions.clear();
    _rosterStreams.clear();
  }

  void _bind() {
    _revision++;
    _clearRosterStreams();
    final teacherId = widget.teacherId?.trim();
    if (teacherId == null || teacherId.isEmpty) {
      _stream = null;
      return;
    }
    _stream = widget.streamFactory?.call(teacherId) ??
        CourseRepository().watchTeacherAssignments(teacherId);
  }

  void _retry() {
    setState(_bind);
  }

  Stream<List<Map<String, dynamic>>> _rosterStreamFor({
    required String courseId,
    required String className,
    required String section,
  }) {
    final key = '$courseId\u0000$className\u0000$section';
    return _rosterStreams.putIfAbsent(key, () {
      final source = widget.rosterStreamFactory?.call(
            courseId: courseId,
            className: className,
            section: section,
          ) ??
          CourseRepository().watchAssignedRoster(
            courseId: courseId,
            className: className,
            section: section,
          );

      // Broadcast streams do not replay events to later listeners. Keep the
      // latest roster so the roster screen receives the current list even
      // when the dashboard count listener subscribed first.
      var hasLatest = false;
      var latest = <Map<String, dynamic>>[];
      late final StreamController<List<Map<String, dynamic>>> shared;
      shared = StreamController<List<Map<String, dynamic>>>.broadcast();
      final subscription = source.listen(
        (roster) {
          latest = roster;
          hasLatest = true;
          shared.add(roster);
        },
        onError: shared.addError,
        onDone: shared.close,
      );
      _rosterSubscriptions.add(subscription);
      return Stream<List<Map<String, dynamic>>>.multi((listener) {
        if (hasLatest) listener.add(latest);
        final listenerSubscription = shared.stream.listen(
          listener.add,
          onError: listener.addError,
          onDone: listener.close,
        );
        listener.onCancel = listenerSubscription.cancel;
      });
    });
  }

  int _uniqueClassSections(List<Map<String, dynamic>> assignments) {
    final identities = <String>{};
    for (final assignment in assignments) {
      final className = (assignment['class'] ?? '').toString().trim();
      final section = (assignment['section'] ?? '').toString().trim();
      if (className.isNotEmpty && section.isNotEmpty) {
        identities.add('$className\u0000$section');
      }
    }
    return identities.length;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Teaching Overview',
          style: theme.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 12),
        if (_stream == null)
          _messageCard(theme, 'Teacher account information is not available.')
        else
          StreamBuilder<List<Map<String, dynamic>>>(
            key: ValueKey(_revision),
            stream: _stream,
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return _errorCard(theme);
              }
              if (snapshot.connectionState == ConnectionState.waiting &&
                  !snapshot.hasData) {
                return const ShimmerLoader(
                  width: double.infinity,
                  height: 92,
                  borderRadius: BorderRadius.all(Radius.circular(12)),
                );
              }
              final assignments = snapshot.data ?? const [];
              if (assignments.isEmpty) {
                return _messageCard(
                  theme,
                  'No active teaching assignments are linked to your account.',
                );
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Row(
                        children: [
                          Expanded(
                            child: _metric(
                              theme,
                              assignments.length.toString(),
                              'Active assignments',
                              Icons.assignment_ind_outlined,
                            ),
                          ),
                          Container(
                            width: 1,
                            height: 54,
                            color: theme.dividerColor,
                          ),
                          Expanded(
                            child: _metric(
                              theme,
                              _uniqueClassSections(assignments).toString(),
                              'Class sections',
                              Icons.groups_outlined,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  ...assignments.map((assignment) {
                    final courseId = (assignment['courseId'] ?? '').toString();
                    final className = (assignment['class'] ?? '').toString();
                    final section = (assignment['section'] ?? '').toString();
                    return Card(
                      child: ListTile(
                        key: ValueKey('teacher-assignment-$courseId-$className-$section'),
                        leading: const CircleAvatar(
                          child: Icon(Icons.menu_book_outlined),
                        ),
                        title: Text('Course ID: $courseId'),
                        subtitle: Text('$className • Section $section'),
                        onTap: () {
                          final rosterStream = _rosterStreamFor(
                            courseId: courseId,
                            className: className,
                            section: section,
                          );
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => StudentListScreen(
                                classData: {
                                  'courseId': courseId,
                                  'class': className,
                                  'className': className,
                                  'name': 'Class $className',
                                  'subject': 'Course $courseId',
                                  'section': section,
                                },
                                rosterStream: rosterStream,
                              ),
                            ),
                          );
                        },
                        trailing: StreamBuilder<List<Map<String, dynamic>>>(
                          stream: _rosterStreamFor(
                            courseId: courseId,
                            className: className,
                            section: section,
                          ),
                          builder: (context, rosterSnapshot) {
                            if (rosterSnapshot.hasError) {
                              return const Icon(Icons.error_outline);
                            }
                            if (!rosterSnapshot.hasData) {
                              return const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              );
                            }
                            return Text(
                              '${rosterSnapshot.data!.length} students',
                              style: theme.textTheme.bodySmall,
                            );
                          },
                        ),
                      ),
                    );
                  }),
                ],
              );
            },
          ),
      ],
    );
  }

  Widget _metric(
    ThemeData theme,
    String value,
    String label,
    IconData icon,
  ) {
    return Column(
      children: [
        Icon(icon, color: theme.colorScheme.primary),
        const SizedBox(height: 6),
        Text(
          value,
          style: theme.textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 2),
        Text(label, style: theme.textTheme.bodySmall),
      ],
    );
  }

  Widget _messageCard(ThemeData theme, String message) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Text(message, style: theme.textTheme.bodyMedium),
      ),
    );
  }

  Widget _errorCard(ThemeData theme) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Could not load your teaching overview.'),
            const SizedBox(height: 8),
            TextButton.icon(
              onPressed: _retry,
              icon: const Icon(Icons.refresh),
              label: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }
}
