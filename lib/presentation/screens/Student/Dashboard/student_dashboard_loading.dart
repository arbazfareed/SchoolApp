// lib/presentation/screens/Student/Dashboard/student_dashboard_loading.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:school_system/presentation/screens/Student/Dashboard/Widget/student_home_tab.dart';
import 'package:school_system/presentation/screens/Student/Marks/student_marks_screen.dart';
import 'package:school_system/presentation/screens/Student/Attendance/student_attendance_screen.dart';
import 'package:school_system/presentation/screens/Student/Profile/student_profile_screen.dart';
import 'package:school_system/presentation/viewmodels/auth_viewmodel.dart';

class StudentDashboard extends StatefulWidget {
  final Function(ThemeMode)? onThemeChanged;

  const StudentDashboard({super.key, this.onThemeChanged});

  @override
  State<StudentDashboard> createState() => _StudentDashboardState();
}

class _StudentDashboardState extends State<StudentDashboard> {
  int _currentIndex = 0;
  late PageController _pageController;

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _onTabTapped(int index) {
    setState(() {
      _currentIndex = index;
    });
    _pageController.animateToPage(
      index,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeInOut,
    );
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
          body: PageView(
            controller: _pageController,
            onPageChanged: (index) {
              setState(() {
                _currentIndex = index;
              });
            },
            children: [
              StudentHomeTab(onThemeChanged: widget.onThemeChanged),
              const StudentAttendanceScreen(),
              const StudentMarksScreen(),
              StudentProfileScreen(onThemeChanged: widget.onThemeChanged),
            ],
          ),
          bottomNavigationBar: Container(
            decoration: BoxDecoration(
              color: theme.scaffoldBackgroundColor,
              border: Border(
                top: BorderSide(
                  color: theme.dividerColor,
                  width: 1,
                ),
              ),
              boxShadow: [
                BoxShadow(
                  color: theme.brightness == Brightness.light
                      ? Colors.black.withOpacity(0.1)
                      : Colors.black.withOpacity(0.3),
                  blurRadius: 8,
                  offset: const Offset(0, -2),
                ),
              ],
            ),
            child: SafeArea(
              child: BottomNavigationBar(
                currentIndex: _currentIndex,
                onTap: _onTabTapped,
                type: BottomNavigationBarType.fixed,
                backgroundColor: Colors.transparent,
                selectedItemColor: colorScheme.primary,
                unselectedItemColor: colorScheme.onSurface.withOpacity(0.6),
                selectedFontSize: 12,
                unselectedFontSize: 12,
                elevation: 0,
                selectedLabelStyle: const TextStyle(
                  fontWeight: FontWeight.w600,
                ),
                items: [
                  BottomNavigationBarItem(
                    icon: Container(
                      padding: const EdgeInsets.all(4),
                      child: Icon(
                        _currentIndex == 0 ? Icons.home : Icons.home_outlined,
                      ),
                    ),
                    label: 'Home',
                  ),
                  BottomNavigationBarItem(
                    icon: Container(
                      padding: const EdgeInsets.all(4),
                      child: Icon(
                        _currentIndex == 1 ? Icons.calendar_month : Icons.calendar_month_outlined,
                      ),
                    ),
                    label: 'Attendance',
                  ),
                  BottomNavigationBarItem(
                    icon: Container(
                      padding: const EdgeInsets.all(4),
                      child: Icon(
                        _currentIndex == 2 ? Icons.bar_chart : Icons.bar_chart_outlined,
                      ),
                    ),
                    label: 'Marks',
                  ),
                  BottomNavigationBarItem(
                    icon: Container(
                      padding: const EdgeInsets.all(4),
                      child: Icon(
                        _currentIndex == 3 ? Icons.person : Icons.person_outline,
                      ),
                    ),
                    label: 'Profile',
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}