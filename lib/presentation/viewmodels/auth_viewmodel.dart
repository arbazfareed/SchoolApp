// Authentication state manager: Firebase auth stream is the single source of truth.
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../data/repositories/firebase_repository.dart';
import '../../data/models/user_data_model.dart';

class AuthViewModel extends ChangeNotifier {
  final FirebaseRepository _repository = FirebaseRepository();
  bool _isLoading = true;
  String? _error;
  UserDataModel? _userData;
  User? _currentUser;
  StreamSubscription<User?>? _authSubscription;
  bool _disposed = false;
  int _authRevision = 0;
  int _profileRevision = 0;

  bool get isLoading => _isLoading;
  String? get error => _error;
  UserDataModel? get userData => _userData;
  bool get isAuthenticated => _currentUser != null;
  String? get userRole => _userData?.role;

  AuthViewModel() { _initializeAuth(); }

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
    final revision = ++_authRevision;
    ++_profileRevision;
    _currentUser = user;
    _userData = null;
    _error = null;
    _isLoading = true;
    _notify();
    if (user != null) await _loadProfileFor(user, revision);
    if (_disposed || revision != _authRevision) return;
    _isLoading = false;
    _notify();
  }

  // Auth stream owns profile loading and routing state. These methods do not
  // start a second competing profile fetch after Firebase emits the auth event.
  Future<bool> signIn({required String email, required String password}) async {
    _clearError();
    _setLoading(true);
    try {
      final result = await _repository.signInUser(email: email.trim(), password: password);
      if (!result.isSuccess || result.user == null) {
        _setError(result.error ?? 'Login failed');
        if (_repository.currentUser == null) _setLoading(false);
        return false;
      }
      return true;
    } catch (_) {
      _setError('An unexpected error occurred during sign in.');
      if (_repository.currentUser == null) _setLoading(false);
      return false;
    }
  }

  Future<bool> signUp({required String email, required String password, required String fullName, required String role}) async {
    _clearError();
    _setLoading(true);
    try {
      final normalizedRole = role.trim().toLowerCase();
      if (!['student', 'teacher'].contains(normalizedRole)) {
        _setError('Only student and teacher accounts can be created here.');
        _setLoading(false);
        return false;
      }
      final normalizedEmail = email.trim().toLowerCase();
      final normalizedName = fullName.trim();
      if (normalizedName.length < 2 || normalizedName.length > 50 ||
          !RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+        _setError('Please enter a valid name and email address.');
        _setLoading(false);
        return false;
      }
      final result = await _repository.createUser(email: normalizedEmail, password: password, fullName: normalizedName, role: normalizedRole);
      if (!result.isSuccess || result.user == null) {
        _setError(result.error ?? 'Sign up failed');
        if (_repository.currentUser == null) _setLoading(false);
        return false;
      }
      return true;
    } catch (_) {
      _setError('An unexpected error occurred during sign up.');
      if (_repository.currentUser == null) _setLoading(false);
      return false;
    }
  }

  Future<void> _loadProfileFor(User user, int authRevision) async {
    final profileRevision = ++_profileRevision;
    try {
      final data = await _repository.getUserData();
      if (_disposed || authRevision != _authRevision || profileRevision != _profileRevision ||
          _repository.currentUser?.uid != user.uid) return;
      if (data == null || data.uid != user.uid ||
          !['admin', 'teacher', 'student'].contains(data.role.trim().toLowerCase()) ||
          data.email.trim().toLowerCase() != (user.email ?? '').trim().toLowerCase()) {
        _userData = null;
        return;
      }
      _userData = data;
    } catch (_) {
      if (authRevision == _authRevision && profileRevision == _profileRevision) _userData = null;
    }
  }

  Future<bool> sendPasswordReset(String email) async {
    _clearError();
    final normalizedEmail = email.trim();
    if (!RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+      _setError('Please enter a valid email address.');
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

  Future<void> signOut() async {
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
).hasMatch(normalizedEmail)) {
        _setError('Please enter a valid name and email address.');
        _setLoading(false);
        return false;
      }
      final result = await _repository.createUser(email: normalizedEmail, password: password, fullName: normalizedName, role: normalizedRole);
      if (!result.isSuccess || result.user == null) {
        _setError(result.error ?? 'Sign up failed');
        if (_repository.currentUser == null) _setLoading(false);
        return false;
      }
      return true;
    } catch (_) {
      _setError('An unexpected error occurred during sign up.');
      if (_repository.currentUser == null) _setLoading(false);
      return false;
    }
  }

  Future<void> _loadProfileFor(User user, int authRevision) async {
    final profileRevision = ++_profileRevision;
    try {
      final data = await _repository.getUserData();
      if (_disposed || authRevision != _authRevision || profileRevision != _profileRevision ||
          _repository.currentUser?.uid != user.uid) return;
      if (data == null || data.uid != user.uid ||
          !['admin', 'teacher', 'student'].contains(data.role.trim().toLowerCase()) ||
          data.email.trim().toLowerCase() != (user.email ?? '').trim().toLowerCase()) {
        _userData = null;
        return;
      }
      _userData = data;
    } catch (_) {
      if (authRevision == _authRevision && profileRevision == _profileRevision) _userData = null;
    }
  }

  Future<bool> sendPasswordReset(String email) async {
    _clearError();
    final normalizedEmail = email.trim();
    if (!RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+.hasMatch(normalizedEmail)) {).hasMatch(normalizedEmail)) {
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

  Future<void> signOut() async {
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
).hasMatch(normalizedEmail)) {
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

  Future<void> signOut() async {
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
).hasMatch(normalizedEmail)) {
        _setError('Please enter a valid name and email address.');
        _setLoading(false);
        return false;
      }
      final result = await _repository.createUser(email: normalizedEmail, password: password, fullName: normalizedName, role: normalizedRole);
      if (!result.isSuccess || result.user == null) {
        _setError(result.error ?? 'Sign up failed');
        if (_repository.currentUser == null) _setLoading(false);
        return false;
      }
      return true;
    } catch (_) {
      _setError('An unexpected error occurred during sign up.');
      if (_repository.currentUser == null) _setLoading(false);
      return false;
    }
  }

  Future<void> _loadProfileFor(User user, int authRevision) async {
    final profileRevision = ++_profileRevision;
    try {
      final data = await _repository.getUserData();
      if (_disposed || authRevision != _authRevision || profileRevision != _profileRevision ||
          _repository.currentUser?.uid != user.uid) return;
      if (data == null || data.uid != user.uid ||
          !['admin', 'teacher', 'student'].contains(data.role.trim().toLowerCase()) ||
          data.email.trim().toLowerCase() != (user.email ?? '').trim().toLowerCase()) {
        _userData = null;
        return;
      }
      _userData = data;
    } catch (_) {
      if (authRevision == _authRevision && profileRevision == _profileRevision) _userData = null;
    }
  }

  Future<bool> sendPasswordReset(String email) async {
    _clearError();
    final normalizedEmail = email.trim();
    if (!RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+.hasMatch(normalizedEmail)) {).hasMatch(normalizedEmail)) {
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

  Future<void> signOut() async {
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
