import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:school_system/data/repositories/marks_repository.dart';
import 'package:school_system/presentation/screens/Teacher/Dashboard/Widget/teacher_bottom_navigation.dart';
import 'package:school_system/presentation/viewmodels/auth_viewmodel.dart';
import 'package:school_system/routes/app_routes.dart';

typedef TeacherAssignmentsStreamFactory = Stream<List<Map<String, dynamic>>> Function(String teacherId);

class TeacherAssignmentsScreen extends StatefulWidget {
  const TeacherAssignmentsScreen({super.key, this.teacherId, this.assessmentsStreamFactory});
  final String? teacherId;
  final TeacherAssignmentsStreamFactory? assessmentsStreamFactory;

  @override
  State<TeacherAssignmentsScreen> createState() => _TeacherAssignmentsScreenState();
}

class _TeacherAssignmentsScreenState extends State<TeacherAssignmentsScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  String? _teacherId;
  Stream<List<Map<String, dynamic>>>? _assessmentsStream;
  int _streamRevision = 0;

  String? _resolveTeacherId() => widget.teacherId ??
      Provider.of<AuthViewModel>(context, listen: false).userData?.uid;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final nextTeacherId = _resolveTeacherId();
    if (nextTeacherId != _teacherId) _bindAssessmentsStream(nextTeacherId);
  }

  @override
  void didUpdateWidget(covariant TeacherAssignmentsScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.teacherId != widget.teacherId ||
        oldWidget.assessmentsStreamFactory != widget.assessmentsStreamFactory) {
      _bindAssessmentsStream(_resolveTeacherId());
    }
  }

  void _bindAssessmentsStream([String? teacherId]) {
    _streamRevision++;
    _teacherId = teacherId?.trim();
    if (_teacherId == null || _teacherId!.isEmpty) {
      _assessmentsStream = null;
      return;
    }
    final factory = widget.assessmentsStreamFactory;
    _assessmentsStream = factory != null
        ? factory(_teacherId!)
        : MarksRepository().watchRecentTeacherAssessments(_teacherId!, assessmentLimit: 50);
  }

  void _retry() => setState(() => _bindAssessmentsStream(_teacherId));

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _onBottomNavTap(int index) {
    switch (index) {
      case 0:
        Navigator.pushNamedAndRemoveUntil(context, AppRoutes.teacherDashboard, (route) => false);
        break;
      case 1:
        Navigator.pushReplacementNamed(context, AppRoutes.teacherClasses);
        break;
      case 2:
        break;
      case 3:
        Navigator.pushReplacementNamed(context, AppRoutes.teacherAnnouncements);
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('My Assessments'),
        centerTitle: true,
        actions: [
          IconButton(
            tooltip: 'Homework',
            icon: const Icon(Icons.menu_book_outlined),
            onPressed: () => Navigator.pushNamed(context, AppRoutes.teacherHomework),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
            child: TextField(
              controller: _searchController,
              onChanged: (value) => setState(() => _searchQuery = value.trim().toLowerCase()),
              decoration: InputDecoration(
                hintText: 'Search assessment, class or subject',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _searchQuery.isEmpty
                    ? null
                    : IconButton(
                        onPressed: () {
                          _searchController.clear();
                          setState(() => _searchQuery = '');
                        },
                        icon: const Icon(Icons.clear),
                      ),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ),
          Expanded(
            child: _assessmentsStream == null
                ? const Center(child: Text('Teacher account information is not available.'))
                : StreamBuilder<List<Map<String, dynamic>>>(
                    key: ValueKey(_streamRevision),
                    stream: _assessmentsStream,
                    builder: (context, snapshot) {
                      if (snapshot.hasError) {
                        return _messageState(
                          context,
                          'Could not load your assessments.',
                          action: TextButton.icon(
                            onPressed: _retry,
                            icon: const Icon(Icons.refresh),
                            label: const Text('Retry'),
                          ),
                        );
                      }
                      if (snapshot.connectionState == ConnectionState.waiting && !snapshot.hasData) {
                        return const Center(child: CircularProgressIndicator());
                      }
                      final assessments = (snapshot.data ?? const []).where((assessment) {
                        final searchable = [
                          assessment['title'], assessment['type'],
                          assessment['class'], assessment['section'],
                        ].join(' ').toLowerCase();
                        return searchable.contains(_searchQuery);
                      }).toList(growable: false);
                      if (assessments.isEmpty) {
                        return _messageState(
                          context,
                          _searchQuery.isEmpty
                              ? 'No assessments have been recorded for your active classes yet.'
                              : 'No assessments match your search.',
                        );
                      }
                      return ListView.separated(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                        itemCount: assessments.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 10),
                        itemBuilder: (context, index) => _assessmentCard(theme, assessments[index]),
                      );
                    },
                  ),
          ),
        ],
      ),
      bottomNavigationBar: TeacherBottomNavigation(selectedIndex: 2, onTap: _onBottomNavTap),
    );
  }

  Widget _assessmentCard(ThemeData theme, Map<String, dynamic> assessment) {
    final createdAt = assessment['createdAt'] as DateTime;
    final className = assessment['class'] as String;
    final section = assessment['section'] as String;
    final type = assessment['type'] as String;
    final count = assessment['studentRecordCount'] as int;
    return Card(
      margin: EdgeInsets.zero,
      child: ListTile(
        contentPadding: const EdgeInsets.all(16),
        leading: CircleAvatar(
          backgroundColor: theme.colorScheme.primaryContainer,
          child: Icon(Icons.assignment_outlined, color: theme.colorScheme.onPrimaryContainer),
        ),
        title: Text((assessment['title'] as String).trim(),
            style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Text('$type • $className $section\n$count student record(s) • Added ${_formatDate(createdAt)}'),
        ),
        isThreeLine: true,
      ),
    );
  }

  Widget _messageState(BuildContext context, String message, {Widget? action}) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [Text(message, textAlign: TextAlign.center), if (action != null) action],
        ),
      ),
    );
  }

  String _formatDate(DateTime value) {
    final local = value.toLocal();
    return '${local.day.toString().padLeft(2, '0')}/'
        '${local.month.toString().padLeft(2, '0')}/${local.year}';
  }
}
