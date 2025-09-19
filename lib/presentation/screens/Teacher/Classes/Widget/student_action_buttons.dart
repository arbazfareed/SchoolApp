// lib/presentation/screens/Teacher/Classes/Widget/student_action_buttons.dart
import 'package:flutter/material.dart';
import 'package:school_system/presentation/widgets/common/shimmer_loader.dart';

class StudentActionButtons extends StatelessWidget {
  final VoidCallback? onCallPressed;
  final VoidCallback? onMessagePressed;
  final bool isLoading;

  const StudentActionButtons({
    super.key,
    this.onCallPressed,
    this.onMessagePressed,
    this.isLoading = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final mediaQuery = MediaQuery.of(context);

    return Container(
      padding: EdgeInsets.fromLTRB(
        16,
        16,
        16,
        16 + mediaQuery.padding.bottom,
      ),
      decoration: BoxDecoration(
        color: theme.scaffoldBackgroundColor.withOpacity(0.8),
        border: Border(
          top: BorderSide(
            color: theme.dividerColor,
            width: 0.5,
          ),
        ),
      ),
      child: isLoading
          ? Row(
        children: const [
          Expanded(
            child: ShimmerLoader(
              width: double.infinity,
              height: 48,
              borderRadius: BorderRadius.all(Radius.circular(12)),
            ),
          ),
          SizedBox(width: 16),
          Expanded(
            child: ShimmerLoader(
              width: double.infinity,
              height: 48,
              borderRadius: BorderRadius.all(Radius.circular(12)),
            ),
          ),
        ],
      )
          : Row(
        children: [
          // Call Button
          Expanded(
            child: ElevatedButton.icon(
              onPressed: onCallPressed,
              icon: const Icon(
                Icons.call,
                size: 20,
              ),
              label: const Text('Call'),
              style: ElevatedButton.styleFrom(
                backgroundColor: theme.colorScheme.primary, // ✅ theme
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                elevation: 2,
                shadowColor:
                theme.colorScheme.primary.withOpacity(0.3), // ✅ theme
              ),
            ),
          ),

          const SizedBox(width: 16),

          // Message Button
          Expanded(
            child: ElevatedButton.icon(
              onPressed: onMessagePressed,
              icon: const Icon(
                Icons.message,
                size: 20,
              ),
              label: const Text('Message'),
              style: ElevatedButton.styleFrom(
                backgroundColor:
                theme.colorScheme.primary.withOpacity(0.1), // ✅ theme
                foregroundColor: theme.colorScheme.primary, // ✅ theme
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                elevation: 0,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
