// lib/presentation/widgets/auth/admin_login_helper.dart
/// Helper class for handling admin login logic
class AdminLoginHelper {
  static const String adminPassword = "admin123"; // Simplified password
  static const String adminEmail = "admin@schoolapp.com";

  /// Check if login credentials match admin credentials
  static bool isAdminLogin(String email, String password) {
    final normalizedEmail = email.toLowerCase().trim();
    final normalizedAdminEmail = adminEmail.toLowerCase().trim();

    print("=== Admin Login Check ===");
    print("Input email: '$normalizedEmail'");
    print("Admin email: '$normalizedAdminEmail'");
    print("Email match: ${normalizedEmail == normalizedAdminEmail}");
    print("Password match: ${password == adminPassword}");
    print("========================");

    return normalizedEmail == normalizedAdminEmail && password == adminPassword;
  }

  /// Get admin user data structure
  static Map<String, dynamic> getAdminUserData() {
    return {
      'email': adminEmail,
      'displayName': 'Administrator',
      'role': 'admin',
      'uid': 'admin_user',
      'createdAt': DateTime.now().millisecondsSinceEpoch,
    };
  }
}