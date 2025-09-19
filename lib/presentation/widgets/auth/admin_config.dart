// lib/presentation/widgets/auth/admin_config.dart
/// Hidden admin configuration
/// Contains admin credentials and validation logic
class AdminConfig {
  static const String _adminPassword = "admin123"; // Simplified password
  static const String _adminEmail = "admin@schoolapp.com";

  /// Validate if user is trying to register as admin
  static bool isAdminSignup(String email, String password) {
    return email.toLowerCase().trim() == _adminEmail.toLowerCase() &&
        password == _adminPassword;
  }

  /// Validate admin credentials during signup
  static AdminValidationResult validateAdminCredentials(String email, String password) {
    if (email.toLowerCase().trim() != _adminEmail.toLowerCase()) {
      return AdminValidationResult.error("Invalid admin email. Contact system administrator.");
    }

    if (password != _adminPassword) {
      return AdminValidationResult.error("Invalid admin password. Contact system administrator.");
    }

    return AdminValidationResult.success();
  }

  /// Get admin email hint for UI
  static String get adminEmailHint => "admin@...";

  /// Get admin credentials for testing/development
  static Map<String, String> get adminCredentials => {
    'email': _adminEmail,
    'password': _adminPassword,
  };
}

/// Result wrapper for admin validation
class AdminValidationResult {
  final bool isValid;
  final String? error;

  AdminValidationResult._(this.isValid, this.error);

  factory AdminValidationResult.success() => AdminValidationResult._(true, null);
  factory AdminValidationResult.error(String error) => AdminValidationResult._(false, error);
}