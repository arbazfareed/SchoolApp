// lib/presentation/widgets/dashboard/role_selector.dart
import 'package:flutter/material.dart';

class RoleSelector extends StatelessWidget {
  final ValueNotifier<String> selectedRole;
  final List<String> roles;

  const RoleSelector({
    super.key,
    required this.selectedRole,
    this.roles = const ["Student", "Teacher", "Admin"],
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return ValueListenableBuilder<String>(
      valueListenable: selectedRole,
      builder: (context, currentRole, _) {
        return Wrap(
          spacing: 12,
          children: roles.map((role) {
            final isSelected = currentRole.toLowerCase() == role.toLowerCase();

            return ChoiceChip(
              label: Text(
                role,
                style: TextStyle(
                  color: isSelected
                      ? Colors.white
                      : isDark
                      ? Colors.white70
                      : Colors.black87,
                  fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                ),
              ),
              selected: isSelected,
              selectedColor: theme.primaryColor,
              backgroundColor: isDark
                  ? Colors.grey[800]
                  : Colors.grey[100],
              side: BorderSide(
                color: isSelected
                    ? theme.primaryColor
                    : isDark
                    ? Colors.grey[600]!
                    : Colors.grey[300]!,
              ),
              elevation: isSelected ? 2 : 0,
              pressElevation: 4,
              onSelected: (_) => selectedRole.value = role.toLowerCase(),
            );
          }).toList(),
        );
      },
    );
  }
}