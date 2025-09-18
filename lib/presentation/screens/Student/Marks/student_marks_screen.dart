// lib/presentation/screens/Student/Marks/student_marks_screen.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:school_system/presentation/viewmodels/auth_viewmodel.dart';
import 'package:school_system/presentation/widgets/common/shimmer_loader.dart';

class StudentMarksScreen extends StatefulWidget {
  const StudentMarksScreen({super.key});

  @override
  State<StudentMarksScreen> createState() => _StudentMarksScreenState();
}

class _StudentMarksScreenState extends State<StudentMarksScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  bool _isLoading = true;
  int _selectedTabIndex = 0;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);

    // Simulate loading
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
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Consumer<AuthViewModel>(
      builder: (context, authVM, child) {
        if (authVM.userData == null) {
          return Scaffold(
            backgroundColor: theme.scaffoldBackgroundColor,
            body: const Center(child: CircularProgressIndicator()),
          );
        }

        return Scaffold(
          backgroundColor: theme.scaffoldBackgroundColor,
          body: Column(
            children: [
              // Header
              Container(
                padding: const EdgeInsets.only(
                  left: 16,
                  right: 16,
                  top: 12,
                  bottom: 16,
                ),
                decoration: BoxDecoration(
                  color: theme.scaffoldBackgroundColor,
                  border: Border(
                    bottom: BorderSide(
                      color: theme.dividerColor.withOpacity(0.3),
                    ),
                  ),
                ),
                child: SafeArea(
                  bottom: false,
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          IconButton(
                            icon: Icon(
                              Icons.arrow_back_rounded,
                              color: colorScheme.onBackground,
                            ),
                            onPressed: () => Navigator.pop(context),
                          ),
                          Text(
                            'Marks & Performance',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: colorScheme.onBackground,
                            ),
                          ),
                          const SizedBox(width: 48),
                        ],
                      ),
                      const SizedBox(height: 24),
                      // Overall performance
                      Column(
                        children: [
                          Text(
                            'Overall Academic Performance',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                              color: colorScheme.onBackground.withOpacity(0.7),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            '82.5%',
                            style: TextStyle(
                              fontSize: 48,
                              fontWeight: FontWeight.w900,
                              color: colorScheme.primary,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),

              // Tab selector
              Container(
                margin: const EdgeInsets.all(16),
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: theme.cardColor,
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(
                      color: theme.brightness == Brightness.light
                          ? Colors.black.withOpacity(0.05)
                          : Colors.black.withOpacity(0.15),
                      blurRadius: 4,
                      offset: const Offset(0, 1),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    _buildTabButton('Daily', Icons.today, 0, theme, colorScheme),
                    _buildTabButton('Weekly', Icons.date_range, 1, theme, colorScheme),
                    _buildTabButton('Monthly', Icons.calendar_month, 2, theme, colorScheme),
                    _buildTabButton('Overall', Icons.assessment, 3, theme, colorScheme),
                  ],
                ),
              ),

              // Content
              Expanded(
                child: _buildTabContent(_selectedTabIndex, theme, colorScheme),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildTabButton(String text, IconData icon, int index, ThemeData theme, ColorScheme colorScheme) {
    final isSelected = _selectedTabIndex == index;
    return Expanded(
      child: GestureDetector(
        onTap: () {
          setState(() {
            _selectedTabIndex = index;
          });
        },
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: isSelected ? colorScheme.primary : Colors.transparent,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Column(
            children: [
              Icon(
                icon,
                color: isSelected ? Colors.white : colorScheme.onSurface.withOpacity(0.6),
                size: 20,
              ),
              const SizedBox(height: 4),
              Text(
                text,
                style: TextStyle(
                  color: isSelected ? Colors.white : colorScheme.onSurface.withOpacity(0.6),
                  fontSize: 12,
                  fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTabContent(int index, ThemeData theme, ColorScheme colorScheme) {
    switch (index) {
      case 0:
        return _buildDailyView(theme, colorScheme);
      case 1:
        return _buildWeeklyView(theme, colorScheme);
      case 2:
        return _buildMonthlyView(theme, colorScheme);
      case 3:
        return _buildOverallView(theme, colorScheme);
      default:
        return _buildDailyView(theme, colorScheme);
    }
  }

  Widget _buildDailyView(ThemeData theme, ColorScheme colorScheme) {
    final dailyMarks = [
      {
        'subject': 'Mathematics',
        'test': 'Algebra Test',
        'score': '28 / 30',
        'percentage': 93,
        'color': Colors.green,
      },
      {
        'subject': 'History',
        'test': 'History Essay',
        'score': '18 / 25',
        'percentage': 72,
        'color': Colors.orange,
      },
      {
        'subject': 'Physics',
        'test': 'Physics Lab',
        'score': '9 / 20',
        'percentage': 45,
        'color': Colors.red,
      },
    ];

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        children: [
          if (_isLoading)
            ..._buildDailyShimmer(theme)
          else
            ...dailyMarks.map((mark) => _buildSubjectCard(mark, theme, colorScheme)).toList(),
        ],
      ),
    );
  }

  Widget _buildSubjectCard(Map<String, dynamic> mark, ThemeData theme, ColorScheme colorScheme) {
    final percentage = mark['percentage'] as int;
    final color = mark['color'] as Color;

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: theme.brightness == Brightness.light
                ? Colors.black.withOpacity(0.08)
                : Colors.black.withOpacity(0.2),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            mark['subject'],
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      mark['test'],
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: colorScheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      mark['score'],
                      style: TextStyle(
                        fontSize: 14,
                        color: colorScheme.onSurface.withOpacity(0.6),
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                '${percentage}%',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: color,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          LinearProgressIndicator(
            value: percentage / 100,
            backgroundColor: color.withOpacity(0.2),
            valueColor: AlwaysStoppedAnimation<Color>(color),
            minHeight: 8,
          ),
        ],
      ),
    );
  }

  List<Widget> _buildDailyShimmer(ThemeData theme) {
    return List.generate(3, (index) {
      return Container(
        margin: const EdgeInsets.only(bottom: 16),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: theme.cardColor,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const ShimmerLoader(width: 120, height: 18),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const ShimmerLoader(width: 150, height: 16),
                      const SizedBox(height: 4),
                      const ShimmerLoader(width: 80, height: 14),
                    ],
                  ),
                ),
                const ShimmerLoader(width: 60, height: 24),
              ],
            ),
            const SizedBox(height: 16),
            const ShimmerLoader(width: double.infinity, height: 8),
          ],
        ),
      );
    });
  }

  Widget _buildWeeklyView(ThemeData theme, ColorScheme colorScheme) {
    final weeklyData = [
      {'subject': 'Mathematics', 'percentage': 93, 'color': Colors.green},
      {'subject': 'History', 'percentage': 72, 'color': Colors.orange},
      {'subject': 'Physics', 'percentage': 45, 'color': Colors.red},
    ];

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: theme.cardColor,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color: theme.brightness == Brightness.light
                  ? Colors.black.withOpacity(0.08)
                  : Colors.black.withOpacity(0.2),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'This Week (Oct 22 - Oct 28)',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: colorScheme.onSurface,
                  ),
                ),
                Text(
                  '3 Tests',
                  style: TextStyle(
                    fontSize: 14,
                    color: colorScheme.onSurface.withOpacity(0.6),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            if (_isLoading)
              ..._buildWeeklyShimmer()
            else
              ...weeklyData.map((data) => _buildWeeklySubjectRow(data, theme, colorScheme)).toList(),
            const SizedBox(height: 16),
            Text(
              '*Absent marks are counted as zero.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 12,
                color: colorScheme.onSurface.withOpacity(0.5),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildWeeklySubjectRow(Map<String, dynamic> data, ThemeData theme, ColorScheme colorScheme) {
    final percentage = data['percentage'] as int;
    final color = data['color'] as Color;

    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                data['subject'],
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: colorScheme.onSurface,
                ),
              ),
              Text(
                '${percentage}%',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: color,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          LinearProgressIndicator(
            value: percentage / 100,
            backgroundColor: color.withOpacity(0.2),
            valueColor: AlwaysStoppedAnimation<Color>(color),
            minHeight: 10,
          ),
        ],
      ),
    );
  }

  List<Widget> _buildWeeklyShimmer() {
    return List.generate(3, (index) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 20),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const ShimmerLoader(width: 100, height: 16),
                const ShimmerLoader(width: 50, height: 18),
              ],
            ),
            const SizedBox(height: 8),
            const ShimmerLoader(width: double.infinity, height: 10),
          ],
        ),
      );
    });
  }

  Widget _buildMonthlyView(ThemeData theme, ColorScheme colorScheme) {
    final monthlyData = [
      {'subject': 'English', 'percentage': 91, 'color': Colors.green},
      {'subject': 'Mathematics', 'percentage': 88, 'color': Colors.green},
      {'subject': 'Science', 'percentage': 78, 'color': Colors.orange},
      {'subject': 'History', 'percentage': 69, 'color': Colors.orange},
      {'subject': 'Art', 'percentage': 58, 'color': Colors.red},
    ];

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: theme.cardColor,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color: theme.brightness == Brightness.light
                  ? Colors.black.withOpacity(0.08)
                  : Colors.black.withOpacity(0.2),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'October Summary',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: colorScheme.onSurface,
                  ),
                ),
                Text(
                  '12 Tests',
                  style: TextStyle(
                    fontSize: 14,
                    color: colorScheme.onSurface.withOpacity(0.6),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            if (_isLoading)
              ..._buildMonthlyShimmer()
            else
              ...monthlyData.map((data) => _buildWeeklySubjectRow(data, theme, colorScheme)).toList(),
            const SizedBox(height: 16),
            Text(
              '*Absent marks are counted as zero.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 12,
                color: colorScheme.onSurface.withOpacity(0.5),
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _buildMonthlyShimmer() {
    return List.generate(5, (index) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 20),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const ShimmerLoader(width: 100, height: 16),
                const ShimmerLoader(width: 50, height: 18),
              ],
            ),
            const SizedBox(height: 8),
            const ShimmerLoader(width: double.infinity, height: 10),
          ],
        ),
      );
    });
  }

  Widget _buildOverallView(ThemeData theme, ColorScheme colorScheme) {
    final overallData = [
      {'subject': 'English', 'tests': 4, 'average': 91, 'color': Colors.green},
      {'subject': 'Mathematics', 'tests': 4, 'average': 88, 'color': Colors.green},
      {'subject': 'Science', 'tests': 5, 'average': 78, 'color': Colors.orange},
      {'subject': 'History', 'tests': 3, 'average': 69, 'color': Colors.orange},
      {'subject': 'Art', 'tests': 3, 'average': 58, 'color': Colors.red},
    ];

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Container(
        decoration: BoxDecoration(
          color: theme.cardColor,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color: theme.brightness == Brightness.light
                  ? Colors.black.withOpacity(0.08)
                  : Colors.black.withOpacity(0.2),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          children: [
            // Table header
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: theme.brightness == Brightness.light
                    ? Colors.grey[50]
                    : Colors.grey[800],
                borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
              ),
              child: Row(
                children: [
                  Expanded(
                    flex: 3,
                    child: Text(
                      'Subject',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: colorScheme.onSurface.withOpacity(0.7),
                      ),
                    ),
                  ),
                  Expanded(
                    flex: 1,
                    child: Text(
                      'Tests',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: colorScheme.onSurface.withOpacity(0.7),
                      ),
                    ),
                  ),
                  Expanded(
                    flex: 1,
                    child: Text(
                      'Avg. %',
                      textAlign: TextAlign.right,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: colorScheme.onSurface.withOpacity(0.7),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            // Table rows
            if (_isLoading)
              ..._buildOverallShimmer(theme)
            else
              ...overallData.asMap().entries.map((entry) {
                final index = entry.key;
                final data = entry.value;
                final isEven = index % 2 == 0;

                return Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: isEven
                        ? theme.cardColor
                        : (theme.brightness == Brightness.light
                        ? Colors.grey[50]?.withOpacity(0.5)
                        : Colors.grey[800]?.withOpacity(0.5)),
                    borderRadius: index == overallData.length - 1
                        ? const BorderRadius.vertical(bottom: Radius.circular(12))
                        : BorderRadius.zero,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        flex: 3,
                        child: Text(
                          data['subject'] as String,
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: colorScheme.onSurface,
                          ),
                        ),
                      ),
                      Expanded(
                        flex: 1,
                        child: Text(
                          '${data['tests']}',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 16,
                            color: colorScheme.onSurface,
                          ),
                        ),
                      ),
                      Expanded(
                        flex: 1,
                        child: Text(
                          '${data['average']}%',
                          textAlign: TextAlign.right,
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: data['color'] as Color,
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            // Footer
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: theme.brightness == Brightness.light
                    ? Colors.grey[50]
                    : Colors.grey[800],
                borderRadius: const BorderRadius.vertical(bottom: Radius.circular(12)),
              ),
              child: Text(
                '*Absent marks are counted as zero.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 12,
                  color: colorScheme.onSurface.withOpacity(0.5),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _buildOverallShimmer(ThemeData theme) {
    return List.generate(5, (index) {
      final isEven = index % 2 == 0;
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isEven
              ? theme.cardColor
              : (theme.brightness == Brightness.light
              ? Colors.grey[50]?.withOpacity(0.5)
              : Colors.grey[800]?.withOpacity(0.5)),
        ),
        child: Row(
          children: [
            const Expanded(
              flex: 3,
              child: ShimmerLoader(width: 80, height: 16),
            ),
            const Expanded(
              flex: 1,
              child: Center(child: ShimmerLoader(width: 20, height: 16)),
            ),
            Expanded(
              flex: 1,
              child: Align(
                alignment: Alignment.centerRight,
                child: const ShimmerLoader(width: 50, height: 18),
              ),
            ),
          ],
        ),
      );
    });
  }
}