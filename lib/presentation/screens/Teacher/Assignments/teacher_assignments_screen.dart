// lib/presentation/screens/Teacher/Assignments/teacher_assignments_screen.dart
import 'package:flutter/material.dart';
import 'package:school_system/presentation/widgets/common/shimmer_loader.dart';
import 'package:school_system/routes/app_routes.dart';

class TeacherAssignmentsScreen extends StatefulWidget {
  const TeacherAssignmentsScreen({super.key});

  @override
  State<TeacherAssignmentsScreen> createState() => _TeacherAssignmentsScreenState();
}

class _TeacherAssignmentsScreenState extends State<TeacherAssignmentsScreen> {
  bool _isLoading = true;
  int _selectedIndex = 2; // Assignments tab is selected
  String _searchQuery = '';
  final TextEditingController _searchController = TextEditingController();

  // Filter states
  String _selectedClass = 'All';
  String _selectedSubject = 'All';
  String _selectedType = 'All';
  String _selectedStatus = 'All';

  @override
  void initState() {
    super.initState();
    // Simulate loading time for shimmer effect
    Future.delayed(const Duration(seconds: 2), () {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  // lib/presentation/screens/Teacher/Dashboard/teacher_dashboard_loading.dart
// UPDATED METHOD - Replace the existing _onBottomNavTap method with this

  // In teacher_assignments_screen.dart
// Replace the existing _onBottomNavTap method with this fixed version

  void _onBottomNavTap(int index) {
    setState(() {
      _selectedIndex = index;
    });

    // Handle navigation based on index
    switch (index) {
      case 0:
      // Go back to Teacher Dashboard (reset stack)
        Navigator.pushNamedAndRemoveUntil(
          context,
          AppRoutes.teacherDashboard,
              (route) => false,
        );
        break;
      case 1:
      // Navigate to Classes
        Navigator.pushReplacementNamed(context, AppRoutes.teacherClasses);
        break;
      case 2:
      // Navigate to Assignments
        Navigator.pushReplacementNamed(context, AppRoutes.teacherAssignments);
        break;
      case 3:
      // Navigate to Announcements
        Navigator.pushReplacementNamed(context, AppRoutes.teacherAnnouncements);
        break;
    }
  }


  void _showFilterDialog() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => _buildFilterSheet(),
    );
  }

  Widget _buildFilterSheet() {
    final theme = Theme.of(context);

    return Container(
      padding: const EdgeInsets.all(20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Filter Assignments',
            style: theme.textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 20),

          // Filter options would go here
          _buildFilterOption('Class', _selectedClass, ['All', '10A', '11B', '9C']),
          _buildFilterOption('Subject', _selectedSubject, ['All', 'Math', 'Physics', 'English']),
          _buildFilterOption('Type', _selectedType, ['All', 'Homework', 'Project', 'Essay']),
          _buildFilterOption('Status', _selectedStatus, ['All', 'Pending', 'Completed', 'Overdue']),

          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () {
                    setState(() {
                      _selectedClass = 'All';
                      _selectedSubject = 'All';
                      _selectedType = 'All';
                      _selectedStatus = 'All';
                    });
                    Navigator.pop(context);
                  },
                  child: const Text('Reset'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Apply'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildFilterOption(String title, String selected, List<String> options) {
    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: options.map((option) {
              final isSelected = selected == option;
              return FilterChip(
                label: Text(option),
                selected: isSelected,
                onSelected: (bool value) {
                  setState(() {
                    switch (title) {
                      case 'Class':
                        _selectedClass = option;
                        break;
                      case 'Subject':
                        _selectedSubject = option;
                        break;
                      case 'Type':
                        _selectedType = option;
                        break;
                      case 'Status':
                        _selectedStatus = option;
                        break;
                    }
                  });
                },
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: theme.scaffoldBackgroundColor,
        elevation: 0,
        leading: IconButton(
          onPressed: () => Navigator.pop(context),
          icon: Icon(
            Icons.arrow_back,
            color: theme.textTheme.titleLarge?.color,
          ),
        ),
        title: Text(
          'My Assignments',
          style: theme.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.bold,
            color: theme.textTheme.titleLarge?.color,
          ),
        ),
        centerTitle: true,
        bottom: PreferredSize(
          preferredSize: Size.zero,
          child: Container(
            height: 0.5,
            color: theme.dividerColor,
          ),
        ),
      ),
      body: Column(
        children: [
          // Search and Filter Section
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                // Search Bar
                if (_isLoading)
                  const ShimmerLoader(
                    height: 48,
                    borderRadius: BorderRadius.all(Radius.circular(12)),
                  )
                else
                  Container(
                    decoration: BoxDecoration(
                      color: theme.cardColor,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: theme.dividerColor),
                    ),
                    child: TextField(
                      controller: _searchController,
                      onChanged: (value) {
                        setState(() {
                          _searchQuery = value;
                        });
                      },
                      decoration: InputDecoration(
                        hintText: 'Search assignments',
                        hintStyle: TextStyle(
                          color: theme.textTheme.bodyMedium?.color?.withOpacity(0.5),
                        ),
                        prefixIcon: Icon(
                          Icons.search,
                          color: theme.textTheme.bodyMedium?.color?.withOpacity(0.5),
                        ),
                        border: InputBorder.none,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                      ),
                      style: TextStyle(color: theme.textTheme.bodyMedium?.color),
                    ),
                  ),

                const SizedBox(height: 16),

                // Filter Chips
                if (_isLoading)
                  Row(
                    children: [
                      const ShimmerLoader(width: 80, height: 32),
                      const SizedBox(width: 8),
                      const ShimmerLoader(width: 90, height: 32),
                      const SizedBox(width: 8),
                      const ShimmerLoader(width: 70, height: 32),
                      const SizedBox(width: 8),
                      const ShimmerLoader(width: 80, height: 32),
                    ],
                  )
                else
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        _buildFilterChip('Class', _selectedClass),
                        const SizedBox(width: 8),
                        _buildFilterChip('Subject', _selectedSubject),
                        const SizedBox(width: 8),
                        _buildFilterChip('Type', _selectedType),
                        const SizedBox(width: 8),
                        _buildFilterChip('Status', _selectedStatus),
                      ],
                    ),
                  ),
              ],
            ),
          ),

