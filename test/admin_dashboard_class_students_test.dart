import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:school_system/presentation/screens/Admin/Dashboard/admin_dashboard_class_students.dart';

class _FakeClassStudentsSource implements AdminDashboardClassStudentsSource {
  _FakeClassStudentsSource(this.classResponses, this.counts, {this.outsideCount = 0});

  final List<Stream<Map<String, List<String>>>> classResponses;
  final Map<String, AdminDashboardClassStudentCounts> counts;
  final int outsideCount;
  int outsideCountCalls = 0;
  int watchCalls = 0;
  int countCalls = 0;

  @override
  Stream<Map<String, List<String>>> watchClasses() =>
      classResponses[watchCalls++];

  @override
  Future<int> loadOutsideActiveClassCount(
    Map<String, AdminDashboardClassStudentCounts> counts,
  ) async {
    outsideCountCalls++;
    return outsideCount;
  }

  @override
  Future<Map<String, AdminDashboardClassStudentCounts>> loadCounts(
    Map<String, List<String>> classes,
  ) async {
    countCalls++;
    return counts;
  }
}

void main() {
  const counts = {
    'Class 1': AdminDashboardClassStudentCounts(
      total: 8,
      sectionCounts: {'A': 5, 'B': 3},
    ),
    'Nursery': AdminDashboardClassStudentCounts(
      total: 2,
      sectionCounts: {'Blue': 2},
    ),
  };

  testWidgets('shows active classes with total and section student counts',
      (tester) async {
    final source = _FakeClassStudentsSource(
      [Stream.value({'Class 1': ['A', 'B'], 'Nursery': ['Blue']})],
      counts,
      outsideCount: 3,
    );

    await tester.pumpWidget(MaterialApp(
      home: Scaffold(body: AdminDashboardClassStudents(source: source)),
    ));
    await tester.pumpAndSettle();

    expect(find.text('Students by class'), findsOneWidget);
    expect(find.text('Nursery'), findsOneWidget);
    expect(find.text('Class 1'), findsOneWidget);
    expect(find.text('2'), findsOneWidget);
    expect(find.text('8'), findsOneWidget);
    expect(find.text('A: 5'), findsOneWidget);
    expect(find.text('B: 3'), findsOneWidget);
    expect(find.text('Students outside active class registry'), findsOneWidget);
    expect(find.text('3'), findsOneWidget);
    expect(source.countCalls, 1);
    expect(source.outsideCountCalls, 1);
  });

  testWidgets('refresh reloads class and outside-registry student counts',
      (tester) async {
    final source = _FakeClassStudentsSource(
      [
        Stream.value({'Class 1': ['A', 'B']}),
        Stream.value({'Class 1': ['A', 'B']}),
      ],
      counts,
      outsideCount: 3,
    );

    await tester.pumpWidget(MaterialApp(
      home: Scaffold(body: AdminDashboardClassStudents(source: source)),
    ));
    await tester.pumpAndSettle();

    expect(source.countCalls, 1);
    expect(source.outsideCountCalls, 1);
    await tester.tap(find.byTooltip('Refresh student counts'));
    await tester.pumpAndSettle();

    expect(source.watchCalls, 2);
    expect(source.countCalls, 2);
    expect(source.outsideCountCalls, 2);
    expect(find.text('Students outside active class registry'), findsOneWidget);
  });

  testWidgets('shows empty state when no active classes exist',
      (tester) async {
    final source = _FakeClassStudentsSource(
      [Stream.value(<String, List<String>>{})],
      const {},
      outsideCount: 6,
    );

    await tester.pumpWidget(MaterialApp(
      home: Scaffold(body: AdminDashboardClassStudents(source: source)),
    ));
    await tester.pumpAndSettle();

    expect(find.text('No active classes are configured yet.'), findsOneWidget);
    expect(find.text('Students outside active class registry'), findsOneWidget);
    expect(find.text('6'), findsOneWidget);
    expect(source.countCalls, 1);
    expect(source.outsideCountCalls, 1);
  });

  testWidgets('shows read failures and retries class registry loading',
      (tester) async {
    final source = _FakeClassStudentsSource(
      [
        Stream<Map<String, List<String>>>.error(StateError('permission-denied')),
        Stream.value({'Class 2': ['A']}),
      ],
      const {
        'Class 2': AdminDashboardClassStudentCounts(
          total: 4,
          sectionCounts: {'A': 4},
        ),
      },
    );

    await tester.pumpWidget(MaterialApp(
      home: Scaffold(body: AdminDashboardClassStudents(source: source)),
    ));
    await tester.pumpAndSettle();

    expect(find.text('Class information could not be loaded.'), findsOneWidget);
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();

    expect(find.text('Class 2'), findsOneWidget);
    expect(find.text('4'), findsOneWidget);
    expect(source.watchCalls, 2);
  });

  testWidgets('dashboard refresh signal reloads class student counts',
      (tester) async {
    final signal = ValueNotifier<int>(0);
    final source = _FakeClassStudentsSource(
      [
        Stream.value({'Class 1': ['A']}),
        Stream.value({'Class 1': ['A']}),
      ],
      counts,
      outsideCount: 3,
    );

    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: AdminDashboardClassStudents(
          source: source,
          refreshSignal: signal,
        ),
      ),
    ));
    await tester.pumpAndSettle();
    expect(source.watchCalls, 1);
    expect(source.countCalls, 1);
    expect(source.outsideCountCalls, 1);

    signal.value++;
    await tester.pumpAndSettle();

    expect(source.watchCalls, 2);
    expect(source.countCalls, 2);
    expect(source.outsideCountCalls, 2);
    await tester.pumpWidget(const SizedBox.shrink());
    signal.dispose();
  });

}
