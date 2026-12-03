import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:school_system/data/repositories/marks_repository.dart';
import 'package:school_system/presentation/viewmodels/auth_viewmodel.dart';

class StudentMarksScreen extends StatelessWidget {
  const StudentMarksScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final uid = context.watch<AuthViewModel>().userData?.uid;
    final repository = MarksRepository();
    return Scaffold(
      appBar: AppBar(title: const Text('Marks & Performance')),
      body: uid == null
          ? const Center(child: CircularProgressIndicator())
          : FutureBuilder<String?>(
              future: repository.studentIdForAuthUid(uid),
              builder: (context, identitySnapshot) {
                if (identitySnapshot.hasError) {
                  return const Center(child: Text('Unable to verify your student account. Please retry.'));
                }
                if (identitySnapshot.connectionState != ConnectionState.done) {
                  return const Center(child: CircularProgressIndicator());
                }
                final studentId = identitySnapshot.data;
                if (studentId == null) {
                  return const Center(
                    child: Padding(
                      padding: EdgeInsets.all(24),
                      child: Text('Your school student record is not linked to this account. Please contact the administrator.'),
                    ),
                  );
                }
                return StreamBuilder(
                  stream: repository.watchStudentMarks(studentId),
                  builder: (context, snapshot) {
                    if (snapshot.hasError) {
                      return const Center(child: Text('Unable to load marks. Please try again later.'));
                    }
                    if (!snapshot.hasData) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    final records = snapshot.data!;
                    if (records.isEmpty) {
                      return const Center(child: Text('No marks published yet.'));
                    }
                    final earned = records.fold<double>(0, (sum, record) => sum + record.score);
                    final possible = records.fold<double>(0, (sum, record) => sum + record.maxScore);
                    final percent = possible > 0 ? earned / possible * 100 : null;
                    return Column(
                      children: [
                        Card(
                          child: ListTile(
                            title: const Text('Overall score'),
                            subtitle: Text('${records.length} assessments'),
                            trailing: Text(
                              percent == null ? '—' : '${percent.toStringAsFixed(1)}%',
                              style: Theme.of(context).textTheme.headlineSmall,
                            ),
                          ),
                        ),
                        Expanded(
                          child: ListView.builder(
                            itemCount: records.length,
                            itemBuilder: (context, index) {
                              final record = records[index];
                              return Card(
                                margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                                child: ListTile(
                                  title: Text(record.assessmentTitle),
                                  subtitle: Text(
                                    '${record.assessmentType} • ${record.className} ${record.section} • ${record.date.toLocal().toString().split(' ')[0]}',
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
