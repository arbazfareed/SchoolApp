import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:school_system/data/models/class_schedule.dart';
import 'package:school_system/presentation/screens/Teacher/Timetable/teacher_timetable_screen.dart';

void main() {
  ClassSchedule schedule({int? day, String courseName = 'Mathematics'}) => ClassSchedule(
        id: 'period-1',
        dayOfWeek: day ?? DateTime.now().weekday,
        className: 'Grade 5',
        section: 'A',
        courseId: 'math',
        courseName: courseName,
        teacherId: 'teacher-1',
        startMinute: 540,
        endMinute: 580,
        room: 'Room 2',
      );

  testWidgets('shows assigned weekly periods with subject, class, room and time', (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: TeacherTimetableScreen(
        teacherId: 'teacher-1',
        schedules: Stream.value([schedule()]),
      ),
    ));
    await tester.pumpAndSettle();

    expect(find.text('My Weekly Timetable'), findsOneWidget);
    const dayNames = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];
    final today = dayNames[DateTime.now().weekday - 1];
    await tester.scrollUntilVisible(find.text(today), 400);
    await tester.pumpAndSettle();
    expect(find.text(today), findsOneWidget);
    expect(find.text('Mathematics'), findsOneWidget);
    expect(find.text('Grade 5 • Section A • Room 2'), findsOneWidget);
    expect(find.text('9:00 AM–9:40 AM'), findsOneWidget);
  });

  testWidgets('rebinds the timetable when the teacher stream changes', (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: TeacherTimetableScreen(
        teacherId: 'teacher-1',
        schedules: Stream.value([schedule(courseName: 'Mathematics')]),
      ),
    ));
    await tester.pumpAndSettle();

    final today = <String>['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'][DateTime.now().weekday - 1];
    await tester.scrollUntilVisible(find.text(today), 400);
    await tester.pumpAndSettle();
    expect(find.text('Mathematics'), findsOneWidget);

    await tester.pumpWidget(MaterialApp(
      home: TeacherTimetableScreen(
        teacherId: 'teacher-2',
        schedules: Stream.value([schedule(courseName: 'Science')]),
      ),
    ));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text(today), 400);
    await tester.pumpAndSettle();

    expect(find.text('Science'), findsOneWidget);
    expect(find.text('Mathematics'), findsNothing);
  });

  testWidgets('shows a clear empty state when no periods are assigned', (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: TeacherTimetableScreen(teacherId: 'teacher-1', schedules: Stream.value([])),
    ));
    await tester.pumpAndSettle();

    expect(find.text('No timetable periods assigned yet.'), findsOneWidget);
  });
}
