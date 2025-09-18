import 'package:flutter/material.dart';

class CustomTextField extends StatelessWidget {
  final TextEditingController controller;
  final String hintText;
  final IconData icon;
  final bool isPassword;

  const CustomTextField({
    super.key,
    required this.controller,
    required this.hintText,
    required this.icon,
    this.isPassword = false, // default is normal text
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return TextField(
      controller: controller,
      obscureText: isPassword, // hide text if password
      style: TextStyle(
        color: theme.textTheme.bodyMedium?.color, // adapt text color
      ),
      decoration: InputDecoration(
        prefixIcon: Icon(icon, color: theme.iconTheme.color), // adapt icon color
        hintText: hintText,
        hintStyle: TextStyle(color: theme.textTheme.bodySmall?.color?.withOpacity(0.6)), // adapt hint color
        filled: true,
        fillColor: theme.scaffoldBackgroundColor, // optional: slightly different bg
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: theme.dividerColor),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: theme.dividerColor),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: theme.colorScheme.primary, width: 2),
        ),
      ),
    );
  }
}
