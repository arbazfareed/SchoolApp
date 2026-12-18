import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:school_system/data/models/homework_assignment.dart';
import 'package:school_system/data/models/homework_submission.dart';
import 'package:school_system/presentation/screens/Teacher/Assignments/teacher_homework_screen.dart';

void main() {
  final assignmentControllers = <StreamController<List<Map<String, dynamic>>>>[];
  final homeworkControllers = <StreamController<List<HomeworkAssignment>>>[];
  final submissionControllers = <StreamController<List<HomeworkSubmission>>>[];

  StreamController<List<Map<String, dynamic>>> assignmentController() {
    final value = StreamController<List<Map<String, dynamic>>>.broadcast(sync: true);
    assignmentControllers.add(value);
    return value;
  }

  StreamController<List<HomeworkAssignment>> homeworkController() {
    final value = StreamController<List<HomeworkAssignment>>.broadcast(sync: true);
    homeworkControllers.add(value);
    return value;
  }

  StreamController<List<HomeworkSubmission>> submissionController() {
    final value = StreamController<List<HomeworkSubmission>>.broadcast(sync: true);
    submissionControllers.add(value);
    return value;
  }

  final assignedClass = {
    'courseId': 'course-math-7',
    'class': 'Grade 7',
    'section': 'A',
  };

  tearDown(() async {
    for (final controller in assignmentControllers) {
      await controller.close();
    }
    for (final controller in homeworkControllers) {
      await controller.close();
    }
    assignmentControllers.clear();
    homeworkControllers.clear();
    for (final controller in submissionControllers) {
      await controller.close();
    }
    submissionControllers.clear();
  });

  testWidgets('shows a helpful empty state when teacher has no active assignments',
      (tester) async {
    final assignments = assignmentController();
    final homework = homeworkController();

    await tester.pumpWidget(MaterialApp(
      home: TeacherHomeworkScreen(
        teacherId: 'teacher-1',
        assignmentStreamFactory: (_) => assignments.stream,
        homeworkStreamFactory: (_) => homework.stream,
      ),
    ));
    await tester.pump();
    assignments.add(const []);
    homework.add(const []);
    await tester.pump();

    expect(
      find.text('No active class assignments are available. Ask an administrator to assign a class first.'),
      findsOneWidget,
    );
    expect(find.text('Create homework'), findsNothing);
  });

  testWidgets('publishes homework against the selected active class assignment',
      (tester) async {
    final assignments = assignmentController();
    final homework = homeworkController();
    final saved = <Map<String, Object?>>[];

    await tester.pumpWidget(MaterialApp(
      home: TeacherHomeworkScreen(
        teacherId: 'teacher-1',
        assignmentStreamFactory: (_) => assignments.stream,
        homeworkStreamFactory: (_) => homework.stream,
        createHomework: ({
          required teacherId,
          required courseId,
          required className,
          required section,
          required title,
          required instructions,
          dueAt,
          isPublished = true,
        }) async {
          saved.add({
            'teacherId': teacherId,
            'courseId': courseId,
            'className': className,
            'section': section,
            'title': title,
            'instructions': instructions,
            'dueAt': dueAt,
            'isPublished': isPublished,
          });
          return 'homework-1';
        },
      ),
    ));
    await tester.pump();
    assignments.add([assignedClass]);
    await tester.pump();
    homework.add(const []);
    await tester.pump();

    expect(find.text('No homework published yet. Create the first task for one of your assigned classes.'), findsOneWidget);
    await tester.tap(find.text('Create homework'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));

    await tester.enterText(find.byType(TextFormField).at(0), 'Fractions worksheet');
    await tester.enterText(find.byType(TextFormField).at(1), 'Complete questions 1 to 10.');
    await tester.tap(find.text('Publish'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(saved, hasLength(1));
    expect(saved.single['teacherId'], 'teacher-1');
    expect(saved.single['courseId'], 'course-math-7');
    expect(saved.single['className'], 'Grade 7');
    expect(saved.single['section'], 'A');
    expect(saved.single['title'], 'Fractions worksheet');
    expect(saved.single['instructions'], 'Complete questions 1 to 10.');
    expect(saved.single['isPublished'], isTrue);
    expect(find.text('Homework published successfully.'), findsOneWidget);
  });

  testWidgets('saves a new homework item as a draft', (tester) async {
    final assignments = assignmentController();
    final homework = homeworkController();
    final saved = <bool>[];

    await tester.pumpWidget(MaterialApp(
      home: TeacherHomeworkScreen(
        teacherId: 'teacher-1',
        assignmentStreamFactory: (_) => assignments.stream,
        homeworkStreamFactory: (_) => homework.stream,
        createHomework: ({
          required teacherId,
          required courseId,
          required className,
          required section,
          required title,
          required instructions,
          dueAt,
          isPublished = true,
        }) async {
          saved.add(isPublished);
          return 'draft-1';
        },
      ),
    ));
    await tester.pump();
    assignments.add([assignedClass]);
    homework.add(const []);
    await tester.pump();

    await tester.tap(find.text('Create homework'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));
    await tester.enterText(find.byType(TextFormField).at(0), 'Reading task');
    await tester.enterText(find.byType(TextFormField).at(1), 'Read pages 10 to 15.');
    await tester.tap(find.text('Save draft'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(saved, [false]);
    expect(find.text('Draft saved successfully.'), findsOneWidget);
  });

  testWidgets('requires both a title and instructions before publishing',
      (tester) async {
    final assignments = assignmentController();
    final homework = homeworkController();
    var createCalls = 0;

    await tester.pumpWidget(MaterialApp(
      home: TeacherHomeworkScreen(
        teacherId: 'teacher-1',
        assignmentStreamFactory: (_) => assignments.stream,
        homeworkStreamFactory: (_) => homework.stream,
        createHomework: ({
          required teacherId,
          required courseId,
          required className,
          required section,
          required title,
          required instructions,
          dueAt,
          isPublished = true,
        }) async {
          createCalls++;
          return 'unused';
        },
      ),
    ));
    await tester.pump();
    assignments.add([assignedClass]);
    homework.add(const []);
    await tester.pump();

    await tester.tap(find.text('Create homework'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));
    await tester.tap(find.text('Publish'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Enter a homework title.'), findsOneWidget);
    expect(find.text('Enter the homework instructions.'), findsOneWidget);
    expect(createCalls, 0);
  });

  testWidgets('allows a teacher to move published homework back to drafts', (tester) async {
    final assignments = assignmentController();
    final homework = homeworkController();
    final now = DateTime(2026, 12, 9);
    final existing = HomeworkAssignment(
      id: 'homework-published',
      teacherId: 'teacher-1',
      courseId: 'course-math-7',
      className: 'Grade 7',
      section: 'A',
      title: 'Published task',
      instructions: 'Complete the worksheet.',
      isPublished: true,
      createdAt: now,
      updatedAt: now,
    );
    HomeworkAssignment? saved;

    await tester.pumpWidget(MaterialApp(
      home: TeacherHomeworkScreen(
        teacherId: 'teacher-1',
        assignmentStreamFactory: (_) => assignments.stream,
        homeworkStreamFactory: (_) => homework.stream,
        updateHomework: (value) async { saved = value; },
      ),
    ));
    await tester.pump();
    assignments.add([assignedClass]);
    await tester.pump();
    homework.add([existing]);
    await tester.pump();

    await tester.tap(find.byTooltip('Edit homework'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));
    await tester.tap(find.byType(SwitchListTile));
    await tester.pump();
    await tester.tap(find.text('Save changes'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(saved, isNotNull);
    expect(saved!.id, 'homework-published');
    expect(saved!.teacherId, 'teacher-1');
    expect(saved!.courseId, 'course-math-7');
    expect(saved!.className, 'Grade 7');
    expect(saved!.section, 'A');
    expect(saved!.isPublished, isFalse);
    expect(find.text('Homework moved to drafts.'), findsOneWidget);
  });

  testWidgets('edits an existing homework item without changing its assigned class', (tester) async {
    final assignments = assignmentController();
    final homework = homeworkController();
    final now = DateTime(2026, 12, 9);
    final existing = HomeworkAssignment(
      id: 'homework-1',
      teacherId: 'teacher-1',
      courseId: 'course-math-7',
      className: 'Grade 7',
      section: 'A',
      title: 'Old title',
      instructions: 'Old instructions',
      dueAt: null,
      isPublished: true,
      createdAt: now,
      updatedAt: now,
    );
    HomeworkAssignment? saved;

    await tester.pumpWidget(MaterialApp(
      home: TeacherHomeworkScreen(
        teacherId: 'teacher-1',
        assignmentStreamFactory: (_) => assignments.stream,
        homeworkStreamFactory: (_) => homework.stream,
        updateHomework: (value) async { saved = value; },
      ),
    ));
    await tester.pump();
    assignments.add([assignedClass]);
    await tester.pump();
    homework.add([existing]);
    await tester.pump();

    await tester.tap(find.byTooltip('Edit homework'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));

    await tester.enterText(find.byType(TextFormField).at(0), 'Updated title');
    await tester.enterText(find.byType(TextFormField).at(1), 'Updated instructions');
    await tester.tap(find.text('Save changes'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(saved, isNotNull);
    expect(saved!.id, 'homework-1');
    expect(saved!.teacherId, 'teacher-1');
    expect(saved!.courseId, 'course-math-7');
    expect(saved!.className, 'Grade 7');
    expect(saved!.section, 'A');
    expect(saved!.title, 'Updated title');
    expect(saved!.instructions, 'Updated instructions');
    expect(saved!.isPublished, isTrue);
    expect(find.text('Homework updated successfully.'), findsOneWidget);
  });

  testWidgets('teacher can open and read responses for their homework', (tester) async {
    final assignments = assignmentController();
    final homework = homeworkController();
    final submissions = submissionController();
    final now = DateTime(2026, 12, 17, 9);
    final item = HomeworkAssignment(
      id: 'homework-1',
      teacherId: 'teacher-1',
      courseId: 'course-math-7',
      className: 'Grade 7',
      section: 'A',
      title: 'Fractions worksheet',
      instructions: 'Complete the questions.',
      isPublished: true,
      createdAt: now,
      updatedAt: now,
    );
    final requested = <String, String>{};

    await tester.pumpWidget(MaterialApp(
      home: TeacherHomeworkScreen(
        teacherId: 'teacher-1',
        assignmentStreamFactory: (_) => assignments.stream,
        homeworkStreamFactory: (_) => homework.stream,
        submissionStreamFactory: ({required teacherId, required homeworkId}) {
          requested['teacherId'] = teacherId;
          requested['homeworkId'] = homeworkId;
          return submissions.stream;
        },
      ),
    ));
    await tester.pump();
    assignments.add([assignedClass]);
    await tester.pump();
    homework.add([item]);
    await tester.pump();

    await tester.tap(find.byTooltip('View submissions'));
    await tester.pump();
    expect(requested, {'teacherId': 'teacher-1', 'homeworkId': 'homework-1'});
    expect(find.text('Submissions • Fractions worksheet'), findsOneWidget);

    submissions.add([
      HomeworkSubmission(
        id: 'homework-1_student-7',
        homeworkId: 'homework-1',
        studentId: 'student-7',
        authUid: 'student-auth-7',
        className: 'Grade 7',
        section: 'A',
        courseId: 'course-math-7',
        response: 'The answer is three quarters.',
        submittedAt: now,
        updatedAt: now,
      ),
    ]);
    await tester.pump();

    expect(find.text('Student record: student-7'), findsOneWidget);
    expect(find.text('The answer is three quarters.'), findsOneWidget);
    expect(find.text('Submitted 17/12/2026'), findsOneWidget);
  });

}
