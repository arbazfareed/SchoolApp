import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:school_system/data/models/user_data_model.dart';
import 'package:school_system/presentation/screens/Student/Profile/Widget/profile_header_widget.dart';
import 'package:school_system/presentation/screens/Student/Profile/Widget/profile_info_widget.dart';

void main() {
  final student = UserDataModel(
    uid: 'auth-student-1',
    fullName: 'Ayesha Khan',
    email: 'ayesha@example.com',
    role: 'student',
    createdAt: DateTime(2026, 1, 1),
  );

  testWidgets('profile shows verified account name and role without invented class',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ProfileInfoWidget(user: student),
        ),
      ),
    );

    expect(find.text('Ayesha Khan'), findsOneWidget);
    expect(find.text('STUDENT'), findsOneWidget);
    expect(find.text('Class 10'), findsNothing);
    expect(find.text('Section A'), findsNothing);
    expect(find.byIcon(Icons.camera_alt), findsNothing);
  });

  testWidgets('profile header hides notification control when unavailable',
      (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: ProfileHeaderWidget(
            title: 'Profile',
            showNotificationAction: false,
          ),
        ),
      ),
    );

    expect(find.text('Profile'), findsOneWidget);
    expect(find.byIcon(Icons.notifications_outlined), findsNothing);
  });
}
