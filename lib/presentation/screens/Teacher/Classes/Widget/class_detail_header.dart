// lib/presentation/screens/Teacher/Classes/Widget/class_detail_header.dart
import 'package:flutter/material.dart';
import 'package:school_system/presentation/widgets/common/shimmer_loader.dart';

class ClassDetailHeader extends StatelessWidget {
  final Map<String, dynamic> classData;
  final VoidCallback? onBackPressed;
  final bool isLoading;

  const ClassDetailHeader({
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
      child: Row(
        children: [
          // Back Button
          if (isLoading)
            const ShimmerLoader(
              width: 40,
              height: 40,
              borderRadius: BorderRadius.all(Radius.circular(20)),
            )
          else
            IconButton(
              onPressed: onBackPressed,
              icon: Icon(
                Icons.arrow_back,
                color: theme.iconTheme.color,
              ),
              style: IconButton.styleFrom(
                backgroundColor: Colors.transparent,
                shape: const CircleBorder(),
              ),
            ),

          const SizedBox(width: 16),

          // Title
          Expanded(
            child: Center(
              child: Column(
                children: [
                  if (isLoading)
                    const ShimmerLoader(width: 150, height: 20)
                  else
                    Text(
                      '${classData['name']} - ${classData['section']}',
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: theme.textTheme.titleLarge?.color,
                      ),
                      textAlign: TextAlign.center,
                    ),
                ],
              ),
            ),
          ),

          const SizedBox(width: 56), // Balance the back button
        ],
      ),
    );
  }
}