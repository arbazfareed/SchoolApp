// lib/presentation/screens/Teacher/Classes/Widget/student_list_header.dart
import 'package:flutter/material.dart';
import 'package:school_system/presentation/widgets/common/shimmer_loader.dart';

class StudentListHeader extends StatelessWidget {
  final Map<String, dynamic> classData;
  final VoidCallback? onBackPressed;
  final bool isLoading;

  const StudentListHeader({
    super.key,
    required this.classData,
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
        16,
      ),
      decoration: BoxDecoration(
        color: theme.scaffoldBackgroundColor,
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
              color:
              theme.textTheme.bodyMedium?.color?.withOpacity(0.7),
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
              child: ShimmerLoader(width: 120, height: 20),
            )
                : Text(
              classData['name'] ?? 'Class',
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
