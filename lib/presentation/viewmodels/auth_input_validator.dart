/// Pure input validation helpers used by the authentication flow.
class AuthInputValidator {
  AuthInputValidator._();

  // Require valid dot-separated domain segments; reject empty segments and
  // consecutive dots while allowing ordinary subdomains.
  static final RegExp _emailPattern =
      RegExp(r'^[^\s@.]+(?:\.[^\s@.]+)*@[^\s@.]+(?:\.[^\s@.]+)+$');

  static bool isValidEmail(String email) => _emailPattern.hasMatch(email.trim());

  static bool isValidFullName(String name) {
    final normalized = name.trim();
    return normalized.length >= 2 && normalized.length <= 50;
  }

  static bool isAllowedSignupRole(String role) =>
      ['student', 'teacher'].contains(role.trim().toLowerCase());
}
