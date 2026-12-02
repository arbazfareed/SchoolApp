import 'package:firebase_auth/firebase_auth.dart';
import '../models/user_data_model.dart';

/// Contract consumed by AuthViewModel. Tests can provide an in-memory fake.
abstract interface class AuthRepository {
  Stream<User?> get authStateChanges;
  User? get currentUser;

  Future<AuthResult> signInUser({
    required String email,
    required String password,
  });

  Future<AuthResult> createUser({
    required String email,
    required String password,
    required String fullName,
    required String role,
  });

  Future<UserDataModel?> fetchUserProfile(String uid);
  Future<void> signOutUser();
  Future<void> sendPasswordResetEmail(String email);
}

/// Result wrapper shared by repository implementations.
class AuthResult {
  final bool isSuccess;
  final User? user;
  final String? error;

  AuthResult._(this.isSuccess, this.user, this.error);

  factory AuthResult.success(User? user) => AuthResult._(true, user, null);
  factory AuthResult.error(String error) => AuthResult._(false, null, error);
}
