import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:school_system/presentation/screens/Student/Dashboard/Widget/student_home_tab.dart';

void main() {
  testWidgets('shows only real student feature links, not fabricated dashboard metrics',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: StudentDashboardFeatureLinks(
            onAttendanceTap: () {},
            onMarksTap: () {},
            onTimetableTap: () {},
            onHomeworkTap: () {},
            onAnnouncementsTap: () {},
          ),
        ),
      ),
    );

    expect(find.text('My Attendance'), findsOneWidget);
    expect(find.text('Marks & Performance'), findsOneWidget);
    expect(find.text('My Weekly Timetable'), findsOneWidget);
    expect(find.text('My Homework'), findsOneWidget);
    expect(find.text('School Announcements'), findsOneWidget);

    expect(find.text('95%'), findsNothing);
    expect(find.text('A-'), findsNothing);
    expect(find.text('8/10'), findsNothing);
    expect(find.text('Upcoming Tests'), findsNothing);
    expect(find.text('Recent Activities'), findsNothing);
    expect(find.text('Upcoming Events'), findsNothing);
    expect(find.text('Math Quiz Completed'), findsNothing);
    expect(find.text('Physics Test'), findsNothing);
  });

  testWidgets('routes each student feature tile to its supplied action',
      (tester) async {
    var attendanceTaps = 0;
    var marksTaps = 0;
    var timetableTaps = 0;
    var homeworkTaps = 0;
    var announcementsTaps = 0;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: StudentDashboardFeatureLinks(
            onAttendanceTap: () => attendanceTaps++,
            onMarksTap: () => marksTaps++,
            onTimetableTap: () => timetableTaps++,
            onHomeworkTap: () => homeworkTaps++,
            onAnnouncementsTap: () => announcementsTaps++,
          ),
        ),
      ),
    );

    await tester.tap(find.text('My Attendance'));
    await tester.tap(find.text('Marks & Performance'));
    await tester.tap(find.text('My Weekly Timetable'));
    await tester.tap(find.text('My Homework'));
    await tester.tap(find.text('School Announcements'));

    expect(attendanceTaps, 1);
    expect(marksTaps, 1);
    expect(timetableTaps, 1);
    expect(homeworkTaps, 1);
    expect(announcementsTaps, 1);
  });
}
