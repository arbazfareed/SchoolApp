// Authentication state manager: Firebase auth stream is the single source of truth.
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../data/repositories/firebase_repository.dart';
import '../../data/repositories/auth_repository.dart';
import '../../data/models/user_data_model.dart';
import 'auth_input_validator.dart';

class AuthViewModel extends ChangeNotifier {
  final AuthRepository _repository;
  bool _isLoading = true;
  String? _error;
  String? _profileFailureDetail;
  UserDataModel? _userData;
  User? _currentUser;
  StreamSubscription<User?>? _authSubscription;
  bool _disposed = false;
  int _authRevision = 0;
  int _profileRevision = 0;
  bool _explicitAuthOperation = false;

  bool get isLoading => _isLoading;
  String? get error => _error;
  String? get profileFailureDetail => _profileFailureDetail;
  UserDataModel? get userData => _userData;
  bool get isAuthenticated => _currentUser != null;
  String? get authenticatedUid => _currentUser?.uid;
  String? get authenticatedEmail => _currentUser?.email;
  String? get userRole => _userData?.role;

  AuthViewModel({AuthRepository? repository})
      : _repository = repository ?? FirebaseRepository() {
    _initializeAuth();
  }

  void _initializeAuth() {
    _authSubscription = _repository.authStateChanges.listen(_handleAuthState,
      onError: (_) {
        ++_authRevision;
        ++_profileRevision;
        _currentUser = null;
        _userData = null;
        _isLoading = false;
        _setError('Unable to verify your sign-in status. Please try again.');
      });
  }

  Future<void> _handleAuthState(User? user) async {
    // Explicit login/signup owns the profile read. Ignore the auth stream event
    // entirely before touching revision tokens, which would cancel that read.
    if (_explicitAuthOperation) return;
    if (user == null) {
      // A sign-out event can arrive after a failed explicit login. Preserve the
      // login/profile error so the login screen can display its actual cause.
      ++_authRevision;
      ++_profileRevision;
      _currentUser = null;
      _userData = null;
      _isLoading = false;
      _notify();
      return;
    }
    final revision = ++_authRevision;
    ++_profileRevision;
    _currentUser = user;
    _userData = null;
    _error = null;
    _isLoading = true;
    _notify();
    await _loadProfileWithRetry(user, revision);
    if (_disposed || revision != _authRevision) return;
    _isLoading = false;
    _notify();
  }

  // Auth stream owns profile loading and routing state. These methods do not
  // start a second competing profile fetch after Firebase emits the auth event.
  Future<bool> signIn({required String email, required String password}) async {
    _clearError();
    _explicitAuthOperation = true;
    _setLoading(true);
    try {
      final result = await _repository.signInUser(email: email.trim(), password: password);
      if (!result.isSuccess || result.user == null) {
        _setError(result.error ?? 'Login failed');
        _setLoading(false);
        return false;
      }
      // Do not report success until the Firestore profile has loaded and been
      // validated. Firebase's auth stream can fire before profile reads finish.
      final user = result.user!;
      _currentUser = user;
      final revision = ++_authRevision;
      ++_profileRevision;
      await _loadProfileWithRetry(user, revision);
      if (_disposed) return false;
      if (revision != _authRevision) {
        _setError('Sign-in verification was interrupted. Please try again.');
        return false;
      }
      if (_userData == null) {
        await _repository.signOutUser();
        _currentUser = null;
        _setError(_profileFailureDetail ?? 'Signed in, but the account profile could not be loaded. Please contact your administrator.');
        _setLoading(false);
        return false;
      }
      _setLoading(false);
      return true;
    } catch (e) {
      _setError('Sign-in failed unexpectedly: $e');
      if (_repository.currentUser == null) _setLoading(false);
      return false;
    } finally {
      _explicitAuthOperation = false;
      // Ensure interrupted verification and unexpected failures cannot leave
      // the login UI permanently stuck in its loading state.
      if (!_disposed) _isLoading = false;
      _notify();
    }
  }

  Future<bool> signUp({required String email, required String password, required String fullName, required String role}) async {
    _clearError();
    _explicitAuthOperation = true;
    _setLoading(true);
    try {
      final normalizedRole = role.trim().toLowerCase();
      if (!AuthInputValidator.isAllowedSignupRole(normalizedRole)) {
        _setError('Only student accounts can be created through public sign-up. Teacher accounts must be created by an administrator.');
        _setLoading(false);
        return false;
      }
      final normalizedEmail = email.trim().toLowerCase();
      final normalizedName = fullName.trim();
      if (normalizedName.length < 2 || normalizedName.length > 50 ||
          !RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(normalizedEmail)) {
        _setError('Please enter a valid name and email address.');
        _setLoading(false);
        return false;
      }
      final result = await _repository.createUser(email: normalizedEmail, password: password, fullName: normalizedName, role: normalizedRole);
      if (!result.isSuccess || result.user == null) {
        _setError(result.error ?? 'Sign up failed');
        _setLoading(false);
        return false;
      }
      // Explicitly load the profile written during account creation instead of
      // relying on a potentially earlier auth-stream profile read.
      final user = result.user!;
      _currentUser = user;
      final revision = ++_authRevision;
      ++_profileRevision;
      await _loadProfileWithRetry(user, revision);
      if (_disposed) return false;
      if (revision != _authRevision) {
        _setError('Account verification was interrupted. Please try again.');
        return false;
      }
      if (_userData == null) {
        await _repository.signOutUser();
        _currentUser = null;
        _setError(_profileFailureDetail ?? 'Account was created, but its profile could not be verified. Please try signing in.');
        _setLoading(false);
        return false;
      }
      _setLoading(false);
      return true;
    } catch (e) {
      _setError('Sign-up failed unexpectedly: $e');
      if (_repository.currentUser == null) _setLoading(false);
      return false;
    } finally {
      _explicitAuthOperation = false;
      if (!_disposed) _isLoading = false;
      _notify();
    }
  }

