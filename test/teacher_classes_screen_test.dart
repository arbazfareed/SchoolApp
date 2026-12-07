import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:school_system/config/theme.dart';
import 'package:school_system/presentation/screens/Teacher/Classes/Widget/classes_list_section.dart';

void main() {
  Widget app({
    required String searchQuery,
    required TeacherAssignmentsStreamFactory streamFactory,
  }) =>
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(
          body: ClassesListSection(
            teacherId: 'teacher-1',
            searchQuery: searchQuery,
            assignmentsStreamFactory: streamFactory,
          ),
        ),
      );

  testWidgets('search rebuilds do not recreate the assignments stream',
      (tester) async {
    var streamCreations = 0;
    var listens = 0;
    final assignments = StreamController<List<Map<String, dynamic>>>.broadcast(
      sync: true,
      onListen: () => listens++,
    );
    Stream<List<Map<String, dynamic>>> factory() {
      streamCreations++;
      return assignments.stream;
    }

    await tester.pumpWidget(app(searchQuery: '', streamFactory: factory));
    assignments.add([
      {
        'id': 'assignment-1',
        'courseId': 'math',
        'courseName': 'Mathematics',
        'class': 'Grade 6',
        'section': 'A',
      },
      {
        'id': 'assignment-2',
        'courseId': 'science',
        'courseName': 'Science',
        'class': 'Grade 7',
        'section': 'B',
      },
    ]);
    await tester.pump();

    expect(find.text('Class Grade 6 • Section A'), findsOneWidget);
    expect(find.text('Class Grade 7 • Section B'), findsOneWidget);
    expect(streamCreations, 1);
    expect(listens, 1);

    await tester.pumpWidget(app(
      searchQuery: 'science',
      streamFactory: factory,
    ));
    expect(find.text('Class Grade 7 • Section B'), findsOneWidget);
    expect(find.text('Class Grade 6 • Section A'), findsNothing);
    expect(streamCreations, 1);
    expect(listens, 1);

    assignments.add([
      {
        'id': 'assignment-3',
        'courseId': 'science',
        'courseName': 'Science',
        'class': 'Grade 8',
        'section': 'C',
      },
    ]);
    await tester.pump();
    expect(find.text('Class Grade 8 • Section C'), findsOneWidget);
    expect(streamCreations, 1);

    await assignments.close();
  });

  testWidgets('assignment stream failure can be retried', (tester) async {
    final first = StreamController<List<Map<String, dynamic>>>.broadcast(sync: true);
    final second = StreamController<List<Map<String, dynamic>>>.broadcast(sync: true);
    var streamCreations = 0;
    Stream<List<Map<String, dynamic>>> factory() {
      streamCreations++;
      return streamCreations == 1 ? first.stream : second.stream;
    }

    await tester.pumpWidget(app(searchQuery: '', streamFactory: factory));
    first.addError(StateError('temporary assignment failure'));
    await tester.pump();

    expect(
      find.text(
        'Could not load assigned classes. Please check your connection and try again.',
      ),
      findsOneWidget,
    );
    expect(find.text('Retry'), findsOneWidget);

    await tester.tap(find.text('Retry'));
    await tester.pump();
    expect(streamCreations, 2);

    second.add([
      {
        'id': 'assignment-4',
        'courseId': 'english',
        'courseName': 'English',
        'class': 'Grade 5',
        'section': 'A',
      },
    ]);
    await tester.pump();

    expect(find.text('Class Grade 5 • Section A'), findsOneWidget);
    expect(find.text('Retry'), findsNothing);

    await first.close();
    await second.close();
  });
}
