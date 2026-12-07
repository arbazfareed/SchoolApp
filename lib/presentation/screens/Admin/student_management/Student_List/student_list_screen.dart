// lib/presentation/screens/Admin/student_management/student_list_screen.dart
import 'package:school_system/presentation/widgets/Admin/Common/admin_bottom_nav.dart';
import 'package:school_system/routes/app_routes.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:school_system/data/models/student_data_model.dart';
import 'package:school_system/presentation/viewmodels/student_viewmodel.dart';
import 'package:school_system/presentation/widgets/common/shimmer_loader.dart';
import 'package:school_system/presentation/widgets/common/error_display.dart';
import 'package:school_system/presentation/screens/Admin/student_management/admin_student_record_screen.dart';

class StudentListScreen extends StatefulWidget {
  final String? initialClassFilter;

  const StudentListScreen({super.key, this.initialClassFilter});

  @override
  State<StudentListScreen> createState() => _StudentListScreenState();
}

class _StudentListScreenState extends State<StudentListScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  String? _selectedClassFilter;
  String? _selectedSectionFilter;

  @override
  void initState() {
    super.initState();
    print("🏗️ StudentListScreen: Initializing");
    _selectedClassFilter = widget.initialClassFilter;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadStudents();
    });
  }

  Future<void> _loadStudents() async {
    final viewModel = Provider.of<StudentViewModel>(context, listen: false);
    await viewModel.loadStudents(
      studentClass: _selectedClassFilter,
      studentSection: _selectedSectionFilter,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.colorScheme.background,
      appBar: AppBar(
        backgroundColor: theme.colorScheme.surface,
        elevation: 1,
        title: Text(
          'Student List',
          style: TextStyle(
            color: theme.colorScheme.onBackground,
            fontWeight: FontWeight.bold,
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            onPressed: () => _navigateToAddStudent(),
            tooltip: 'Add Student',
          ),
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadStudents,
            tooltip: 'Refresh',
          ),
        ],
      ),
      body: Consumer<StudentViewModel>(
        builder: (context, viewModel, child) {
          return Column(
            children: [
              _buildSearchAndFilters(viewModel, theme),
              Expanded(child: _buildStudentList(viewModel, theme)),
            ],
          );
        },
      ),
      bottomNavigationBar: const AdminBottomNav(currentRoute: AppRoutes.manageStudents),
    );
  }

  Widget _buildSearchAndFilters(StudentViewModel viewModel, ThemeData theme) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          // Search Bar
          TextField(
            controller: _searchController,
            decoration: InputDecoration(
              hintText: 'Search by name, roll number, class...',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: _searchQuery.isNotEmpty
                  ? IconButton(
                icon: const Icon(Icons.clear),
                onPressed: () {
                  _searchController.clear();
                  setState(() {
                    _searchQuery = '';
                  });
                },
              )
                  : null,
              filled: true,
              fillColor: theme.colorScheme.background,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide.none,
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: theme.dividerColor.withOpacity(0.3)),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: theme.colorScheme.primary, width: 2),
              ),
            ),
            onChanged: (value) {
              setState(() {
                _searchQuery = value;
              });
            },
          ),
          const SizedBox(height: 12),

          // Filters
          Row(
            children: [
              Expanded(
                child: _buildFilterDropdown(
                  label: 'Class',
                  value: _selectedClassFilter,
                  options: [
                    'All Classes',
                    if (_selectedClassFilter != null &&
                        !viewModel.classOptions.contains(_selectedClassFilter))
                      _selectedClassFilter!,
                    ...viewModel.classOptions,
                  ],
                  onChanged: (value) {
                    setState(() {
                      _selectedClassFilter = value == 'All Classes' ? null : value;
                      _selectedSectionFilter = null;
                    });
                    _loadStudents();
                  },
                  theme: theme,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildFilterDropdown(
                  label: 'Section',
                  value: _selectedSectionFilter,
                  options: [
                    'All Sections',
                    ...viewModel.sectionsForClass(_selectedClassFilter),
                  ],
                  onChanged: (value) {
                    setState(() {
                      _selectedSectionFilter = value == 'All Sections' ? null : value;
                    });
                    _loadStudents();
                  },
                  theme: theme,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildFilterDropdown({
    required String label,
    required String? value,
    required List<String> options,
    required Function(String?) onChanged,
    required ThemeData theme,
  }) {
    return DropdownButtonFormField<String>(
      decoration: InputDecoration(
        labelText: label,
        filled: true,
        fillColor: theme.colorScheme.background,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: theme.dividerColor.withOpacity(0.3)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: theme.colorScheme.primary),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      ),
      value: value,
      items: options.map((option) => DropdownMenuItem(
        value: option,
        child: Text(option, style: const TextStyle(fontSize: 14)),
      )).toList(),
      onChanged: onChanged,
    );
  }

  Widget _buildStudentList(StudentViewModel viewModel, ThemeData theme) {
    if (viewModel.isLoading) {
      return _buildLoadingList();
    }

    if (viewModel.error != null && viewModel.students.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            ErrorDisplay(
              error: viewModel.error!,
              onDismiss: () => viewModel.clearMessages(),
            ),
            ElevatedButton(
              onPressed: _loadStudents,
              child: const Text('Retry'),
            ),
          ],
        ),
      );
    }

    final filteredStudents = _getFilteredStudents(viewModel.students);

    if (filteredStudents.isEmpty && !viewModel.hasMoreStudents) {
      return _buildEmptyState();
    }

    return RefreshIndicator(
      onRefresh: _loadStudents,
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        physics: const AlwaysScrollableScrollPhysics(),
        itemCount: filteredStudents.length + 1,
        itemBuilder: (context, index) {
          if (index < filteredStudents.length) {
            return _buildStudentCard(filteredStudents[index], theme);
          }
          return _buildPaginationFooter(viewModel, filteredStudents.isEmpty);
        },
      ),
    );
  }

  Widget _buildPaginationFooter(StudentViewModel viewModel, bool noMatches) {
    if (!viewModel.hasMoreStudents && !viewModel.isLoadingMore &&
        viewModel.loadMoreError == null) {
      return const SizedBox(height: 8);
    }
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: Column(
        children: [
          if (noMatches)
            const Padding(
              padding: EdgeInsets.only(bottom: 12),
              child: Text(
                'No matches in the loaded records. Load more to search additional students.',
                textAlign: TextAlign.center,
              ),
            ),
          if (viewModel.loadMoreError != null)
            Text(viewModel.loadMoreError!, textAlign: TextAlign.center),
          if (viewModel.isLoadingMore)
            const CircularProgressIndicator()
          else if (viewModel.hasMoreStudents)
            OutlinedButton.icon(
              onPressed: viewModel.loadMoreStudents,
              icon: const Icon(Icons.expand_more),
              label: const Text('Load more students'),
            )
          else
            const Text('All students loaded'),
        ],
      ),
    );
  }

  Widget _buildLoadingList() {
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: 6,
      itemBuilder: (context, index) {
        return Card(
          margin: const EdgeInsets.only(bottom: 12),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const ShimmerLoader(width: 50, height: 50, borderRadius: BorderRadius.all(Radius.circular(25))),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const ShimmerLoader(width: 150, height: 16),
                          const SizedBox(height: 8),
                          const ShimmerLoader(width: 100, height: 14),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              const ShimmerLoader(width: 60, height: 12),
                              const SizedBox(width: 20),
                              const ShimmerLoader(width: 40, height: 12),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.school_outlined,
            size: 64,
            color: Colors.grey[400],
          ),
          const SizedBox(height: 16),
          Text(
            'No Students Found',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Colors.grey[600],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            _searchQuery.isNotEmpty || _selectedClassFilter != null || _selectedSectionFilter != null
                ? 'Try adjusting your search or filters'
                : 'Add your first student to get started',
            style: TextStyle(color: Colors.grey[500]),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 24),
          ElevatedButton.icon(
            onPressed: _navigateToAddStudent,
            icon: const Icon(Icons.add),
            label: const Text('Add Student'),
          ),
        ],
      ),
    );
  }

  Widget _buildStudentCard(StudentDataModel student, ThemeData theme) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      elevation: 2,
      child: InkWell(
        onTap: () => _navigateToEditStudent(student.uid),
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  // Avatar
                  CircleAvatar(
                    radius: 25,
                    backgroundColor: theme.colorScheme.primary.withOpacity(0.1),
                    child: Text(
                      _getInitials(student.fullName),
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: theme.colorScheme.primary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),

                  // Student Info
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          student.fullName,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Roll No: ${student.rollNumber}',
                          style: TextStyle(
                            fontSize: 14,
                            color: Colors.grey[600],
                          ),
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            _buildInfoChip('${student.studentClass} - ${student.section}', Colors.blue),
                            const SizedBox(width: 8),
                            _buildInfoChip('${student.attendancePercent.toInt()}%',
                                student.attendancePercent >= 75 ? Colors.green : Colors.orange),
                          ],
                        ),
                      ],
                    ),
                  ),

                  // Actions
                  PopupMenuButton<String>(
                    onSelected: (value) {
                      switch (value) {
                        case 'edit':
                          _navigateToEditStudent(student.uid);
                          break;
                        case 'delete':
                          _showDeleteDialog(student);
                          break;
                      }
                    },
                    itemBuilder: (context) => [
                      const PopupMenuItem(
                        value: 'edit',
                        child: Row(
                          children: [
                            Icon(Icons.edit, size: 18),
                            SizedBox(width: 8),
                            Text('Edit'),
                          ],
                        ),
                      ),
                      const PopupMenuItem(
                        value: 'delete',
                        child: Row(
                          children: [
                            Icon(Icons.delete, size: 18, color: Colors.red),
                            SizedBox(width: 8),
                            Text('Delete', style: TextStyle(color: Colors.red)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),

              // Additional Info (if available)
              if (student.additionalData != null) ...[
                const SizedBox(height: 12),
                const Divider(),
                const SizedBox(height: 8),
                Row(
                  children: [
                    if (student.additionalData!['phone']?.isNotEmpty == true) ...[
                      Icon(Icons.phone, size: 16, color: Colors.grey[600]),
                      const SizedBox(width: 4),
                      Text(
                        student.additionalData!['phone'],
                        style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                      ),
                      const SizedBox(width: 16),
                    ],
                    Icon(Icons.calendar_today, size: 16, color: Colors.grey[600]),
                    const SizedBox(width: 4),
                    Text(
                      'Added ${_formatDate(student.createdAt)}',
                      style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildInfoChip(String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: color,
        ),
      ),
    );
  }

  List<StudentDataModel> _getFilteredStudents(List<StudentDataModel> students) {
    var filtered = students;

    // Search filter
    if (_searchQuery.isNotEmpty) {
      filtered = students.where((student) {
        final query = _searchQuery.toLowerCase();
        return student.fullName.toLowerCase().contains(query) ||
            student.rollNumber.toLowerCase().contains(query) ||
            student.studentClass.toLowerCase().contains(query) ||
            student.section.toLowerCase().contains(query);
      }).toList();
    }

    // Class filter
    if (_selectedClassFilter != null) {
      filtered = filtered.where((student) =>
      student.studentClass == _selectedClassFilter).toList();
    }

    // Section filter
    if (_selectedSectionFilter != null) {
      filtered = filtered.where((student) =>
      student.section == _selectedSectionFilter).toList();
    }

    return filtered;
  }

  String _getInitials(String name) {
    final words = name.trim().split(' ');
    if (words.length >= 2) {
      return '${words.first[0]}${words.last[0]}'.toUpperCase();
    }
    return name.isNotEmpty ? name[0].toUpperCase() : 'S';
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year}';
  }

  void _navigateToAddStudent() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const AdminStudentRecordScreen(),
      ),
    ).then((_) => _loadStudents()); // Refresh list when returning
  }

  void _navigateToEditStudent(String studentId) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => AdminStudentRecordScreen(studentId: studentId),
      ),
    ).then((_) => _loadStudents()); // Refresh list when returning
  }

  void _showDeleteDialog(StudentDataModel student) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Delete Student'),
          content: Text(
            'Delete ${student.fullName} from the student registry? Any linked student login will be disconnected, active course enrollments will be closed, and historical enrollments, attendance and marks will be retained.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                Navigator.of(context).pop();
                final viewModel = Provider.of<StudentViewModel>(context, listen: false);
                final success = await viewModel.deleteStudent(student.uid);
                if (success && mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        viewModel.successMessage ?? 'Student profile deleted.',
                      ),
                      backgroundColor: Colors.green,
                    ),
                  );
                }
              },
              style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
              child: const Text('Delete', style: TextStyle(color: Colors.white)),
            ),
          ],
        );
      },
    );
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }
}