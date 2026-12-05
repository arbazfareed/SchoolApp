import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/material.dart';
import 'package:school_system/data/repositories/class_registry_repository.dart';

abstract class AdminDashboardTeacherAssignmentsSource {
  Stream<Map<String, List<String>>> watchClasses();
  Future<Map<String, int>> loadAssignedTeacherCounts(
    Map<String, List<String>> classes,
  );
}

class FirestoreAdminDashboardTeacherAssignmentsSource
    implements AdminDashboardTeacherAssignmentsSource {
  FirestoreAdminDashboardTeacherAssignmentsSource({
    FirebaseFirestore? firestore,
    ClassRegistryRepository? classRegistryRepository,
  })  : _firestore = firestore ?? FirebaseFirestore.instance,
        _classRegistryRepository = classRegistryRepository ??
            ClassRegistryRepository(
              firestore: firestore ?? FirebaseFirestore.instance,
            );

  final FirebaseFirestore _firestore;
  final ClassRegistryRepository _classRegistryRepository;

  @override
  Stream<Map<String, List<String>>> watchClasses() =>
      _classRegistryRepository.watchActiveClasses();

  @override
  Future<Map<String, int>> loadAssignedTeacherCounts(
    Map<String, List<String>> classes,
  ) async {
    final snapshot = await _firestore
        .collection('course_assignments')
        .where('active', isEqualTo: true)
        .get();
    final teacherIdsByClass = <String, Set<String>>{
      for (final className in classes.keys) className: <String>{},
    };

    for (final document in snapshot.docs) {
      final data = document.data();
      final className = (data['class'] ?? '').toString().trim();
      final teacherId = (data['teacherId'] ?? '').toString().trim();
      if (teacherId.isEmpty || !teacherIdsByClass.containsKey(className)) {
        continue;
      }
      teacherIdsByClass[className]!.add(teacherId);
    }

    return {
      for (final entry in teacherIdsByClass.entries)
        entry.key: entry.value.length,
    };
  }
}

class AdminDashboardTeacherAssignments extends StatefulWidget {
  final AdminDashboardTeacherAssignmentsSource? source;
  final ValueListenable<int>? refreshSignal;

  const AdminDashboardTeacherAssignments({
    super.key,
    this.source,
    this.refreshSignal,
  });

  @override
  State<AdminDashboardTeacherAssignments> createState() =>
      _AdminDashboardTeacherAssignmentsState();
}

class _AdminDashboardTeacherAssignmentsState
    extends State<AdminDashboardTeacherAssignments> {
  late AdminDashboardTeacherAssignmentsSource _source;
  late Stream<Map<String, List<String>>> _classesStream;
  Future<Map<String, int>>? _countsFuture;
  String? _countsClassKey;

  @override
  void initState() {
    super.initState();
    _source = widget.source ??
        FirestoreAdminDashboardTeacherAssignmentsSource();
    _classesStream = _source.watchClasses();
    widget.refreshSignal?.addListener(_handleDashboardRefresh);
  }

  @override
  void didUpdateWidget(covariant AdminDashboardTeacherAssignments oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.refreshSignal != widget.refreshSignal) {
      oldWidget.refreshSignal?.removeListener(_handleDashboardRefresh);
      widget.refreshSignal?.addListener(_handleDashboardRefresh);
    }
    if (oldWidget.source != widget.source && widget.source != null) {
      _source = widget.source!;
      _refresh();
    }
  }

  @override
  void dispose() {
    widget.refreshSignal?.removeListener(_handleDashboardRefresh);
    super.dispose();
  }

  void _handleDashboardRefresh() {
    if (mounted) _refresh();
  }

  void _refresh() {
    setState(() {
      _countsFuture = null;
      _countsClassKey = null;
      _classesStream = _source.watchClasses();
    });
  }

  Future<Map<String, int>> _loadCounts(
    Map<String, List<String>> classes,
  ) {
    final classKey = (classes.keys.toList()..sort()).join('\\u0000');
    if (_countsFuture == null || _countsClassKey != classKey) {
      _countsClassKey = classKey;
      _countsFuture = _source.loadAssignedTeacherCounts(classes);
    }
    return _countsFuture!;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Teachers by class',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            IconButton(
              tooltip: 'Refresh teacher assignments',
              onPressed: _refresh,
              icon: const Icon(Icons.refresh),
            ),
          ],
        ),
        const SizedBox(height: 8),
        StreamBuilder<Map<String, List<String>>>(
          stream: _classesStream,
          builder: (context, classesSnapshot) {
            if (classesSnapshot.hasError) {
              return _message(
                context,
                'Class information could not be loaded.',
                action: _refresh,
              );
            }
            if (!classesSnapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }
            final classes = classesSnapshot.data!;
            if (classes.isEmpty) {
              return _message(
                context,
                'No active classes are configured.',
              );
            }
            return FutureBuilder<Map<String, int>>(
              future: _loadCounts(classes),
              builder: (context, countsSnapshot) {
                if (countsSnapshot.hasError) {
                  return _message(
                    context,
                    'Teacher assignments could not be loaded.',
                    action: _refresh,
                  );
                }
                if (!countsSnapshot.hasData) {
                  return const Padding(
                    padding: EdgeInsets.all(16),
                    child: Center(child: CircularProgressIndicator()),
                  );
                }
                final counts = countsSnapshot.data!;
                final unassigned = classes.keys
                    .where((className) => (counts[className] ?? 0) == 0)
                    .toList();
                return Column(
                  children: [
                    if (unassigned.isNotEmpty)
                      Container(
                        width: double.infinity,
                        margin: const EdgeInsets.only(bottom: 10),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: theme.colorScheme.errorContainer
                              .withOpacity(.45),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          'No assigned teachers: ${unassigned.join(', ')}',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ...classes.keys.map((className) {
                      final count = counts[className] ?? 0;
                      return Card(
                        margin: const EdgeInsets.only(bottom: 8),
                        child: ListTile(
                          leading: CircleAvatar(
                            child: Icon(
                              count == 0
                                  ? Icons.person_off_outlined
                                  : Icons.people_alt_outlined,
                            ),
                          ),
                          title: Text(className),
                          subtitle: Text(
                            count == 0
                                ? 'No active teacher assignments'
                                : '$count assigned teacher(s)',
                          ),
                          trailing: count == 0
                              ? const Icon(Icons.warning_amber_rounded)
                              : const Icon(Icons.check_circle_outline),
                        ),
                      );
                    }),
                    Text(
                      'Counts are distinct teacher accounts with at least one active course assignment in each class.',
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                );
              },
            );
          },
        ),
      ],
    );
  }

  Widget _message(
    BuildContext context,
    String message, {
    VoidCallback? action,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        border: Border.all(
          color: Theme.of(context).dividerColor.withOpacity(.35),
        ),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Expanded(child: Text(message)),
          if (action != null)
            TextButton(onPressed: action, child: const Text('Retry')),
        ],
      ),
    );
  }
}
