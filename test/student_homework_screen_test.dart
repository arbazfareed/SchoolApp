import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:school_system/data/models/homework_assignment.dart';
import 'package:school_system/presentation/screens/Student/Assignments/student_homework_screen.dart';

void main() {
  final created = DateTime(2026, 12, 10, 9);
  HomeworkAssignment homework({
    String title = 'Fractions practice',
    bool published = true,
    DateTime? dueAt,
  }) => HomeworkAssignment(
        id: 'homework-1',
        teacherId: 'teacher-1',
        courseId: 'math',
        className: 'Grade 7',
        section: 'A',
        title: title,
        instructions: 'Complete questions 1–10 in your notebook.',
        dueAt: dueAt,
        isPublished: published,
        createdAt: created,
        updatedAt: created,
      );

  testWidgets('shows published homework with instructions, class and due date',
      (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: StudentHomeworkScreen(
        authUid: 'student-auth-1',
        assignments: Stream.value([
          homework(dueAt: DateTime(2026, 12, 15)),
        ]),
      ),
    ));
    await tester.pumpAndSettle();

    expect(find.text('My Homework'), findsOneWidget);
    expect(find.text('Fractions practice'), findsOneWidget);
    expect(find.text('Complete questions 1–10 in your notebook.'), findsOneWidget);
    expect(find.text('Grade 7 • Section A'), findsOneWidget);
    expect(find.text('Due 15/12/2026'), findsOneWidget);
    expect(find.text('Published'), findsOneWidget);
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
}
