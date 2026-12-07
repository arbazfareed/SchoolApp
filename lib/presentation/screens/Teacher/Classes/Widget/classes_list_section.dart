import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:school_system/data/repositories/course_repository.dart';
import 'package:school_system/presentation/widgets/common/shimmer_loader.dart';
import 'package:school_system/presentation/screens/Teacher/Classes/class_detail_screen.dart';

typedef TeacherAssignmentsStreamFactory =
    Stream<List<Map<String, dynamic>>> Function();

class ClassesListSection extends StatefulWidget {
  final String searchQuery;
  final String? teacherId;
  final TeacherAssignmentsStreamFactory? assignmentsStreamFactory;

  const ClassesListSection({
    super.key,
    this.searchQuery = '',
    this.teacherId,
    this.assignmentsStreamFactory,
  });

  @override
  State<ClassesListSection> createState() => _ClassesListSectionState();
}

class _ClassesListSectionState extends State<ClassesListSection> {
  Stream<List<Map<String, dynamic>>>? _assignmentsStream;
  int _streamRevision = 0;

  @override
  void initState() {
    super.initState();
    _bindAssignmentsStream();
  }

  @override
  void didUpdateWidget(covariant ClassesListSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.teacherId != widget.teacherId ||
        oldWidget.assignmentsStreamFactory !=
            widget.assignmentsStreamFactory) {
      _bindAssignmentsStream();
    }
  }

  void _bindAssignmentsStream() {
    _streamRevision++;
    final teacherId =
        widget.teacherId ?? FirebaseAuth.instance.currentUser?.uid;
    if (widget.assignmentsStreamFactory != null) {
      _assignmentsStream = widget.assignmentsStreamFactory!();
    } else if (teacherId == null || teacherId.trim().isEmpty) {
      _assignmentsStream = null;
    } else {
      _assignmentsStream = CourseRepository().watchTeacherAssignments(
        teacherId,
      );
    }
  }

  void _retry() {
    setState(_bindAssignmentsStream);
  }

  @override
  Widget build(BuildContext context) {
    if (_assignmentsStream == null) {
      return const Center(
        child: Text('Please sign in to view your assigned classes.'),
      );
    }

    return StreamBuilder<List<Map<String, dynamic>>>(
      key: ValueKey(_streamRevision),
      stream: _assignmentsStream,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'Could not load assigned classes. Please check your connection and try again.',
                    textAlign: TextAlign.center,
                  ),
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
        if (snapshot.connectionState == ConnectionState.waiting &&
            !snapshot.hasData) {
          return _shimmer();
        }

        final assignments = snapshot.data ?? [];
        if (assignments.isEmpty) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Text('No active classes are assigned to your account.'),
            ),
          );
        }

        final query = widget.searchQuery.trim().toLowerCase();
        final filtered = assignments.where((assignment) {
          final course = (assignment['courseName'] ??
                  assignment['courseCode'] ??
                  assignment['courseId'] ??
                  'Course')
              .toString();
          final className = (assignment['class'] ?? '').toString();
          final section = (assignment['section'] ?? '').toString();
          final searchable = '$course $className $section'.toLowerCase();
          return query.isEmpty || searchable.contains(query);
        }).toList()
          ..sort((a, b) {
            final aClass = (a['class'] ?? '').toString();
            final bClass = (b['class'] ?? '').toString();
            final classCompare = aClass.compareTo(bClass);
            if (classCompare != 0) return classCompare;
            return (a['section'] ?? '')
                .toString()
                .compareTo((b['section'] ?? '').toString());
          });

        if (filtered.isEmpty) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.search_off, size: 44),
                  const SizedBox(height: 12),
                  const Text('No assigned classes match your search.'),
                ],
              ),
            ),
          );
        }

        return ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: filtered.length,
          separatorBuilder: (_, __) => const SizedBox(height: 12),
          itemBuilder: (context, index) {
            final assignment = filtered[index];
            final course = (assignment['courseName'] ??
                    assignment['courseCode'] ??
                    assignment['courseId'] ??
                    'Course')
                .toString();
            final className = (assignment['class'] ?? '').toString();
            final section = (assignment['section'] ?? '').toString();
            final data = {
              'id': assignment['id'],
              'courseId': assignment['courseId'],
              'className': className,
              'name': 'Class $className',
              'class': className,
              'subject': course,
              'section': section,
              'studentsCount': null,
            };

            return Card(
              child: ListTile(
                leading: const Icon(Icons.school),
                title: Text('Class $className • Section $section'),
                subtitle: Text(course),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => ClassDetailScreen(classData: data),
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _shimmer() => ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: 4,
        itemBuilder: (_, __) => const Padding(
          padding: EdgeInsets.only(bottom: 12),
          child: ShimmerLoader(
            width: double.infinity,
            height: 80,
            borderRadius: BorderRadius.all(Radius.circular(12)),
          ),
        ),
      );
}
