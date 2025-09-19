// lib/presentation/screens/Teacher/Classes/Widget/teacher_classes_header.dart
import 'package:flutter/material.dart';
import 'package:school_system/presentation/widgets/common/shimmer_loader.dart';

class TeacherClassesHeader extends StatelessWidget {
  final VoidCallback? onSearchTap;
  final bool isLoading;

  const TeacherClassesHeader({
    super.key,
    this.onSearchTap,
    this.isLoading = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final mediaQuery = MediaQuery.of(context);

    return Container(
      padding: EdgeInsets.fromLTRB(
        16,
        mediaQuery.padding.top + 8,
        16,
        16,
      ),
      decoration: BoxDecoration(
        color: theme.scaffoldBackgroundColor,
        border: Border(
          bottom: BorderSide(
            color: theme.dividerColor,
            width: 0.5,
          ),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // Title
          if (isLoading)
            const ShimmerLoader(width: 120, height: 24)
          else
            Text(
              'My Classes',
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
                color: theme.textTheme.titleLarge?.color,
              ),
            ),

          // Search Button
          if (isLoading)
            const ShimmerLoader(
              width: 40,
              height: 40,
              borderRadius: BorderRadius.all(Radius.circular(20)),
            )
          else
            IconButton(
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