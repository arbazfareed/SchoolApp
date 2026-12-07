import 'package:flutter/material.dart';

class TeacherClassesHeader extends StatelessWidget {
  final VoidCallback? onSearchTap;
  final ValueChanged<String>? onSearchChanged;
  final String searchQuery;
  final bool isSearchActive;

  const TeacherClassesHeader({
    super.key,
    this.onSearchTap,
    this.onSearchChanged,
    this.searchQuery = '',
    this.isSearchActive = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final mediaQuery = MediaQuery.of(context);

    return Container(
      padding: EdgeInsets.fromLTRB(16, mediaQuery.padding.top + 8, 16, 16),
      decoration: BoxDecoration(
        color: theme.scaffoldBackgroundColor,
        border: Border(
          bottom: BorderSide(color: theme.dividerColor, width: 0.5),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: isSearchActive
                ? TextField(
                    autofocus: true,
                    onChanged: onSearchChanged,
                    decoration: InputDecoration(
                      hintText: 'Search course, class or section',
                      prefixIcon: const Icon(Icons.search),
                      suffixIcon: IconButton(
                        tooltip: 'Close search',
                        onPressed: onSearchTap,
                        icon: const Icon(Icons.close),
                      ),
                      border: InputBorder.none,
                    ),
                  )
                : Text(
                    'My Classes',
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
          ),
          if (!isSearchActive)
            IconButton(
              tooltip: 'Search classes',
              onPressed: onSearchTap,
              icon: Icon(
                Icons.search,
                color: theme.iconTheme.color?.withOpacity(0.7),
              ),
              style: IconButton.styleFrom(
                backgroundColor: Colors.transparent,
                shape: const CircleBorder(),
              ),
            ),
        ],
      ),
    );
  }
}
