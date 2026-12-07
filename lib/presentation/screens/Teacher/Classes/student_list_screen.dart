import 'package:flutter/material.dart';
import 'package:school_system/data/repositories/course_repository.dart';
import 'package:school_system/presentation/screens/Teacher/Classes/Widget/student_list_header.dart';
import 'package:school_system/presentation/screens/Teacher/Classes/Widget/student_search_bar.dart';
import 'package:school_system/presentation/screens/Teacher/Classes/Widget/students_list_section.dart';
import 'package:school_system/presentation/screens/Teacher/Classes/student_detail_screen.dart';
import 'package:school_system/presentation/screens/Teacher/Dashboard/Widget/teacher_bottom_navigation.dart';
import 'package:school_system/routes/app_routes.dart';

class StudentListScreen extends StatefulWidget {
  final Map<String, dynamic> classData;

  /// Optional stream seam for widget tests and controlled embedding.
  final Stream<List<Map<String, dynamic>>>? rosterStream;

  const StudentListScreen({
    super.key,
    required this.classData,
    this.rosterStream,
  });

  @override
  State<StudentListScreen> createState() => _StudentListScreenState();
}

class _StudentListScreenState extends State<StudentListScreen> {
  int _selectedIndex = 1;
  final _searchController = TextEditingController();
  String _query = '';
  late Stream<List<Map<String, dynamic>>> _rosterStream;
  int _rosterRevision = 0;

  @override
  void initState() {
    super.initState();
    _bindRosterStream();
    _searchController.addListener(_handleSearchChanged);
  }

  void _handleSearchChanged() {
    final nextQuery = _searchController.text.trim().toLowerCase();
    if (nextQuery != _query) setState(() => _query = nextQuery);
  }

  String _rosterIdentity(Map<String, dynamic> data) =>
      '${data['courseId'] ?? ''}|'
      '${data['class'] ?? data['className'] ?? ''}|'
      '${data['section'] ?? ''}';

  void _bindRosterStream() {
    _rosterRevision++;
    if (widget.rosterStream != null) {
      _rosterStream = widget.rosterStream!;
      return;
    }

    final courseId = (widget.classData['courseId'] ?? '').toString();
    final className =
        (widget.classData['class'] ?? widget.classData['className'] ?? '')
            .toString();
    final section = (widget.classData['section'] ?? '').toString();
    if (courseId.isEmpty || className.isEmpty || section.isEmpty) {
      _rosterStream = Stream.error(
        StateError('Course, class and section details are required.'),
      );
      return;
    }
    _rosterStream = CourseRepository().watchAssignedRoster(
      courseId: courseId,
      className: className,
      section: section,
    );
  }

  @override
  void didUpdateWidget(covariant StudentListScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.rosterStream != widget.rosterStream ||
        _rosterIdentity(oldWidget.classData) !=
            _rosterIdentity(widget.classData)) {
      _bindRosterStream();
    }
  }

  void _retryRoster() {
    setState(_bindRosterStream);
  }

  @override
  void dispose() {
    _searchController.removeListener(_handleSearchChanged);
    _searchController.dispose();
    super.dispose();
  }

  void _onBottomNavTap(int index) {
    setState(() => _selectedIndex = index);
    switch (index) {
      case 0:
        Navigator.pushNamedAndRemoveUntil(
            context, AppRoutes.teacherDashboard, (_) => false);
        break;
      case 1:
        Navigator.pushNamed(context, AppRoutes.teacherClasses);
        break;
      case 2:
        Navigator.pushNamed(context, AppRoutes.teacherAssignments);
        break;
      case 3:
        Navigator.pushNamed(context, AppRoutes.teacherAnnouncements);
        break;
    }
  }

  Map<String, dynamic> _detailData(Map<String, dynamic> enrollment) => {
        'id': enrollment['studentId'] ?? enrollment['id'],
        'name': enrollment['studentName'] ?? 'Student',
        'rollNo': enrollment['rollNumber'] ?? '—',
      };

  @override
  Widget build(BuildContext context) {
    final classData = widget.classData;
    final courseId = (classData['courseId'] ?? '').toString();
    final className =
        (classData['class'] ?? classData['className'] ?? '').toString();
    final section = (classData['section'] ?? '').toString();
    final theme = Theme.of(context);

    if (courseId.isEmpty || className.isEmpty || section.isEmpty) {
      return const Scaffold(
        body: Center(child: Text('Missing course, class or section details.')),
      );
    }

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      body: Column(
        children: [
          StudentListHeader(
            classData: classData,
            onBackPressed: () => Navigator.pop(context),
            isLoading: false,
          ),
          StudentSearchBar(controller: _searchController, isLoading: false),
          Expanded(
            child: StreamBuilder<List<Map<String, dynamic>>>(
              key: ValueKey(_rosterRevision),
              stream: _rosterStream,
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.error_outline, size: 40),
                          const SizedBox(height: 12),
                          const Text(
                            'Roster could not be loaded. Please verify assignment and enrollment access.',
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 12),
                          OutlinedButton.icon(
                            onPressed: _retryRoster,
                            icon: const Icon(Icons.refresh),
                            label: const Text('Retry'),
                          ),
                        ],
                      ),
                    ),
                  );
                }
                if (snapshot.connectionState == ConnectionState.waiting &&
                    !snapshot.hasData) {
                  return StudentsListSection(
                    students: const [],
                    onStudentTap: (_) {},
                    isLoading: true,
                  );
                }

                final entries = (snapshot.data ?? []).where((entry) {
                  final name =
                      (entry['studentName'] ?? '').toString().toLowerCase();
                  final roll =
                      (entry['rollNumber'] ?? '').toString().toLowerCase();
                  return name.contains(_query) || roll.contains(_query);
                }).toList();
                final students = entries.map(_detailData).toList();

                return StudentsListSection(
                  students: students,
                  onStudentTap: (student) => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => StudentDetailScreen(
                        studentData: student,
                        classData: classData,
                      ),
                    ),
                  ),
                  isLoading: false,
                );
              },
            ),
          ),
        ],
      ),
      bottomNavigationBar: TeacherBottomNavigation(
        selectedIndex: _selectedIndex,
        onTap: _onBottomNavTap,
      ),
    );
  }
}
