// lib/presentation/screens/Teacher/Announcements/Widget/announcements_bottom_navigation.dart
import 'package:flutter/material.dart';

class AnnouncementsBottomNavigation extends StatelessWidget {
  final int selectedIndex;
  final Function(int) onTap;

  const AnnouncementsBottomNavigation({
    super.key,
    required this.selectedIndex,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final mediaQuery = MediaQuery.of(context);

    return Container(
      height: 70 + mediaQuery.padding.bottom,
      decoration: BoxDecoration(
        color: theme.scaffoldBackgroundColor.withOpacity(0.8),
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
                theme: theme,
                icon: Icons.home_outlined,
                selectedIcon: Icons.home,
                label: 'Home',
                index: 0,
              ),
              _buildNavItem(
                theme: theme,
                icon: Icons.school_outlined,
                selectedIcon: Icons.school,
                label: 'Classes',
                index: 1,
              ),
              _buildNavItem(
                theme: theme,
                icon: Icons.folder_special_outlined,
                selectedIcon: Icons.folder_special,
                label: 'Materials',
                index: 2,
                multiLine: true,
              ),
              _buildNavItem(
                theme: theme,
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
    required ThemeData theme,
    required IconData icon,
    required IconData selectedIcon,
    required String label,
    required int index,
    bool multiLine = false,
  }) {
    final isSelected = selectedIndex == index;

    return Expanded(
      child: GestureDetector(
        onTap: () => onTap(index),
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
              if (multiLine && index == 2)
                Column(
                  children: [
                    Text(
                      'Assignment &',
                      style: TextStyle(
                        fontSize: 9,
                        fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                        color: isSelected
                            ? theme.primaryColor
                            : theme.textTheme.bodySmall?.color?.withOpacity(0.6),
                        height: 1.0,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(
                      'Material',
                      style: TextStyle(
                        fontSize: 9,
                        fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                        color: isSelected
                            ? theme.primaryColor
                            : theme.textTheme.bodySmall?.color?.withOpacity(0.6),
                        height: 1.0,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                )
              else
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
}
