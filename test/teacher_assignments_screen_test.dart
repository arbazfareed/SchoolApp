import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:school_system/config/theme.dart';
import 'package:school_system/presentation/screens/Teacher/Assignments/teacher_assignments_screen.dart';

void main() {
  final controllers = <StreamController<List<Map<String, dynamic>>>>[];

  StreamController<List<Map<String, dynamic>>> controller() {
    final value = StreamController<List<Map<String, dynamic>>>.broadcast(sync: true);
    controllers.add(value);
    return value;
  }

  Map<String, dynamic> assessment(String title) => {
        'title': title,
        'type': 'Quiz',
        'class': 'Grade 7',
        'section': 'A',
        'createdAt': DateTime(2026, 12, 7),
        'studentRecordCount': 8,
      };

  tearDown(() async {
    for (final value in controllers) {
      await value.close();
    }
    controllers.clear();
  });

  testWidgets('search rebuilds keep the same assessment stream', (tester) async {
    final source = controller();
    var calls = 0;
    final factory = (String _) {
      calls++;
      return source.stream;
    };

    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.lightTheme,
      home: TeacherAssignmentsScreen(
        teacherId: 'teacher-1',
        assessmentsStreamFactory: factory,
      ),
    ));
    await tester.pump();
    expect(calls, 1);

    await tester.enterText(find.byType(TextField), 'math');
    await tester.pump();
    expect(calls, 1);

    source.add([assessment('Math Quiz')]);
    await tester.pump();
    expect(find.text('Math Quiz'), findsOneWidget);
  });

  testWidgets('retry creates a fresh assessment stream after an error', (tester) async {
    final first = controller();
    final second = controller();
    var calls = 0;
    final factory = (String _) => ++calls == 1 ? first.stream : second.stream;

    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.lightTheme,
      home: TeacherAssignmentsScreen(
        teacherId: 'teacher-1',
        assessmentsStreamFactory: factory,
      ),
    ));
    await tester.pump();

    first.addError(StateError('temporary failure'));
    await tester.pump();
    expect(find.text('Could not load your assessments.'), findsOneWidget);

    await tester.tap(find.text('Retry'));
    await tester.pump();
    expect(calls, 2);

    second.add([assessment('Recovered Quiz')]);
    await tester.pump();
    expect(find.text('Recovered Quiz'), findsOneWidget);
  });

  testWidgets('changing teacher identity resets old assessment snapshot', (tester) async {
    final first = controller();
    final second = controller();
    var teacherId = 'teacher-1';
    final requestedTeachers = <String>[];
    final factory = (String id) {
      requestedTeachers.add(id);
      return id == 'teacher-1' ? first.stream : second.stream;
    };

    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.lightTheme,
      home: StatefulBuilder(
        builder: (context, setParentState) => Column(
          children: [
            TextButton(
              key: const Key('change-teacher'),
              onPressed: () => setParentState(() => teacherId = 'teacher-2'),
              child: const Text('Change teacher'),
            ),
            Expanded(
              child: TeacherAssignmentsScreen(
                teacherId: teacherId,
                assessmentsStreamFactory: factory,
              ),
            ),
          ],
        ),
      ),
    ));
    await tester.pump();
    first.add([assessment('Teacher One Quiz')]);
    await tester.pump();
    expect(find.text('Teacher One Quiz'), findsOneWidget);

    await tester.tap(find.byKey(const Key('change-teacher')));
    await tester.pump();
    expect(requestedTeachers, ['teacher-1', 'teacher-2']);
    expect(find.text('Teacher One Quiz'), findsNothing);

    second.add([assessment('Teacher Two Quiz')]);
    await tester.pump();
    expect(find.text('Teacher Two Quiz'), findsOneWidget);
  });
}
