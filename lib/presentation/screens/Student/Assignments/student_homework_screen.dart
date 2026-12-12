import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:school_system/data/models/homework_assignment.dart';
import 'package:school_system/data/repositories/homework_repository.dart';

class StudentHomeworkScreen extends StatefulWidget {
  const StudentHomeworkScreen({super.key, this.authUid, this.assignments});

  final String? authUid;
  final Stream<List<HomeworkAssignment>>? assignments;

  @override
  State<StudentHomeworkScreen> createState() => _StudentHomeworkScreenState();
}

class _StudentHomeworkScreenState extends State<StudentHomeworkScreen> {
  late Stream<List<HomeworkAssignment>> _assignments;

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

  String _dueLabel(DateTime? dueAt) {
    if (dueAt == null) return 'No due date';
    final local = dueAt.toLocal();
    final date = '${local.day.toString().padLeft(2, '0')}/'
        '${local.month.toString().padLeft(2, '0')}/${local.year}';
    return 'Due $date';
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
          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: assignments.length,
            separatorBuilder: (_, __) => const SizedBox(height: 10),
            itemBuilder: (context, index) {
              final assignment = assignments[index];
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
                          const Chip(label: Text('Published')),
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
                          const Icon(Icons.event_outlined, size: 16),
                          const SizedBox(width: 6),
                          Text(_dueLabel(assignment.dueAt)),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
