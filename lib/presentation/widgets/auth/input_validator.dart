// lib/presentation/widgets/auth/input_validator.dart
/// Real-time input validation utilities
/// Provides immediate feedback for user inputs
class InputValidator {

  /// Validate email format and provide feedback
  static ValidationResult validateEmail(String email) {
    if (email.isEmpty) {
      return ValidationResult.empty();
    }

    final emailRegex = RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$');

    if (!emailRegex.hasMatch(email.trim())) {
      return ValidationResult.error("Invalid email format");
    }

    return ValidationResult.valid();
  }

  /// Validate password strength and provide feedback
  static ValidationResult validatePassword(String password) {
    if (password.isEmpty) {
      return ValidationResult.empty();
    }

    if (password.length < 6) {
      return ValidationResult.error("Password must be at least 6 characters");
    }

    // Check for at least one number or special character for stronger passwords
    if (password.length >= 8) {
      final hasNumber = RegExp(r'[0-9]').hasMatch(password);
      final hasSpecial = RegExp(r'[!@#$%^&*(),.?":{}|<>]').hasMatch(password);

      if (hasNumber && hasSpecial) {
        return ValidationResult.valid("Strong password");
      } else if (hasNumber || hasSpecial) {
        return ValidationResult.warning("Good password");
      }
    }

    return ValidationResult.valid();
  }

  /// Validate full name
  static ValidationResult validateFullName(String name) {
    if (name.isEmpty) {
      return ValidationResult.empty();
    }

    final trimmed = name.trim();

    if (trimmed.length < 2) {
      return ValidationResult.error("Name must be at least 2 characters");
    }

    if (trimmed.length > 50) {
      return ValidationResult.error("Name is too long");
    }

    // Check for valid characters (letters, spaces, common punctuation)
    final nameRegex = RegExp(r"^[a-zA-Z\s\-'\.]+$");
    if (!nameRegex.hasMatch(trimmed)) {
      return ValidationResult.error("Name contains invalid characters");
    }

    return ValidationResult.valid();
  }

  /// Check if all required fields are valid for signup
  static bool isSignupFormValid(String email, String password, String fullName) {
    return validateEmail(email).isValid &&
        validatePassword(password).isValid &&
        validateFullName(fullName).isValid;
  }

  /// Check if login form is valid
  static bool isLoginFormValid(String email, String password) {
    return email.trim().isNotEmpty && password.isNotEmpty;
  }
}

/// Validation result with different states
class ValidationResult {
  final ValidationState state;
  final String? message;

  ValidationResult._(this.state, this.message);

  factory ValidationResult.empty() => ValidationResult._(ValidationState.empty, null);
  factory ValidationResult.valid([String? message]) => ValidationResult._(ValidationState.valid, message);
  factory ValidationResult.warning(String message) => ValidationResult._(ValidationState.warning, message);
  factory ValidationResult.error(String message) => ValidationResult._(ValidationState.error, message);

  bool get isValid => state == ValidationState.valid;
  bool get hasError => state == ValidationState.error;
  bool get hasWarning => state == ValidationState.warning;
  bool get isEmpty => state == ValidationState.empty;
}

enum ValidationState { empty, valid, warning, error }