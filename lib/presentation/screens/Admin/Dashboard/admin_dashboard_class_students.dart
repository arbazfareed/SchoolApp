import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/material.dart';
import 'package:school_system/data/repositories/class_registry_repository.dart';
import 'package:school_system/presentation/screens/Admin/student_management/Student_List/student_list_screen.dart';

class AdminDashboardClassStudentCounts {
  final int total;
  final Map<String, int> sectionCounts;

  const AdminDashboardClassStudentCounts({
    required this.total,
    required this.sectionCounts,
  });
}

abstract class AdminDashboardClassStudentsSource {
  Stream<Map<String, List<String>>> watchClasses();
  Future<Map<String, AdminDashboardClassStudentCounts>> loadCounts(
    Map<String, List<String>> classes,
  );
  Future<int> loadOutsideActiveClassCount(
    Map<String, AdminDashboardClassStudentCounts> counts,
  );
}

class FirestoreAdminDashboardClassStudentsSource
    implements AdminDashboardClassStudentsSource {
  FirestoreAdminDashboardClassStudentsSource({
    FirebaseFirestore? firestore,
    ClassRegistryRepository? classRegistryRepository,
  })  : _firestore = firestore ?? FirebaseFirestore.instance,
        _classRegistryRepository = classRegistryRepository ??
            ClassRegistryRepository(firestore: firestore ?? FirebaseFirestore.instance);

  final FirebaseFirestore _firestore;
  final ClassRegistryRepository _classRegistryRepository;

  @override
  Stream<Map<String, List<String>>> watchClasses() =>
      _classRegistryRepository.watchActiveClasses();

  @override
  Future<int> loadOutsideActiveClassCount(
    Map<String, AdminDashboardClassStudentCounts> counts,
  ) async {
    final totalResult = await _firestore.collection('students').count().get();
    final activeClassTotal = counts.values.fold<int>(
      0,
      (total, classCounts) => total + classCounts.total,
    );
    return ((totalResult.count ?? 0) - activeClassTotal)
        .clamp(0, 1 << 31)
        .toInt();
  }

  @override
  Future<Map<String, AdminDashboardClassStudentCounts>> loadCounts(
    Map<String, List<String>> classes,
  ) async {
    final entries = await Future.wait(classes.entries.map((entry) async {
      final classQuery = _firestore
          .collection('students')
          .where('class', isEqualTo: entry.key);
      final totalResult = await classQuery.count().get();
      final sectionEntries = await Future.wait(entry.value.map((section) async {
        final result = await classQuery
            .where('section', isEqualTo: section)
            .count()
            .get();
        return MapEntry(section, result.count ?? 0);
      }));
      return MapEntry(
        entry.key,
        AdminDashboardClassStudentCounts(
          total: totalResult.count ?? 0,
          sectionCounts: Map<String, int>.fromEntries(sectionEntries),
        ),
      );
    }));
    return Map<String, AdminDashboardClassStudentCounts>.fromEntries(entries);
  }
}

class AdminDashboardClassStudents extends StatefulWidget {
  final AdminDashboardClassStudentsSource? source;
  final ValueListenable<int>? refreshSignal;

  const AdminDashboardClassStudents({super.key, this.source, this.refreshSignal});

  @override
  State<AdminDashboardClassStudents> createState() =>
      _AdminDashboardClassStudentsState();
}

