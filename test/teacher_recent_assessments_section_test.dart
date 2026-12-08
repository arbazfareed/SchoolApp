import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:school_system/config/theme.dart';
import 'package:school_system/presentation/screens/Teacher/Dashboard/Widget/recent_assignments_section.dart';

void main() {
  final controllers = <StreamController<List<Map<String, dynamic>>>>[];

  StreamController<List<Map<String, dynamic>>> createController() {
    final controller =
        StreamController<List<Map<String, dynamic>>>.broadcast(sync: true);
    controllers.add(controller);
    return controller;
  }

  Map<String, dynamic> assessment(String title) => {
        'title': title,
        'type': 'Quiz',
        'class': 'Grade 6',
        'section': 'A',
        'createdAt': DateTime(2026, 12, 7),
        'studentRecordCount': 12,
      };

  tearDown(() async {
    for (final controller in controllers) {
      await controller.close();
    }
    controllers.clear();
  });

  testWidgets('keeps the assessment stream across parent rebuilds',
      (tester) async {
    final controller = createController();
    var factoryCalls = 0;
    final streamFactory = (String _) {
      factoryCalls++;
      return controller.stream;
    };

    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.lightTheme,
      home: Scaffold(
        body: StatefulBuilder(
          builder: (context, setParentState) => Column(
            children: [
              TextButton(
                key: const Key('rebuild-parent'),
                onPressed: () => setParentState(() {}),
                child: const Text('Rebuild'),
              ),
              RecentAssignmentsSection(
                teacherId: 'teacher-1',
                assessmentsStreamFactory: streamFactory,
              ),
            ],
          ),
        ),
      ),
    ));
    await tester.pump();

    expect(factoryCalls, 1);
    await tester.tap(find.byKey(const Key('rebuild-parent')));
    await tester.pump();
    expect(factoryCalls, 1);

    controller.add([assessment('Unit 4 Quiz')]);
    await tester.pump();
    expect(find.text('Unit 4 Quiz'), findsOneWidget);
  });

  testWidgets('retries a failed assessment stream with a new subscription',
      (tester) async {
    final first = createController();
    final second = createController();
    var factoryCalls = 0;

    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.lightTheme,
      home: Scaffold(
        body: RecentAssignmentsSection(
          teacherId: 'teacher-1',
          assessmentsStreamFactory: (_) {
            factoryCalls++;
            return factoryCalls == 1 ? first.stream : second.stream;
          },
        ),
      ),
    ));
    await tester.pump();

    first.addError(StateError('temporary failure'));
    await tester.pump();
    expect(find.text('Could not load recent assessments.'), findsOneWidget);

    await tester.tap(find.text('Retry'));
    await tester.pump();
    expect(factoryCalls, 2);

    second.add([assessment('Recovered Quiz')]);
    await tester.pump();
    expect(find.text('Recovered Quiz'), findsOneWidget);
  });

  testWidgets('rebinds when the teacher identity changes', (tester) async {
    final first = createController();
    final second = createController();
    var teacherId = 'teacher-1';
    final calls = <String>[];

    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.lightTheme,
      home: StatefulBuilder(
        builder: (context, setParentState) => Scaffold(
          body: Column(
            children: [
              TextButton(
                key: const Key('change-teacher'),
                onPressed: () => setParentState(() {
                  teacherId = 'teacher-2';
                }),
                child: const Text('Change teacher'),
              ),
              RecentAssignmentsSection(
                teacherId: teacherId,
                assessmentsStreamFactory: (id) {
                  calls.add(id);
                  return id == 'teacher-1' ? first.stream : second.stream;
                },
              ),
            ],
          ),
        ),
      ),
    ));
    await tester.pump();
    expect(calls, ['teacher-1']);

    await tester.tap(find.byKey(const Key('change-teacher')));
    await tester.pump();
    expect(calls, ['teacher-1', 'teacher-2']);

    second.add([assessment('Teacher Two Quiz')]);
    await tester.pump();
    expect(find.text('Teacher Two Quiz'), findsOneWidget);
  });
  testWidgets('rebinds the assessment stream when dashboard refreshes',
      (tester) async {
    final first = createController();
    final second = createController();
    var refreshRevision = 0;
    var calls = 0;

    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.lightTheme,
      home: StatefulBuilder(
        builder: (context, setParentState) => Scaffold(
          body: Column(
            children: [
              TextButton(
                key: const Key('refresh-assessments'),
                onPressed: () => setParentState(() => refreshRevision++),
                child: const Text('Refresh assessments'),
              ),
              RecentAssignmentsSection(
                teacherId: 'teacher-1',
                refreshRevision: refreshRevision,
                assessmentsStreamFactory: (_) =>
                    ++calls == 1 ? first.stream : second.stream,
              ),
            ],
          ),
        ),
      ),
    ));
    await tester.pump();
    expect(calls, 1);

    first.add([assessment('Old Snapshot Quiz')]);
    await tester.pump();
    expect(find.text('Old Snapshot Quiz'), findsOneWidget);

    await tester.tap(find.byKey(const Key('refresh-assessments')));
    await tester.pump();
    expect(calls, 2);
    expect(find.text('Old Snapshot Quiz'), findsNothing);

    second.add([assessment('Refreshed Quiz')]);
    await tester.pump();
    expect(find.text('Refreshed Quiz'), findsOneWidget);
  });

}
