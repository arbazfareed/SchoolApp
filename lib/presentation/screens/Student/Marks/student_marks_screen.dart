import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:school_system/data/models/mark_record.dart';
import 'package:school_system/data/models/student_marks_result.dart';
import 'package:school_system/data/repositories/marks_repository.dart';
import 'package:school_system/data/utils/student_marks_data_source.dart';
import 'package:school_system/data/utils/mark_correction_label.dart';
import 'package:school_system/presentation/viewmodels/auth_viewmodel.dart';

class StudentMarksScreen extends StatefulWidget {
  const StudentMarksScreen({super.key, this.dataSource, this.authUidProvider});

  /// Optional seams keep the screen testable without initializing Firebase.
  final StudentMarksDataSource? dataSource;
  final String? Function()? authUidProvider;

  @override
  State<StudentMarksScreen> createState() => _StudentMarksScreenState();
}

class _StudentMarksScreenState extends State<StudentMarksScreen> {
  late final StudentMarksDataSource _dataSource;
  String? _resolvedStudentId;

  @override
  void initState() {
    super.initState();
    final injectedDataSource = widget.dataSource;
    if (injectedDataSource != null) {
      _dataSource = injectedDataSource;
    } else {
      final repository = MarksRepository();
      _dataSource = StudentMarksDataSource(
        resolveStudentId: repository.studentIdForAuthUid,
        watchMarks: repository.watchStudentMarksWithDiagnostics,
      );
    }
  }

  void _refreshMarks() {
    final studentId = _resolvedStudentId;
    if (studentId == null) return;
    setState(() => _dataSource.retryMarks(studentId));
  }

  @override
  Widget build(BuildContext context) {
    final uid = widget.authUidProvider != null
        ? widget.authUidProvider!()
        : context.watch<AuthViewModel>().userData?.uid;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Marks & Performance'),
        actions: [
          IconButton(
            tooltip: 'Refresh marks',
            onPressed: _resolvedStudentId == null ? null : _refreshMarks,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: uid == null
          ? const Center(child: CircularProgressIndicator())
          : FutureBuilder<String?>(
              key: ValueKey(uid),
              future: _dataSource.identityFor(uid),
              builder: (context, identitySnapshot) {
                if (identitySnapshot.hasError) {
                  return _RetryMessage(
                    message: 'Unable to verify your student account.',
                    onRetry: () {
                      setState(() => _dataSource.retryIdentity(uid));
                    },
                  );
                }
                if (identitySnapshot.connectionState != ConnectionState.done) {
                  return const Center(child: CircularProgressIndicator());
                }
                final studentId = identitySnapshot.data;
                _resolvedStudentId = studentId;
                if (studentId == null) {
                  return const Center(
                    child: Padding(
                      padding: EdgeInsets.all(24),
                      child: Text(
                        'Your school student record is not linked to this account. Please contact the administrator.',
                      ),
                    ),
                  );
                }
                return StreamBuilder<StudentMarksResult>(
                  key: ValueKey(studentId),
                  stream: _dataSource.marksFor(studentId),
                  builder: (context, snapshot) {
                    if (snapshot.hasError) {
                      return _RetryMessage(
                        message: 'Unable to load marks. Please check your connection and try again.',
                        onRetry: () {
                          setState(() => _dataSource.retryMarks(studentId));
                        },
                      );
                    }
                    if (!snapshot.hasData) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    final result = snapshot.data!;
                    final records = result.records;
                    if (records.isEmpty && result.invalidRecordCount == 0) {
                      return const Center(child: Text('No marks published yet.'));
                    }
                    final earned = records.fold<double>(0, (sum, record) => sum + record.score);
                    final possible = records.fold<double>(0, (sum, record) => sum + record.maxScore);
                    final percent = possible > 0 ? earned / possible * 100 : null;
                    return Column(
                      children: [
                        if (result.invalidRecordCount > 0)
                          Card(
                            margin: const EdgeInsets.all(12),
                            child: ListTile(
                              leading: const Icon(Icons.warning_amber_rounded),
                              title: Text(
                                result.invalidRecordCount == 1
                                    ? '1 mark could not be displayed'
                                    : '${result.invalidRecordCount} marks could not be displayed',
                              ),
                              subtitle: const Text(
                                'Some saved mark data is incomplete or invalid. Your displayed totals include only valid records. Please contact your school administrator.',
                              ),
                            ),
                          ),
                        if (records.isNotEmpty) Card(
                          child: ListTile(
                            title: const Text('Overall score'),
                            subtitle: Text('${records.length} assessments'),
                            trailing: Text(
                              percent == null ? '—' : '${percent.toStringAsFixed(1)}%',
                              style: Theme.of(context).textTheme.headlineSmall,
                            ),
                          ),
                        ),
                        if (records.isNotEmpty) Expanded(
                          child: ListView.builder(
                            itemCount: records.length,
                            itemBuilder: (context, index) {
                              final record = records[index];
                              return Card(
                                margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                                child: ListTile(
                                  title: Text(record.assessmentTitle),
                                  subtitle: Text(
                                    [
                                      '${record.assessmentType} • ${record.className} ${record.section} • ${record.date.toLocal().toString().split(' ')[0]}',
                                      markCorrectionLabel(
                                        createdAt: record.createdAt,
                                        updatedAt: record.updatedAt,
                                      ),
                                    ].whereType<String>().join(' • '),
                                  ),
                                  trailing: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Text('${record.score.toStringAsFixed(1)} / ${record.maxScore.toStringAsFixed(1)}'),
                                      Text('${record.percentage.toStringAsFixed(1)}%'),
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
}

class _RetryMessage extends StatelessWidget {
  const _RetryMessage({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }
}
