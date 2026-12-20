import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:provider/provider.dart';
import 'package:school_system/main.dart' as school_app;
import 'package:school_system/presentation/screens/Admin/Dashboard/admin_dashboard.dart';
import 'package:school_system/presentation/screens/Teacher/Dashboard/teacher_dashboard_loading.dart';
import 'package:school_system/presentation/screens/Student/Dashboard/student_dashboard_loading.dart';
import 'package:school_system/presentation/screens/Auth/login_screen.dart';
import 'package:school_system/presentation/viewmodels/auth_viewmodel.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('Firebase emulator authenticates and routes all school roles', (tester) async {
    await school_app.main();
    await tester.pump();
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();

    expect(find.byType(LoginScreen), findsOneWidget);

    Future<void> verifyRole({
      required String email,
      required String role,
      required Type dashboardType,
    }) async {
      final loginContext = tester.element(find.byType(LoginScreen));
      final auth = Provider.of<AuthViewModel>(loginContext, listen: false);
      final signedIn = await auth.signIn(
        email: email,
        password: 'SchoolE2E!2026',
      );
      expect(signedIn, isTrue, reason: '$role should authenticate against the emulator');
      expect(auth.userRole, role);
      await tester.pumpAndSettle();
      expect(find.byType(dashboardType), findsOneWidget,
          reason: '$role should be routed to its own dashboard');

      final uid = FirebaseAuth.instance.currentUser!.uid;
      final persistedProfile = await FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .get();
      expect(persistedProfile.exists, isTrue);
      expect(persistedProfile.data()?['role'], role);

      // Exercise a permitted profile write and verify server persistence.
      final profileRef = FirebaseFirestore.instance.collection('users').doc(uid);
      await profileRef.update({'lastLoginAt': FieldValue.serverTimestamp()});
      final refreshedProfile = await profileRef.get();
      expect(refreshedProfile.data()?['lastLoginAt'], isA<Timestamp>());

      await auth.signOut();
      await tester.pumpAndSettle();
      expect(find.byType(LoginScreen), findsOneWidget,
          reason: '$role sign-out should return to login');
    }

    await verifyRole(
      email: 'e2e-admin@schoolapp.test',
      role: 'admin',
      dashboardType: AdminDashboard,
    );
    await verifyRole(
      email: 'e2e-teacher@schoolapp.test',
      role: 'teacher',
      dashboardType: TeacherDashboard,
    );
    await verifyRole(
      email: 'e2e-student@schoolapp.test',
      role: 'student',
      dashboardType: StudentDashboard,
    );

    final loginContext = tester.element(find.byType(LoginScreen));
    final auth = Provider.of<AuthViewModel>(loginContext, listen: false);
    final rejected = await auth.signIn(
      email: 'e2e-student@schoolapp.test',
      password: 'incorrect-password',
    );
    expect(rejected, isFalse, reason: 'Invalid credentials must not authenticate');
    expect(auth.isAuthenticated, isFalse);
    await tester.pumpAndSettle();
    expect(find.byType(LoginScreen), findsOneWidget);
  });
}
