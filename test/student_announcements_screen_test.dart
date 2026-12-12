import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:school_system/data/models/announcement_model.dart';
import 'package:school_system/presentation/screens/Student/Announcements/student_announcements_screen.dart';

AnnouncementModel announcement({
  String title = 'School closed tomorrow',
  bool urgent = true,
}) {
  return AnnouncementModel(
    id: 'notice-1',
    title: title,
    message: 'The school will remain closed tomorrow.',
    audience: 'students',
    isUrgent: urgent,
    authorId: 'admin-1',
    authorName: 'School Administration',
    createdAt: DateTime(2026, 12, 12),
  );
}

void main() {
  testWidgets('shows student announcement details and urgent status',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: StudentAnnouncementsScreen(
          loadAnnouncements: () async => [announcement()],
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('School Announcements'), findsOneWidget);
    expect(find.text('School closed tomorrow'), findsOneWidget);
    expect(find.text('The school will remain closed tomorrow.'), findsOneWidget);
    expect(find.text('URGENT'), findsOneWidget);
    expect(find.text('Posted by School Administration'), findsOneWidget);
  });

  testWidgets('shows a truthful empty state when there are no announcements',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: StudentAnnouncementsScreen(
          loadAnnouncements: () async => <AnnouncementModel>[],
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('No announcements yet'), findsOneWidget);
    expect(find.textContaining('will appear here'), findsOneWidget);
  });

  testWidgets('shows an error and retries a failed announcement load',
      (tester) async {
    var attempts = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: StudentAnnouncementsScreen(
          loadAnnouncements: () async {
            attempts++;
            if (attempts == 1) throw StateError('network unavailable');
            return [announcement(urgent: false)];
          },
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Announcements could not be loaded'), findsOneWidget);
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();

    expect(attempts, 2);
    expect(find.text('School closed tomorrow'), findsOneWidget);
    expect(find.text('URGENT'), findsNothing);
  });
}
