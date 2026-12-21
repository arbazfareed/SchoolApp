import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:school_system/config/theme.dart';
import 'package:school_system/presentation/screens/Teacher/Dashboard/Widget/teacher_assignment_overview_section.dart';

void main() {
  final controllers = <StreamController<List<Map<String, dynamic>>>>[];

  StreamController<List<Map<String, dynamic>>> controller() {
    final value = StreamController<List<Map<String, dynamic>>>.broadcast(sync: true);
    controllers.add(value);
    return value;
  }

  tearDown(() async {
    for (final value in controllers) {
      await value.close();
    }
    controllers.clear();
  });

  testWidgets('shows active assignment and unique class-section counts',
      (tester) async {
    final source = controller();
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.lightTheme,
      home: Scaffold(
        body: TeacherAssignmentOverviewSection(
          teacherId: 'teacher-1',
          streamFactory: (_) => source.stream,
          rosterStreamFactory: ({required courseId, required className, required section}) => Stream.value(const []),
        ),
      ),
    ));
    await tester.pump();

    source.add([
      {'courseId': 'math', 'class': 'Grade 6', 'section': 'A'},
      {'courseId': 'science', 'class': 'Grade 6', 'section': 'A'},
      {'courseId': 'math', 'class': 'Grade 7', 'section': 'B'},
    ]);
    await tester.pump();

    expect(find.text('Teaching Overview'), findsOneWidget);
    expect(find.text('Active assignments'), findsOneWidget);
    expect(find.text('Class sections'), findsOneWidget);
    expect(find.text('3'), findsOneWidget);
    expect(find.text('2'), findsOneWidget);
  });

  testWidgets('shows an empty state when no active assignments exist',
      (tester) async {
    final source = controller();
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.lightTheme,
      home: Scaffold(
        body: TeacherAssignmentOverviewSection(
          teacherId: 'teacher-1',
          streamFactory: (_) => source.stream,
        ),
      ),
    ));
    await tester.pump();

    source.add([]);
    await tester.pump();

    expect(
      find.text('No active teaching assignments are linked to your account.'),
      findsOneWidget,
    );
  });

  testWidgets('retries after an assignment stream failure', (tester) async {
    final first = controller();
    final second = controller();
    var calls = 0;

    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.lightTheme,
      home: Scaffold(
        body: TeacherAssignmentOverviewSection(
          teacherId: 'teacher-1',
          streamFactory: (_) => ++calls == 1 ? first.stream : second.stream,
          rosterStreamFactory: ({required courseId, required className, required section}) => Stream.value(const []),
        ),
      ),
    ));
    await tester.pump();

    first.addError(StateError('temporary failure'));
    await tester.pump();
    expect(find.text('Could not load your teaching overview.'), findsOneWidget);

    await tester.tap(find.text('Retry'));
    await tester.pump();
    expect(calls, 2);

    second.add([
      {'courseId': 'math', 'class': 'Grade 8', 'section': 'A'},
    ]);
    await tester.pump();
    expect(find.text('1'), findsNWidgets(2));
  });
  testWidgets('opens the assigned live roster from a dashboard assignment card',
      (tester) async {
    final assignments = controller();
    var rosterFactoryCalls = 0;
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.lightTheme,
      home: Scaffold(
        body: TeacherAssignmentOverviewSection(
          teacherId: 'teacher-1',
          streamFactory: (_) => assignments.stream,
          rosterStreamFactory: ({
            required courseId,
            required className,
            required section,
          }) {
            rosterFactoryCalls++;
            return Stream.value([
            {
              'studentId': 'student-1',
              'studentName': 'Ayesha Khan',
              'rollNumber': 'ST-001',
            },
          ]);
          },
        ),
      ),
    ));
    await tester.pump();
    assignments.add([
      {'courseId': 'math', 'class': 'Grade 6', 'section': 'A'},
    ]);
    await tester.pump();
    expect(rosterFactoryCalls, 1);

    await tester.tap(find.byKey(
      const ValueKey('teacher-assignment-math-Grade 6-A'),
    ));
    await tester.pumpAndSettle();

    expect(find.text('Ayesha Khan'), findsOneWidget);
    expect(find.text('Roll No. ST-001'), findsOneWidget);
    expect(find.text('Class Grade 6'), findsOneWidget);
  });

  testWidgets('rebinds the assignment stream when dashboard refreshes',
      (tester) async {
    final first = controller();
    final second = controller();
    var refreshRevision = 0;
    var calls = 0;

    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.lightTheme,
      home: StatefulBuilder(
        builder: (context, setParentState) => Scaffold(
          body: Column(
            children: [
              TextButton(
                key: const Key('refresh-overview'),
                onPressed: () => setParentState(() => refreshRevision++),
                child: const Text('Refresh overview'),
              ),
              TeacherAssignmentOverviewSection(
                teacherId: 'teacher-1',
                refreshRevision: refreshRevision,
                streamFactory: (_) => ++calls == 1 ? first.stream : second.stream,
                rosterStreamFactory: ({required courseId, required className, required section}) => Stream.value(const []),
              ),
            ],
          ),
        ),
      ),
    ));
    await tester.pump();
    expect(calls, 1);

    first.add([
      {'courseId': 'math', 'class': 'Grade 6', 'section': 'A'},
    ]);
    await tester.pump();
    expect(find.text('1'), findsNWidgets(2));

    await tester.tap(find.byKey(const Key('refresh-overview')));
    await tester.pump();
    expect(calls, 2);

    second.add([
      {'courseId': 'math', 'class': 'Grade 7', 'section': 'B'},
      {'courseId': 'science', 'class': 'Grade 7', 'section': 'B'},
    ]);
    await tester.pump();
    expect(find.text('2'), findsOneWidget);
  });

}