          // Content
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Assignments Section
                  _buildSection(
                    'Assignments',
                    _buildAssignmentsList(),
                  ),

                  const SizedBox(height: 24),

                  // Materials Section
                  _buildSection(
                    'Materials',
                    _buildMaterialsList(),
                  ),

                  // Bottom padding for navigation
                  const SizedBox(height: 100),
                ],
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: _buildBottomNavigation(),
    );
  }

  Widget _buildFilterChip(String label, String selected) {
    final theme = Theme.of(context);

    return GestureDetector(
      onTap: _showFilterDialog,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: theme.primaryColor.withOpacity(0.1),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              selected == 'All' ? label : '$label: $selected',
              style: TextStyle(
                color: theme.primaryColor,
                fontWeight: FontWeight.w500,
                fontSize: 14,
              ),
            ),
            const SizedBox(width: 4),
            Icon(
              Icons.keyboard_arrow_down,
              color: theme.primaryColor,
              size: 16,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSection(String title, Widget content) {
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (_isLoading)
          const ShimmerLoader(width: 120, height: 24)
        else
          Text(
            title,
            style: theme.textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.bold,
              color: theme.textTheme.titleLarge?.color,
            ),
          ),
        const SizedBox(height: 16),
        content,
      ],
    );
  }

  Widget _buildAssignmentsList() {
    if (_isLoading) {
      return Column(
        children: List.generate(3, (index) => _buildShimmerItem()),
      );
    }

    final assignments = _getFilteredAssignments();

    return Column(
      children: assignments.map((assignment) => _buildAssignmentItem(assignment)).toList(),
    );
  }

  Widget _buildMaterialsList() {
    if (_isLoading) {
      return Column(
        children: List.generate(3, (index) => _buildShimmerItem()),
      );
    }

    final materials = _getMaterials();

    return Column(
      children: materials.map((material) => _buildMaterialItem(material)).toList(),
    );
  }

  Widget _buildShimmerItem() {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          const ShimmerLoader(
            width: 48,
            height: 48,
            borderRadius: BorderRadius.all(Radius.circular(12)),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const ShimmerLoader(width: 120, height: 16),
                const SizedBox(height: 4),
                const ShimmerLoader(width: 180, height: 14),
              ],
            ),
          ),
          const ShimmerLoader(width: 24, height: 24),
        ],
      ),
    );
  }

  Widget _buildAssignmentItem(Map<String, dynamic> assignment) {
    final theme = Theme.of(context);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => _onAssignmentTap(assignment),
          borderRadius: BorderRadius.circular(12),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                // Assignment Icon
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: theme.primaryColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    Icons.assignment,
                    color: theme.primaryColor,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 16),

                // Assignment Info
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        assignment['title'],
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w600,
                          color: theme.textTheme.titleSmall?.color,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${assignment['class']} | Due: ${assignment['dueDate']}',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.textTheme.bodySmall?.color?.withOpacity(0.7),
                        ),
                      ),
                    ],
                  ),
                ),

                // More Options
                IconButton(
                  onPressed: () => _showAssignmentOptions(assignment),
                  icon: Icon(
                    Icons.more_vert,
                    color: theme.textTheme.bodyMedium?.color?.withOpacity(0.5),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildMaterialItem(Map<String, dynamic> material) {
    final theme = Theme.of(context);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => _onMaterialTap(material),
          borderRadius: BorderRadius.circular(12),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                // Material Icon
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: theme.primaryColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    Icons.book,
                    color: theme.primaryColor,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 16),

                // Material Info
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        material['title'],
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w600,
                          color: theme.textTheme.titleSmall?.color,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        material['class'],
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.textTheme.bodySmall?.color?.withOpacity(0.7),
                        ),
                      ),
                    ],
                  ),
                ),

                // More Options
                IconButton(
                  onPressed: () => _showMaterialOptions(material),
                  icon: Icon(
                    Icons.more_vert,
                    color: theme.textTheme.bodyMedium?.color?.withOpacity(0.5),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBottomNavigation() {
    final theme = Theme.of(context);
    final mediaQuery = MediaQuery.of(context);

    return Container(
      height: 70 + mediaQuery.padding.bottom,
      decoration: BoxDecoration(
        color: theme.scaffoldBackgroundColor,
        border: Border(
          top: BorderSide(
            color: theme.dividerColor,
            width: 0.5,
          ),
        ),
      ),
      child: SafeArea(
        child: Container(
          height: 70,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildNavItem(
                icon: Icons.home_outlined,
                selectedIcon: Icons.home,
                label: 'Home',
                index: 0,
              ),
              _buildNavItem(
                icon: Icons.school_outlined,
                selectedIcon: Icons.school,
                label: 'Classes',
                index: 1,
              ),
              _buildNavItem(
                icon: Icons.folder_special_outlined,
                selectedIcon: Icons.folder_special,
                label: 'Materials',
                index: 2,
              ),
              _buildNavItem(
                icon: Icons.campaign_outlined,
                selectedIcon: Icons.campaign,
                label: 'Events',
                index: 3,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNavItem({
    required IconData icon,
    required IconData selectedIcon,
    required String label,
    required int index,
  }) {
    final theme = Theme.of(context);
    final isSelected = _selectedIndex == index;

    return Expanded(
      child: GestureDetector(
        onTap: () => _onBottomNavTap(index),
        behavior: HitTestBehavior.opaque,
        child: Container(
          height: 60,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                width: isSelected ? 60 : 40,
                height: 32,
                decoration: BoxDecoration(
                  color: isSelected
                      ? theme.primaryColor.withOpacity(0.15)
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Center(
                  child: Icon(
                    isSelected ? selectedIcon : icon,
                    color: isSelected
                        ? theme.primaryColor
                        : theme.iconTheme.color?.withOpacity(0.6),
                    size: 20,
                  ),
                ),
              ),
              const SizedBox(height: 2),
              Text(
                label,
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                  color: isSelected
                      ? theme.primaryColor
                      : theme.textTheme.bodySmall?.color?.withOpacity(0.6),
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }

  // Data Methods
  List<Map<String, dynamic>> _getFilteredAssignments() {
    List<Map<String, dynamic>> assignments = [
      {
        'id': '1',
        'title': 'Math Homework',
        'class': 'Class 10A',
        'subject': 'Math',
        'type': 'Homework',
        'dueDate': '2024-04-15',
        'status': 'Pending',
      },
      {
        'id': '2',
        'title': 'Physics Project',
        'class': 'Class 11B',
        'subject': 'Physics',
        'type': 'Project',
        'dueDate': '2024-04-20',
        'status': 'Pending',
      },
      {
        'id': '3',
        'title': 'English Essay',
        'class': 'Class 9C',
        'subject': 'English',
        'type': 'Essay',
        'dueDate': '2024-04-25',
        'status': 'Pending',
      },
    ];

    // Apply filters
    if (_selectedClass != 'All') {
      assignments = assignments.where((a) => a['class'].contains(_selectedClass)).toList();
    }
    if (_selectedSubject != 'All') {
      assignments = assignments.where((a) => a['subject'] == _selectedSubject).toList();
    }
    if (_selectedType != 'All') {
      assignments = assignments.where((a) => a['type'] == _selectedType).toList();
    }
    if (_selectedStatus != 'All') {
      assignments = assignments.where((a) => a['status'] == _selectedStatus).toList();
    }

    // Apply search filter
    if (_searchQuery.isNotEmpty) {
      assignments = assignments
          .where((a) => a['title'].toLowerCase().contains(_searchQuery.toLowerCase()))
          .toList();
    }

    return assignments;
  }

  List<Map<String, dynamic>> _getMaterials() {
    return [
      {
        'id': '1',
        'title': 'Math Notes',
        'class': 'Class 10A',
        'type': 'Notes',
      },
      {
        'id': '2',
        'title': 'Physics Syllabus',
        'class': 'Class 11B',
        'type': 'Syllabus',
      },
      {
        'id': '3',
        'title': 'English Book',
        'class': 'Class 9C',
        'type': 'Book',
      },
    ];
  }

  // Event Handlers
  void _onAssignmentTap(Map<String, dynamic> assignment) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Opening ${assignment['title']}'),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  void _onMaterialTap(Map<String, dynamic> material) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Opening ${material['title']}'),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  void _showAssignmentOptions(Map<String, dynamic> assignment) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => _buildOptionsSheet(assignment, isAssignment: true),
    );
  }

  void _showMaterialOptions(Map<String, dynamic> material) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => _buildOptionsSheet(material, isAssignment: false),
    );
  }

  Widget _buildOptionsSheet(Map<String, dynamic> item, {required bool isAssignment}) {
    final theme = Theme.of(context);

    return Container(
      padding: const EdgeInsets.all(20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            item['title'],
            style: theme.textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 20),

          _buildOptionTile(Icons.visibility, 'View Details', () {
            Navigator.pop(context);
            _onAssignmentTap(item);
          }),

          if (isAssignment) ...[
            _buildOptionTile(Icons.edit, 'Edit Assignment', () {
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Edit assignment coming soon')),
              );
            }),
            _buildOptionTile(Icons.people, 'View Submissions', () {
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('View submissions coming soon')),
              );
            }),
          ] else ...[
            _buildOptionTile(Icons.download, 'Download', () {
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Download coming soon')),
              );
            }),
            _buildOptionTile(Icons.share, 'Share', () {
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Share coming soon')),
              );
            }),
          ],

          _buildOptionTile(
            Icons.delete_outline,
            'Delete',
                () {
              Navigator.pop(context);
              _showDeleteConfirmation(item, isAssignment);
            },
            isDestructive: true,
          ),
        ],
      ),
    );
  }

  Widget _buildOptionTile(IconData icon, String title, VoidCallback onTap, {bool isDestructive = false}) {
    final theme = Theme.of(context);

    return ListTile(
      leading: Icon(
        icon,
        color: isDestructive ? Colors.red : theme.iconTheme.color,
      ),
      title: Text(
        title,
        style: TextStyle(
          color: isDestructive ? Colors.red : theme.textTheme.titleMedium?.color,
        ),
      ),
      onTap: onTap,
    );
  }

  void _showDeleteConfirmation(Map<String, dynamic> item, bool isAssignment) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Delete ${isAssignment ? 'Assignment' : 'Material'}'),
        content: Text('Are you sure you want to delete "${item['title']}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('${item['title']} deleted')),
              );
            },
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }
}