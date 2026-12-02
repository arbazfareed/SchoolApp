/// Pure identity checks used by the admin dashboard and unit tests.
class AdminDashboardIdentity {
  const AdminDashboardIdentity._();

  static bool isVerifiedAdmin({
    required String? authenticatedUid,
    required String? authenticatedEmail,
    required String? profileUid,
    required String? profileEmail,
    required String? profileRole,
  }) {
    final authUid = authenticatedUid?.trim();
    final authEmail = authenticatedEmail?.trim().toLowerCase();
    final uid = profileUid?.trim();
    final email = profileEmail?.trim().toLowerCase();
    final role = profileRole?.trim().toLowerCase();

    // Treat incomplete profile data as unverified. A dashboard must never
    // display a verified identity based on a partial or stale profile.
    return authUid != null && authUid.isNotEmpty &&
        authEmail != null && authEmail.isNotEmpty &&
        uid != null && uid.isNotEmpty &&
        email != null && email.isNotEmpty &&
        role != null && role.isNotEmpty &&
        authUid == uid &&
        authEmail == email &&
        role == 'admin';
  }
}
