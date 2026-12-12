import 'package:flutter/material.dart';

class ProfileHeaderWidget extends StatelessWidget {
  final String title;
  final VoidCallback? onBackPressed;
  final VoidCallback? onNotificationPressed;
  final bool showNotificationAction;

  const ProfileHeaderWidget({
    super.key,
    required this.title,
    this.onBackPressed,
    this.onNotificationPressed,
    this.showNotificationAction = true,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Container(
      padding: const EdgeInsets.only(
        left: 16,
        right: 16,
        top: 12,
        bottom: 16,
      ),
      decoration: BoxDecoration(
        color: theme.scaffoldBackgroundColor,
        border: Border(
          bottom: BorderSide(
            color: theme.dividerColor.withOpacity(0.3),
          ),
        ),
      ),
      child: SafeArea(
        bottom: false,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            IconButton(
              icon: Icon(
                Icons.arrow_back_rounded,
                color: colorScheme.onBackground,
              ),
              onPressed: onBackPressed ?? () => Navigator.pop(context),
            ),
            Text(
              title,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: colorScheme.onBackground,
              ),
            ),
            if (showNotificationAction)
              IconButton(
                icon: Icon(
                  Icons.notifications_outlined,
                  color: colorScheme.onBackground,
                ),
                onPressed: onNotificationPressed,
              )
            else
              const SizedBox(width: 48),
          ],
        ),
      ),
    );
  }
}
