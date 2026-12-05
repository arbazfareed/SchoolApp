import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:school_system/presentation/screens/Admin/Dashboard/admin_dashboard_overview.dart';

class _FakeStatsSource implements AdminDashboardStatsSource {
  _FakeStatsSource(this.responses);

  final List<Future<AdminDashboardStats> Function()> responses;
  int calls = 0;

  @override
  Future<AdminDashboardStats> load() {
    return responses[calls++]();
  }
}

void main() {
  Widget buildSubject(AdminDashboardStatsSource source) {
    return MaterialApp(
      home: Scaffold(
        body: AdminDashboardOverview(source: source),
      ),
    );
  }

  testWidgets('shows loading state while overview counts are loading',
      (tester) async {
    final completer = Completer<AdminDashboardStats>();
    final source = _FakeStatsSource([() => completer.future]);

    await tester.pumpWidget(buildSubject(source));

    expect(find.byType(CircularProgressIndicator), findsNWidgets(2));
    expect(find.text('School overview'), findsOneWidget);

    completer.complete(const AdminDashboardStats(
      studentCount: 12,
      teacherCount: 3,
    ));
    await tester.pumpAndSettle();

    expect(find.text('12'), findsOneWidget);
    expect(find.text('3'), findsOneWidget);
  });

  testWidgets('shows successful zero counts as zero, not as an empty state',
      (tester) async {
    final source = _FakeStatsSource([
      () async => const AdminDashboardStats(
            studentCount: 0,
            teacherCount: 0,
          ),
    ]);

    await tester.pumpWidget(buildSubject(source));
    await tester.pumpAndSettle();

    expect(find.text('0'), findsNWidgets(2));
    expect(find.text('Students'), findsOneWidget);
    expect(find.text('Teachers'), findsOneWidget);
    expect(find.text('Overview data could not be loaded.'), findsNothing);
  });



  testWidgets('shows total, active and disabled teacher account counts',
      (tester) async {
    final source = _FakeStatsSource([
      () async => const AdminDashboardStats(
            studentCount: 12,
            teacherCount: 5,
            disabledTeacherCount: 2,
          ),
    ]);

    await tester.pumpWidget(buildSubject(source));
    await tester.pumpAndSettle();

    expect(find.text('5'), findsOneWidget);
    expect(find.text('3 active · 2 disabled'), findsOneWidget);
  });

  test('treats legacy teacher profiles without a disabled flag as active', () {
    const stats = AdminDashboardStats(studentCount: 8, teacherCount: 4);
    expect(stats.activeTeacherCount, 4);
    expect(stats.disabledTeacherCount, 0);
  });

  testWidgets('refresh reloads both school overview counts', (tester) async {
    final source = _FakeStatsSource([
      () async => const AdminDashboardStats(
            studentCount: 12,
            teacherCount: 3,
          ),
      () async => const AdminDashboardStats(
            studentCount: 18,
            teacherCount: 4,
          ),
    ]);

    await tester.pumpWidget(buildSubject(source));
    await tester.pumpAndSettle();

    expect(source.calls, 1);
    expect(find.text('12'), findsOneWidget);
    expect(find.text('3'), findsOneWidget);

    await tester.tap(find.byTooltip('Refresh school overview'));
    await tester.pumpAndSettle();

    expect(source.calls, 2);
    expect(find.text('18'), findsOneWidget);
    expect(find.text('4'), findsOneWidget);
    expect(find.text('12'), findsNothing);
    expect(find.text('3'), findsNothing);
  });

  testWidgets('shows read errors and retries the overview query',
      (tester) async {
    final source = _FakeStatsSource([
      () async => throw StateError('permission-denied'),
      () async => const AdminDashboardStats(
            studentCount: 25,
            teacherCount: 5,
          ),
    ]);

    await tester.pumpWidget(buildSubject(source));
    await tester.pumpAndSettle();

    expect(find.text('Overview data could not be loaded.'), findsOneWidget);
    expect(find.text('0'), findsNothing);

    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();

    expect(source.calls, 2);
    expect(find.text('25'), findsOneWidget);
    expect(find.text('5'), findsOneWidget);
    expect(find.text('Overview data could not be loaded.'), findsNothing);
  });

  testWidgets('dashboard refresh signal reloads school overview', (tester) async {
    final signal = ValueNotifier<int>(0);
    final source = _FakeStatsSource([
      () async => const AdminDashboardStats(studentCount: 10, teacherCount: 2),
      () async => const AdminDashboardStats(studentCount: 14, teacherCount: 4),
    ]);

    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: AdminDashboardOverview(source: source, refreshSignal: signal),
      ),
    ));
    await tester.pumpAndSettle();
    expect(source.calls, 1);

    signal.value++;
    await tester.pumpAndSettle();

    expect(source.calls, 2);
    expect(find.text('14'), findsOneWidget);
    expect(find.text('4'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
    signal.dispose();
  });

}
