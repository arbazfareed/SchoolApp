// lib/presentation/widgets/Admin/Dashboard/admin_reports_section.dart
import 'package:flutter/material.dart';
import 'package:school_system/presentation/widgets/common/shimmer_loader.dart';
import 'package:school_system/routes/app_routes.dart';

class AdminReportsSection extends StatelessWidget {
  final bool isLoading;

  const AdminReportsSection({
    super.key,
    this.isLoading = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Section Title
        if (isLoading)
          const ShimmerLoader(width: 100, height: 24)
        else
          Text(
            'Reports',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: theme.colorScheme.onBackground,
            ),
          ),
        const SizedBox(height: 12),

        // Reports Card
        if (isLoading)
          const ShimmerLoader(
            width: double.infinity,
            height: 72,
            borderRadius: BorderRadius.all(Radius.circular(16)),
          )
        else
          _buildReportsCard(context, theme),
      ],
    );
  }

  Widget _buildReportsCard(BuildContext context, ThemeData theme) {
    final isDark = theme.brightness == Brightness.dark;

    return Card(
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      elevation: 2,
      child: InkWell(
        onTap: () => Navigator.pushNamed(context, AppRoutes.reports),
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              // Icon
              CircleAvatar(
                radius: 24,
                backgroundColor: Colors.grey[600]!,
                child: const Icon(
                  Icons.assessment,
                  color: Colors.white,
                  size: 24,
                ),
              ),
              const SizedBox(width: 16),

              // Content
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Generate Reports',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 16,
                        color: isDark ? Colors.white : theme.colorScheme.onBackground,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Attendance, grades, and more',
                      style: TextStyle(
                        fontSize: 14,
                        color: isDark
                            ? Colors.white70
                            : theme.colorScheme.onBackground.withOpacity(0.7),
                      ),
                    ),
                  ],
                ),
              ),

              // Arrow Icon
              Icon(
                Icons.chevron_right,
                color: isDark
                    ? Colors.white38
                    : theme.colorScheme.onBackground.withOpacity(0.5),
              ),
            ],
          ),
        ),
      ),
    );
  }
}