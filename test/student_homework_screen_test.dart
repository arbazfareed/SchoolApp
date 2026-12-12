import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:school_system/data/models/homework_assignment.dart';
import 'package:school_system/presentation/screens/Student/Assignments/student_homework_screen.dart';

void main() {
  final created = DateTime(2026, 12, 10, 9);
  final today = DateTime(2026, 12, 12);
  HomeworkAssignment homework({
    required String id,
    required String title,
    DateTime? dueAt,
  }) => HomeworkAssignment(
        id: id,
        teacherId: 'teacher-1',
        courseId: 'math',
        className: 'Grade 7',
        section: 'A',
        title: title,
        instructions: 'Complete the assigned work.',
        dueAt: dueAt,
        isPublished: true,
        createdAt: created,
        updatedAt: created,
      );

  testWidgets('shows published homework and due date status', (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: StudentHomeworkScreen(
        authUid: 'student-auth-1',
        clock: () => today,
        assignments: Stream.value([
          homework(
            id: 'upcoming',
            title: 'Fractions practice',
            dueAt: DateTime(2026, 12, 15),
          ),
        ]),
      ),
    ));
    await tester.pumpAndSettle();

    expect(find.text('My Homework'), findsOneWidget);
    expect(find.text('Fractions practice'), findsOneWidget);
    expect(find.text('Complete the assigned work.'), findsOneWidget);
    expect(find.text('Grade 7 • Section A'), findsOneWidget);
    expect(find.text('Due 15/12/2026'), findsOneWidget);
    expect(find.text('Upcoming'), findsOneWidget);
    expect(find.text('All (1)'), findsOneWidget);
  });

  testWidgets('filters overdue, upcoming and undated homework', (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: StudentHomeworkScreen(
        authUid: 'student-auth-1',
        clock: () => today,
        assignments: Stream.value([
          homework(
            id: 'late',
            title: 'Past homework',
            dueAt: DateTime(2026, 12, 11),
          ),
          homework(
            id: 'today',
            title: 'Due today homework',
            dueAt: DateTime(2026, 12, 12, 23, 59),
          ),
          homework(
            id: 'future',
            title: 'Future homework',
            dueAt: DateTime(2026, 12, 20),
          ),
          homework(id: 'undated', title: 'Flexible homework'),
        ]),
      ),
    ));
    await tester.pumpAndSettle();

    expect(find.text('Overdue (1)'), findsOneWidget);
    expect(find.text('Upcoming (2)'), findsOneWidget);
    expect(find.text('No due date (1)'), findsOneWidget);
    expect(find.text('Overdue'), findsOneWidget);
    expect(find.text('Due today'), findsOneWidget);

    await tester.tap(find.text('Overdue (1)'));
    await tester.pumpAndSettle();
    expect(find.text('Past homework'), findsOneWidget);
    expect(find.text('Due today homework'), findsNothing);
    expect(find.text('Future homework'), findsNothing);
    expect(find.text('Flexible homework'), findsNothing);

    await tester.tap(find.text('Upcoming (2)'));
    await tester.pumpAndSettle();
    expect(find.text('Due today homework'), findsOneWidget);
    expect(find.text('Future homework'), findsOneWidget);
    expect(find.text('Past homework'), findsNothing);

    await tester.tap(find.text('No due date (1)'));
    await tester.pumpAndSettle();
    expect(find.text('Flexible homework'), findsOneWidget);
    expect(find.text('Past homework'), findsNothing);
  });

  testWidgets('shows a clear empty state when no homework is published',
      (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: StudentHomeworkScreen(
        authUid: 'student-auth-1',
        assignments: Stream.value(const []),
      ),
    ));
    await tester.pumpAndSettle();

    expect(find.text('No published homework yet.'), findsOneWidget);
    expect(find.text('New homework from your teachers will appear here.'),
        findsOneWidget);
  });

  testWidgets('shows a filtered empty state when selected category has no tasks',
      (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: StudentHomeworkScreen(
        authUid: 'student-auth-1',
        clock: () => today,
        assignments: Stream.value([
          homework(
            id: 'future',
            title: 'Future homework',
            dueAt: DateTime(2026, 12, 20),
          ),
        ]),
      ),
    ));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Overdue (0)'));
    await tester.pumpAndSettle();
    expect(find.text('No overdue homework.'), findsOneWidget);
  });

  testWidgets('shows a retry action when the homework stream fails',
      (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: StudentHomeworkScreen(
        authUid: 'student-auth-1',
        assignments: Stream.error(StateError('Permission denied')),
      ),
    ));
    await tester.pumpAndSettle();

    expect(find.text('Unable to load your homework.'), findsOneWidget);
    expect(find.text('Retry'), findsOneWidget);
  });

  testWidgets("loads and submits a student's written homework response",
      (tester) async {
    String? submitted;
    await tester.pumpWidget(MaterialApp(
      home: StudentHomeworkScreen(
        authUid: 'student-auth-1',
        assignments: Stream.value([
          homework(
            id: 'homework-1',
            title: 'Fractions practice',
            dueAt: DateTime(2026, 12, 20),
          ),
        ]),
        loadSubmissionResponse: (_) async => 'My saved answer',
        submitResponse: (_, response) async {
          submitted = response;
        },
      ),
    ));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Submit / edit response'));
    await tester.pumpAndSettle();
    expect(find.text('Submit: Fractions practice'), findsOneWidget);
    expect(find.text('My saved answer'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'The answer is 3/4.');
    await tester.pump();
    await tester.tap(find.text('Submit response'));
    await tester.pumpAndSettle();

    expect(submitted, 'The answer is 3/4.');
    expect(find.text('Homework response submitted.'), findsOneWidget);
  });
}
