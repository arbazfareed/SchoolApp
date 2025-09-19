// lib/presentation/screens/Teacher/Classes/Widget/student_detail_header.dart
import 'package:flutter/material.dart';
import 'package:school_system/presentation/widgets/common/shimmer_loader.dart';

class StudentDetailHeader extends StatelessWidget {
  final VoidCallback? onBackPressed;
  final bool isLoading;

  const StudentDetailHeader({
    super.key,
    this.onBackPressed,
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
        8,
      ),
      child: Row(
        children: [
          // Back Button
          isLoading
              ? const ShimmerLoader(
            width: 40,
            height: 40,
            borderRadius: BorderRadius.all(Radius.circular(20)),
          )
              : IconButton(
            onPressed: onBackPressed,
            icon: Icon(
              Icons.arrow_back,
              size: 24,
              color: theme.textTheme.titleMedium?.color,
            ),
            style: IconButton.styleFrom(
              backgroundColor: Colors.transparent,
              shape: const CircleBorder(),
            ),
          ),

          // Title
          Expanded(
            child: isLoading
                ? const Center(
              child: ShimmerLoader(width: 150, height: 20),
            )
                : Text(
              'Student Overview',
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
                color: theme.textTheme.titleLarge?.color,
              ),
              textAlign: TextAlign.center,
            ),
          ),

          const SizedBox(width: 40), // Balance the back button
        ],
      ),
    );
  }
}
