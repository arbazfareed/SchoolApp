// lib/presentation/screens/Teacher/Classes/Widget/student_search_bar.dart
import 'package:flutter/material.dart';
import 'package:school_system/presentation/widgets/common/shimmer_loader.dart';

class StudentSearchBar extends StatelessWidget {
  final TextEditingController controller;
  final bool isLoading;

  const StudentSearchBar({
    super.key,
    required this.controller,
    this.isLoading = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      child: isLoading
          ? const ShimmerLoader(
        width: double.infinity,
        height: 48,
        borderRadius: BorderRadius.all(Radius.circular(8)),
      )
          : TextField(
        controller: controller,
        style: TextStyle(
          color: theme.textTheme.bodyMedium?.color,
        ),
        decoration: InputDecoration(
          hintText: 'Search students...',
          hintStyle: TextStyle(
            color: theme.textTheme.bodySmall?.color?.withOpacity(0.5),
          ),
          prefixIcon: Icon(
            Icons.search,
            color: theme.textTheme.bodySmall?.color?.withOpacity(0.5),
          ),
          filled: true,
          fillColor: theme.cardColor, // ✅ theme-based color
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: BorderSide.none,
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: BorderSide.none,
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: BorderSide(
              color: theme.colorScheme.primary,
              width: 2,
            ),
          ),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 12,
          ),
        ),
      ),
    );
  }
}
