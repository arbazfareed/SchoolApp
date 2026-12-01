/// Pure profile checks used before role-based dashboard navigation.
class AdminProfileValidator {
  AdminProfileValidator._();
  static String? validate({required String uid, required String? profileEmail, required String? profileRole, required String authenticatedEmail, required bool profileExists}) {
    if (!profileExists) return 'Missing Firestore profile: expected document users/$uid. The authenticated account exists, but its UID profile document was not found.';
    final role = (profileRole ?? '').trim().toLowerCase();
    if (!['admin', 'teacher', 'student'].contains(role)) return "Invalid role in users/$uid: '${profileRole ?? ''}'. Expected admin, teacher, or student.";
    if ((profileEmail ?? '').trim().toLowerCase() != authenticatedEmail.trim().toLowerCase()) return "Email mismatch in users/$uid: profile email '${profileEmail ?? ''}' differs from authenticated email '$authenticatedEmail'.";
    return null;
  }
}
