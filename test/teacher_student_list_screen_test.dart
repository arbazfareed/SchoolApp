import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:school_system/config/theme.dart';
import 'package:school_system/presentation/screens/Teacher/Classes/student_list_screen.dart';

void main() {
  const classData = <String, dynamic>{
    'courseId': 'math',
    'class': 'Grade 6',
    'section': 'A',
    'name': 'Grade 6 A',
  };

  Widget app(Stream<List<Map<String, dynamic>>> stream) => MaterialApp(
        theme: AppTheme.lightTheme,
        home: StudentListScreen(classData: classData, rosterStream: stream),
      );

  testWidgets('search rebuilds keep the current roster stream subscribed',
      (tester) async {
    final roster = StreamController<List<Map<String, dynamic>>>.broadcast();

    await tester.pumpWidget(app(roster.stream));
    roster.add([
      {
        'studentId': 'student-1',
        'studentName': 'Ayesha Khan',
        'rollNumber': '06',
      },
      {
        'studentId': 'student-2',
        'studentName': 'Bilal Ahmed',
        'rollNumber': '07',
      },
    ]);
    await tester.pump();
    expect(find.text('Ayesha Khan'), findsOneWidget);
    expect(find.text('Bilal Ahmed'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'Ayesha');
    await tester.pump();
    expect(find.text('Ayesha Khan'), findsOneWidget);
    expect(find.text('Bilal Ahmed'), findsNothing);

    roster.add([
      {
        'studentId': 'student-3',
        'studentName': 'Ayesha Noor',
        'rollNumber': '08',
      },
    ]);
    await tester.pump();
    expect(find.text('Ayesha Noor'), findsOneWidget);
    expect(find.text('Ayesha Khan'), findsNothing);

    await roster.close();
  });

  testWidgets('roster stream failure exposes retry and recovers',
      (tester) async {
    final roster = StreamController<List<Map<String, dynamic>>>.broadcast();

    await tester.pumpWidget(app(roster.stream));
    roster.addError(StateError('temporary roster failure'));
    await tester.pump();

    expect(
      find.text(
        'Roster could not be loaded. Please verify assignment and enrollment access.',
      ),
      findsOneWidget,
    );
    expect(find.text('Retry'), findsOneWidget);

    await tester.tap(find.text('Retry'));
    await tester.pump();
    roster.add([
      {
        'studentId': 'student-4',
        'studentName': 'Sara Malik',
        'rollNumber': '09',
      },
    ]);
    await tester.pump();

    expect(find.text('Sara Malik'), findsOneWidget);
    expect(find.text('Retry'), findsNothing);

    await roster.close();
  });
}
