/// Pure identity checks used by the admin dashboard and unit tests.
class AdminDashboardIdentity {
  const AdminDashboardIdentity._();

  static bool isVerifiedAdmin({
    required String? authenticatedUid,
    required String? authenticatedEmail,
    required String profileUid,
    required String profileEmail,
    required String profileRole,
  }) {
    final authUid = authenticatedUid?.trim();
    final authEmail = authenticatedEmail?.trim().toLowerCase();
    return authUid != null && authUid.isNotEmpty &&
        authEmail != null && authEmail.isNotEmpty &&
        authUid == profileUid.trim() &&
        authEmail == profileEmail.trim().toLowerCase() &&
        profileRole.trim().toLowerCase() == 'admin';
  }
}
