import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:school_system/data/models/class_schedule.dart';
import 'package:school_system/presentation/screens/Student/Timetable/student_timetable_screen.dart';

void main() {
  ClassSchedule schedule({int? day}) => ClassSchedule(
        id: 'period-1',
        dayOfWeek: day ?? DateTime.now().weekday,
        className: 'Grade 5',
        section: 'A',
        courseId: 'math',
        courseName: 'Mathematics',
        teacherId: 'teacher-1',
        startMinute: 540,
        endMinute: 580,
        room: 'Room 2',
      );

  testWidgets('shows the linked class timetable with subject, room and time', (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: StudentTimetableScreen(
        authUid: 'student-auth-uid',
        schedules: Stream.value([schedule()]),
      ),
    ));
    await tester.pumpAndSettle();
    expect(find.text('My Weekly Timetable'), findsOneWidget);
    const days = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];
    final today = days[DateTime.now().weekday - 1];
    await tester.scrollUntilVisible(find.text(today), 400);
    await tester.pumpAndSettle();
    expect(find.text(today), findsOneWidget);
    expect(find.text('Mathematics'), findsOneWidget);
    expect(find.text('Grade 5 • Section A • Room 2'), findsOneWidget);
    expect(find.text('9:00 AM–9:40 AM'), findsOneWidget);
  });

  testWidgets('shows a clear empty state when the class has no periods', (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: StudentTimetableScreen(
        authUid: 'student-auth-uid',
        schedules: Stream.value([]),
      ),
    ));
    await tester.pumpAndSettle();
    expect(find.text('No timetable periods found for your class yet.'), findsOneWidget);
  });

  testWidgets('shows a retryable error when the student link is missing', (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: StudentTimetableScreen(
        authUid: 'student-auth-uid',
        schedules: Stream.error(StateError('Student record is not linked.')),
      ),
    ));
    await tester.pumpAndSettle();
    expect(find.text('Unable to load your timetable.'), findsOneWidget);
    expect(find.text('Retry'), findsOneWidget);
  });

  testWidgets('refresh reconnects to the student timetable stream',
      (tester) async {
    final controllers = <StreamController<List<ClassSchedule>>>[];
    var watchCalls = 0;
    Stream<List<ClassSchedule>> watchSchedules() {
      watchCalls++;
      final controller = StreamController<List<ClassSchedule>>.broadcast();
      controllers.add(controller);
      return controller.stream;
    }

    addTearDown(() async {
      for (final controller in controllers) {
        await controller.close();
      }
    });

    await tester.pumpWidget(MaterialApp(
      home: StudentTimetableScreen(
        authUid: 'student-auth-uid',
        watchSchedules: watchSchedules,
      ),
    ));
    await tester.pump();
    expect(watchCalls, 1);

    controllers.first.add([schedule()]);
    await tester.pumpAndSettle();
    expect(find.text('My Weekly Timetable'), findsOneWidget);

    await tester.tap(find.byTooltip('Refresh timetable'));
    await tester.pump();
    expect(watchCalls, 2);

    controllers.last.add([]);
    await tester.pumpAndSettle();
    expect(find.text('No timetable periods found for your class yet.'),
        findsOneWidget);
  });

}
