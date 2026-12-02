import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:school_system/presentation/widgets/Admin/Common/admin_bottom_nav.dart';
import 'package:school_system/routes/app_routes.dart';

void main() {
  testWidgets('admin bottom navigation stays visible and Back restores prior tab',
      (tester) async {
    final routes = <String>[
      AppRoutes.adminDashboard,
      AppRoutes.manageStudents,
      AppRoutes.assignTeacher,
      AppRoutes.manageClasses,
      AppRoutes.reports,
    ];

    await tester.pumpWidget(MaterialApp(
      initialRoute: AppRoutes.manageStudents,
      onGenerateRoute: (settings) {
        final route = settings.name!;
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (_) => Scaffold(
            body: Center(child: Text('Screen: $route')),
            bottomNavigationBar: AdminBottomNav(currentRoute: route),
          ),
        );
      },
    ));
    await tester.pumpAndSettle();

    expect(find.text('Screen: ${AppRoutes.manageStudents}'), findsOneWidget);
    expect(find.text('Home'), findsOneWidget);
    expect(find.text('Classes'), findsOneWidget);

    await tester.tap(find.text('Classes'));
    await tester.pumpAndSettle();

    expect(find.text('Screen: ${AppRoutes.manageClasses}'), findsOneWidget);
    expect(find.text('Home'), findsOneWidget);
    expect(find.text('Students'), findsOneWidget);
    expect(find.text('Classes'), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();

    expect(find.text('Screen: ${AppRoutes.manageStudents}'), findsOneWidget);
    expect(find.text('Students'), findsOneWidget);
  });

  testWidgets('each admin tab destination is registered by the test navigator',
      (tester) async {
    final routes = <String>[
      AppRoutes.adminDashboard,
      AppRoutes.manageStudents,
      AppRoutes.assignTeacher,
      AppRoutes.manageClasses,
      AppRoutes.reports,
    ];

    for (final route in routes) {
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: Center(child: Text('Screen: $route')),
          bottomNavigationBar: AdminBottomNav(currentRoute: route),
        ),
      ));
      await tester.pumpAndSettle();
      expect(find.text('Screen: $route'), findsOneWidget);
      expect(find.text('Home'), findsOneWidget);
      expect(find.text('Students'), findsOneWidget);
      expect(find.text('Teachers'), findsOneWidget);
      expect(find.text('Classes'), findsOneWidget);
      expect(find.text('Reports'), findsOneWidget);
    }
  });
}