class _AdminDashboardClassStudentsState
    extends State<AdminDashboardClassStudents> {
  late AdminDashboardClassStudentsSource _source;
  late Stream<Map<String, List<String>>> _classesStream;
  Map<String, List<String>>? _lastClasses;
  Future<Map<String, AdminDashboardClassStudentCounts>>? _countsFuture;
  Future<int>? _outsideCountFuture;

  @override
  void initState() {
    super.initState();
    _source = widget.source ?? FirestoreAdminDashboardClassStudentsSource();
    _classesStream = _source.watchClasses();
    widget.refreshSignal?.addListener(_handleDashboardRefresh);
  }

  @override
  void didUpdateWidget(covariant AdminDashboardClassStudents oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.refreshSignal != widget.refreshSignal) {
      oldWidget.refreshSignal?.removeListener(_handleDashboardRefresh);
      widget.refreshSignal?.addListener(_handleDashboardRefresh);
    }
  }

  void _handleDashboardRefresh() {
    if (mounted) _retry();
  }

  @override
  void dispose() {
    widget.refreshSignal?.removeListener(_handleDashboardRefresh);
    super.dispose();
  }

  void _retry() {
    setState(() {
      _lastClasses = null;
      _countsFuture = null;
      _outsideCountFuture = null;
      _classesStream = _source.watchClasses();
    });
  }

  Future<Map<String, AdminDashboardClassStudentCounts>> _countsFor(
    Map<String, List<String>> classes,
  ) {
    if (!identical(_lastClasses, classes) || _countsFuture == null) {
      _lastClasses = classes;
      _countsFuture = _source.loadCounts(classes);
    }
    return _countsFuture!;
  }

  Future<int> _outsideCountFor(
    Map<String, AdminDashboardClassStudentCounts> counts,
  ) => _outsideCountFuture ??= _source.loadOutsideActiveClassCount(counts);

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
                'Students by class',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            IconButton(
              tooltip: 'Refresh student counts',
              onPressed: _retry,
              icon: const Icon(Icons.refresh),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          'Choose a class to view and manage its student records.',
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurface.withOpacity(.65),
          ),
        ),
        const SizedBox(height: 12),
        StreamBuilder<Map<String, List<String>>>(
          stream: _classesStream,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return _ClassStudentsMessage(
                message: 'Class information could not be loaded.',
                action: _retry,
              );
            }
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Padding(
                padding: EdgeInsets.all(20),
                child: Center(child: CircularProgressIndicator()),
              );
            }
            final classes = snapshot.data ?? const <String, List<String>>{};
            return FutureBuilder<Map<String, AdminDashboardClassStudentCounts>>(
              future: _countsFor(classes),
              builder: (context, countsSnapshot) {
                if (countsSnapshot.hasError) {
                  return _ClassStudentsMessage(
                    message: 'Class student totals could not be loaded.',
                    action: _retry,
                  );
                }
                if (countsSnapshot.connectionState != ConnectionState.done) {
                  return const Padding(
                    padding: EdgeInsets.all(20),
                    child: Center(child: CircularProgressIndicator()),
                  );
                }
                final counts = countsSnapshot.data;
                if (counts == null) {
                  return _ClassStudentsMessage(
                    message: 'Class student totals are unavailable.',
                    action: _retry,
                  );
                }
                final classNames = classes.keys.toList()
                  ..sort(_compareClassNames);
                return FutureBuilder<int>(
                  future: _outsideCountFor(counts),
                  builder: (context, outsideSnapshot) {
                    if (outsideSnapshot.hasError) {
                      return _ClassStudentsMessage(
                        message: 'Students outside active classes could not be counted.',
                        action: _retry,
                      );
                    }
                    if (outsideSnapshot.connectionState != ConnectionState.done) {
                      return const Padding(
                        padding: EdgeInsets.all(12),
                        child: Center(child: CircularProgressIndicator()),
                      );
                    }
                    final outsideCount = outsideSnapshot.data ?? 0;
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (classNames.isEmpty)
                          const _ClassStudentsMessage(
                            message: 'No active classes are configured yet.',
                          ),
                        ...classNames.map((className) {
                          final classCounts = counts[className];
                          if (classCounts == null) {
                            return const SizedBox.shrink();
                          }
                          return _ClassStudentCard(
                            className: className,
                            counts: classCounts,
                            onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => StudentListScreen(
                                  initialClassFilter: className,
                                ),
                              ),
                            ),
                          );
                        }),
                        _OutsideClassStudentsCard(count: outsideCount),
                      ],
                    );
                  },
                );
              },
            );
          },
        ),
      ],
    );
  }

  int _compareClassNames(String a, String b) {
    int rank(String value) {
      final normalized = value.trim().toLowerCase();
      if (normalized == 'nursery') return -2;
      if (normalized == 'prep' || normalized == 'kg') return -1;
      final number = int.tryParse(normalized);
      return number == null ? 100000 : number;
    }

    final rankComparison = rank(a).compareTo(rank(b));
    return rankComparison == 0
        ? a.toLowerCase().compareTo(b.toLowerCase())
        : rankComparison;
  }
}

class _ClassStudentCard extends StatelessWidget {
  final String className;
  final AdminDashboardClassStudentCounts counts;
  final VoidCallback onTap;

  const _ClassStudentCard({
    required this.className,
    required this.counts,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final sections = counts.sectionCounts.entries.toList();
    final configuredSectionTotal =
        sections.fold<int>(0, (total, section) => total + section.value);
    final unassignedCount = counts.total - configuredSectionTotal;
    if (unassignedCount > 0) {
      sections.add(MapEntry('Other / unconfigured', unassignedCount));
    }
    sections.sort((a, b) => a.key.compareTo(b.key));
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: theme.dividerColor.withOpacity(.35)),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    backgroundColor: theme.colorScheme.primary.withOpacity(.10),
                    child: Icon(Icons.class_outlined, color: theme.colorScheme.primary),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      className,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        counts.total.toString(),
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text('students', style: theme.textTheme.labelSmall),
                    ],
                  ),
                  const SizedBox(width: 4),
                  const Icon(Icons.chevron_right),
                ],
              ),
              if (sections.isNotEmpty) ...[
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: sections.map((section) {
                    return Chip(
                      visualDensity: VisualDensity.compact,
                      label: Text('${section.key}: ${section.value}'),
                    );
                  }).toList(),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _ClassStudentsMessage extends StatelessWidget {
  final String message;
  final VoidCallback? action;

  const _ClassStudentsMessage({required this.message, this.action});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: theme.dividerColor.withOpacity(.35)),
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

class _OutsideClassStudentsCard extends StatelessWidget {
  final int count;

  const _OutsideClassStudentsCard({required this.count});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: theme.dividerColor.withOpacity(.35)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            Icon(Icons.info_outline, color: theme.colorScheme.secondary),
            const SizedBox(width: 12),
            const Expanded(
              child: Text('Students outside active class registry'),
            ),
            Text(
              count.toString(),
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
