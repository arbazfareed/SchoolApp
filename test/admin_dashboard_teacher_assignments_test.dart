import 'dart:async';

import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:school_system/presentation/screens/Admin/Dashboard/admin_dashboard_teacher_assignments.dart';

class _FakeTeacherAssignmentsSource
    implements AdminDashboardTeacherAssignmentsSource {
  _FakeTeacherAssignmentsSource(this.responses);

  final List<Future<Map<String, int>> Function()> responses;
  int watchCalls = 0;
  int loadCalls = 0;

  @override
  Stream<Map<String, List<String>>> watchClasses() {
    watchCalls++;
    return Stream.value({
      'Grade 1': ['A', 'B'],
      'Grade 2': ['A'],
    });
  }

  @override
  Future<Map<String, int>> loadAssignedTeacherCounts(
    Map<String, List<String>> classes,
  ) {
    return responses[loadCalls++]();
  }
}

void main() {
  Widget buildSubject(
    AdminDashboardTeacherAssignmentsSource source, {
    ValueListenable<int>? refreshSignal,
  }) {
    return MaterialApp(
      home: Scaffold(
        body: SingleChildScrollView(
          child: AdminDashboardTeacherAssignments(
            source: source,
            refreshSignal: refreshSignal,
          ),
        ),
      ),
    );
  }

  testWidgets('shows distinct class counts and flags unassigned classes',
      (tester) async {
    final source = _FakeTeacherAssignmentsSource([
      () async => {'Grade 1': 2, 'Grade 2': 0},
    ]);

    await tester.pumpWidget(buildSubject(source));
    await tester.pumpAndSettle();

    expect(find.text('Teachers by class'), findsOneWidget);
    expect(find.text('Grade 1'), findsOneWidget);
    expect(find.text('2 assigned teacher(s)'), findsOneWidget);
    expect(find.text('Grade 2'), findsOneWidget);
    expect(find.text('No active teacher assignments'), findsOneWidget);
    expect(find.text('No assigned teachers: Grade 2'), findsOneWidget);
  });

  testWidgets('shows empty active class registry', (tester) async {
    final source = _FakeTeacherAssignmentsSource([
      () async => <String, int>{},
    ]);
    // Replace the fake's stream with a valid empty registry.
    final emptySource = _EmptyClassesSource(source);

    await tester.pumpWidget(buildSubject(emptySource));
    await tester.pumpAndSettle();

    expect(find.text('No active classes are configured.'), findsOneWidget);
    expect(source.loadCalls, 0);
  });

  testWidgets('refresh reloads the class registry and assignment counts',
      (tester) async {
    final source = _FakeTeacherAssignmentsSource([
      () async => {'Grade 1': 1, 'Grade 2': 0},
      () async => {'Grade 1': 3, 'Grade 2': 1},
    ]);

    await tester.pumpWidget(buildSubject(source));
    await tester.pumpAndSettle();
    expect(source.loadCalls, 1);

    await tester.tap(find.byTooltip('Refresh teacher assignments'));
    await tester.pumpAndSettle();

    expect(source.watchCalls, 2);
    expect(source.loadCalls, 2);
    expect(find.text('3 assigned teacher(s)'), findsOneWidget);
    expect(find.text('No assigned teachers: Grade 2'), findsNothing);
  });

  testWidgets('assignment read error can be retried', (tester) async {
    final source = _FakeTeacherAssignmentsSource([
      () async => throw StateError('permission-denied'),
      () async => {'Grade 1': 1, 'Grade 2': 1},
    ]);

    await tester.pumpWidget(buildSubject(source));
    await tester.pumpAndSettle();

    expect(
      find.text('Teacher assignments could not be loaded.'),
      findsOneWidget,
    );
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();

    expect(source.loadCalls, 2);
    expect(find.text('1 assigned teacher(s)'), findsNWidgets(2));
  });

  testWidgets('dashboard refresh signal reloads teacher assignments',
      (tester) async {
    final signal = ValueNotifier<int>(0);
    final source = _FakeTeacherAssignmentsSource([
      () async => {'Grade 1': 1, 'Grade 2': 0},
      () async => {'Grade 1': 2, 'Grade 2': 0},
    ]);

    await tester.pumpWidget(buildSubject(source, refreshSignal: signal));
    await tester.pumpAndSettle();
    signal.value++;
    await tester.pumpAndSettle();

    expect(source.loadCalls, 2);
    expect(find.text('2 assigned teacher(s)'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
    signal.dispose();
  });
}

class _EmptyClassesSource implements AdminDashboardTeacherAssignmentsSource {
  _EmptyClassesSource(this.delegate);
  final _FakeTeacherAssignmentsSource delegate;

  @override
  Stream<Map<String, List<String>>> watchClasses() =>
      Stream.value(<String, List<String>>{});

  @override
  Future<Map<String, int>> loadAssignedTeacherCounts(
    Map<String, List<String>> classes,
  ) =>
      delegate.loadAssignedTeacherCounts(classes);
}
