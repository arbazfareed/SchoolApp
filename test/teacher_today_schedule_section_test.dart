import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:school_system/config/theme.dart';
import 'package:school_system/data/models/class_schedule.dart';
import 'package:school_system/presentation/screens/Teacher/Dashboard/Widget/teacher_today_schedule_section.dart';

void main() {
  final monday = DateTime(2026, 12, 7, 10, 15);

  ClassSchedule period({
    required String id,
    required int day,
    required int start,
    required int end,
    String name = 'Mathematics',
    String room = '',
  }) =>
      ClassSchedule(
        id: id,
        dayOfWeek: day,
        className: 'Grade 8',
        section: 'A',
        courseId: 'math',
        teacherId: 'teacher-1',
        startMinute: start,
        endMinute: end,
        courseName: name,
        room: room,
      );

  testWidgets("shows only today's teacher periods and their current status",
      (tester) async {
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.lightTheme,
      home: Scaffold(
        body: TeacherTodayScheduleSection(
          teacherId: 'teacher-1',
          now: () => monday,
          streamFactory: (_) => Stream.value([
            period(id: 'done', day: DateTime.monday, start: 9 * 60, end: 10 * 60),
            period(
              id: 'current',
              day: DateTime.monday,
              start: 10 * 60,
              end: 11 * 60,
              name: 'Science',
              room: 'Lab 2',
            ),
            period(id: 'next', day: DateTime.monday, start: 11 * 60, end: 12 * 60, name: 'English'),
            period(id: 'tomorrow', day: DateTime.tuesday, start: 9 * 60, end: 10 * 60, name: 'History'),
          ]),
        ),
      ),
    ));
    await tester.pumpAndSettle();

    expect(find.text("Today's Classes"), findsOneWidget);
    expect(find.text('Mathematics'), findsOneWidget);
    expect(find.text('Science'), findsOneWidget);
    expect(find.text('English'), findsOneWidget);
    expect(find.text('History'), findsNothing);
    expect(find.text('Completed'), findsOneWidget);
    expect(find.text('In progress'), findsOneWidget);
    expect(find.text('Next'), findsOneWidget);
    expect(find.textContaining('Room Lab 2'), findsOneWidget);
  });

  testWidgets('does not show a room label when no room is assigned',
      (tester) async {
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.lightTheme,
      home: Scaffold(
        body: TeacherTodayScheduleSection(
          teacherId: 'teacher-1',
          now: () => monday,
          streamFactory: (_) => Stream.value([
            period(id: 'period', day: DateTime.monday, start: 10 * 60, end: 11 * 60),
          ]),
        ),
      ),
    ));
    await tester.pumpAndSettle();

    expect(find.textContaining('Room'), findsNothing);
    expect(find.textContaining('Grade 8 • Section A • 10:00 AM–11:00 AM'),
        findsOneWidget);
  });

  testWidgets('shows a truthful empty state when no periods are scheduled today',
      (tester) async {
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.lightTheme,
      home: Scaffold(
        body: TeacherTodayScheduleSection(
          teacherId: 'teacher-1',
          now: () => monday,
          streamFactory: (_) => Stream.value([
            period(id: 'tomorrow', day: DateTime.tuesday, start: 9 * 60, end: 10 * 60),
          ]),
        ),
      ),
    ));
    await tester.pumpAndSettle();

    expect(find.text('No classes are scheduled for today.'), findsOneWidget);
  });

  testWidgets('updates period status automatically when the clock crosses a period boundary',
      (tester) async {
    var currentTime = monday;
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.lightTheme,
      home: Scaffold(
        body: TeacherTodayScheduleSection(
          teacherId: 'teacher-1',
          now: () => currentTime,
          streamFactory: (_) => Stream.value([
            period(id: 'current', day: DateTime.monday, start: 10 * 60, end: 11 * 60),
            period(id: 'next', day: DateTime.monday, start: 11 * 60, end: 12 * 60, name: 'English'),
          ]),
        ),
      ),
    ));
    await tester.pumpAndSettle();

    expect(find.text('In progress'), findsOneWidget);
    expect(find.text('Next'), findsOneWidget);

    currentTime = DateTime(2026, 12, 7, 11, 0);
    await tester.pump(const Duration(minutes: 1));

    expect(find.text('Completed'), findsOneWidget);
    expect(find.text('In progress'), findsOneWidget);
    expect(find.text('Next'), findsNothing);
  });

}