  /// Retry loading the authenticated user's Firestore profile after a transient
  /// failure. The current Firebase identity remains the source of truth.
  Future<void> retryProfileLoad() async {
    final user = _currentUser;
    if (user == null) return;

    if (_repository.currentUser?.uid != user.uid) {
      ++_authRevision;
      ++_profileRevision;
      _currentUser = null;
      _userData = null;
      _isLoading = false;
      _notify();
      return;
    }

    final revision = ++_authRevision;
    ++_profileRevision;
    _userData = null;
    _profileFailureDetail = null;
    _error = null;
    _isLoading = true;
    _notify();

    await _loadProfileWithRetry(user, revision);
    if (_disposed || revision != _authRevision) return;

    _isLoading = false;
    if (_userData == null) {
      _error = _profileFailureDetail ??
          'Your account profile could not be loaded. Please try again.';
    }
    _notify();
  }

  Future<void> _loadProfileWithRetry(User user, int authRevision) async {
    // Allow Firestore a short window to expose a newly written signup profile.
    for (var attempt = 0; attempt < 3; attempt++) {
      if (_disposed || authRevision != _authRevision) return;
      await _loadProfileFor(user, authRevision);
      if (_userData?.uid == user.uid) return;
      if (attempt < 2) await Future<void>.delayed(const Duration(milliseconds: 400));
    }
  }

  Future<void> _loadProfileFor(User user, int authRevision) async {
    final profileRevision = ++_profileRevision;
    _profileFailureDetail = null;
    try {
      // Use UID-specific, server-only read: do not rely on the repository cache.
      final data = await _repository.fetchUserProfile(user.uid);
      if (_disposed || authRevision != _authRevision || profileRevision != _profileRevision ||
          _repository.currentUser?.uid != user.uid) return;
      if (data == null) {
        _userData = null;
        _profileFailureDetail = 'Missing Firestore profile: expected document users/${user.uid}. The authenticated account exists, but its UID profile document was not found.';
        return;
      }
      final role = data.role.trim().toLowerCase();
      if (!['admin', 'teacher', 'student'].contains(role)) {
        _userData = null;
        _profileFailureDetail = "Invalid role in users/${user.uid}: '${data.role}'. Expected admin, teacher, or student.";
        return;
      }
      if (data.email.trim().toLowerCase() != (user.email ?? '').trim().toLowerCase()) {
        _userData = null;
        _profileFailureDetail = "Email mismatch in users/${user.uid}: profile email '${data.email}' differs from authenticated email '${user.email ?? ''}'.";
        return;
      }
      _userData = data;
    } on FirebaseException catch (e) {
      if (authRevision == _authRevision && profileRevision == _profileRevision) {
        _userData = null;
        _profileFailureDetail = 'Firestore profile read failed (${e.code}): ${e.message ?? 'no details'}';
      }
    } catch (e) {
      if (authRevision == _authRevision && profileRevision == _profileRevision) {
        _userData = null;
        _profileFailureDetail = 'Profile verification error: $e';
      }
    }
  }

  Future<bool> sendPasswordReset(String email) async {
    _clearError();
    final normalizedEmail = email.trim();
    if (!RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(normalizedEmail)) {
      _setError('Please enter a valid email address.');
      return false;
    }
    try {
      await _repository.sendPasswordResetEmail(normalizedEmail);
      return true;
    } catch (_) {
      _setError('Unable to process password-reset request.');
      return false;
    }
  }

  Future<bool> sendPasswordReset(String email) async {\n    _clearError();\n    if (email.trim().isEmpty) {\n      _setError('Please enter your email address.');\n      return false;\n    }\n    try {\n      await _repository.sendPasswordResetEmail(email);\n      return true;\n    } catch (e) {\n      _setError(e.toString().replaceFirst('Exception: ', ''));\n      return false;\n    }\n  }\n\n  Future<void> signOut() async {
    _setLoading(true);
    ++_authRevision;
    ++_profileRevision;
    try {
      await _repository.signOutUser();
      _currentUser = null;
      _userData = null;
      _clearError();
    } catch (_) {
      _setError('Sign out failed');
    } finally {
      if (!_disposed) _setLoading(false);
    }
  }

  void clearError() { _error = null; _notify(); }
  void _setLoading(bool value) { _isLoading = value; _notify(); }
  void _setError(String value) { _error = value; _notify(); }
  void _clearError() { _error = null; }
  void _notify() { if (!_disposed) notifyListeners(); }

  @override
  void dispose() {
    _disposed = true;
    ++_authRevision;
    ++_profileRevision;
    _authSubscription?.cancel();
    super.dispose();
  }
}
