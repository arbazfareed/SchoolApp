// lib/presentation/widgets/auth/validation_text_field.dart
import 'package:flutter/material.dart';
import 'input_validator.dart';

/// Enhanced text field with real-time validation
/// Provides immediate visual feedback for user inputs
class ValidationTextField extends StatefulWidget {
  final TextEditingController controller;
  final String hintText;
  final IconData icon;
  final bool isPassword;
  final ValidationType validationType;
  final Function(ValidationResult)? onValidationChanged;

  const ValidationTextField({
    super.key,
    required this.controller,
    required this.hintText,
    required this.icon,
    this.isPassword = false,
    required this.validationType,
    this.onValidationChanged,
  });

  @override
  State<ValidationTextField> createState() => _ValidationTextFieldState();
}

class _ValidationTextFieldState extends State<ValidationTextField> {
  ValidationResult _validationResult = ValidationResult.empty();
  bool _obscureText = true;

  @override
  void initState() {
    super.initState();
    _obscureText = widget.isPassword;
    widget.controller.addListener(_validateInput);
  }

  @override
  void dispose() {
    widget.controller.removeListener(_validateInput);
    super.dispose();
  }

  void _validateInput() {
    final text = widget.controller.text;
    ValidationResult result;

    switch (widget.validationType) {
      case ValidationType.email:
        result = InputValidator.validateEmail(text);
        break;
      case ValidationType.password:
        result = InputValidator.validatePassword(text);
        break;
      case ValidationType.fullName:
        result = InputValidator.validateFullName(text);
        break;
    }

    if (result.state != _validationResult.state ||
        result.message != _validationResult.message) {
      setState(() {
        _validationResult = result;
      });
      widget.onValidationChanged?.call(result);
    }
  }

  Color _getBorderColor(ThemeData theme) {
    switch (_validationResult.state) {
      case ValidationState.valid:
        return Colors.green;
      case ValidationState.warning:
        return Colors.orange;
      case ValidationState.error:
        return Colors.red;
      case ValidationState.empty:
        return theme.dividerColor;
    }
  }

  Widget? _getSuffixIcon(ThemeData theme) {
    if (widget.isPassword) {
      return IconButton(
        icon: Icon(
          _obscureText ? Icons.visibility : Icons.visibility_off,
          color: theme.iconTheme.color?.withOpacity(0.7),
        ),
        onPressed: () {
          setState(() {
            _obscureText = !_obscureText;
          });
        },
      );
    }

    // Show validation icon for non-password fields
    if (_validationResult.isEmpty) return null;

    IconData iconData;
    Color iconColor;

    switch (_validationResult.state) {
      case ValidationState.valid:
        iconData = Icons.check_circle;
        iconColor = Colors.green;
        break;
      case ValidationState.warning:
        iconData = Icons.warning;
        iconColor = Colors.orange;
        break;
      case ValidationState.error:
        iconData = Icons.error;
        iconColor = Colors.red;
        break;
      case ValidationState.empty:
        return null;
    }

    return Icon(iconData, color: iconColor, size: 20);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final borderColor = _getBorderColor(theme);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          controller: widget.controller,
          obscureText: widget.isPassword ? _obscureText : false,
          style: TextStyle(
            color: theme.textTheme.bodyMedium?.color,
          ),
          decoration: InputDecoration(
            prefixIcon: Icon(widget.icon, color: theme.iconTheme.color),
            suffixIcon: _getSuffixIcon(theme),
            hintText: widget.hintText,
            hintStyle: TextStyle(
              color: theme.textTheme.bodySmall?.color?.withOpacity(0.6),
            ),
            filled: true,
            fillColor: theme.cardColor,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: borderColor),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: borderColor),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: borderColor, width: 2),
            ),
            errorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Colors.red),
            ),
          ),
        ),

        // Validation message
        if (_validationResult.message != null)
          Padding(
            padding: const EdgeInsets.only(left: 12, top: 4),
            child: Text(
              _validationResult.message!,
              style: TextStyle(
                fontSize: 12,
                color: _validationResult.hasError
                    ? Colors.red
                    : _validationResult.hasWarning
                    ? Colors.orange
                    : Colors.green,
              ),
            ),
          ),
      ],
    );
  }
}

enum ValidationType { email, password, fullName }