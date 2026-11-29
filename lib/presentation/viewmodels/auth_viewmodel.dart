// Authentication state manager with guarded role/profile loading.
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../data/repositories/firebase_repository.dart';
import '../../data/models/user_data_model.dart';

class AuthViewModel extends ChangeNotifier {
  final FirebaseRepository _repository = FirebaseRepository();

  bool _isLoading = true; // Wait for Firebase's first auth-state event.
  String? _error;
  UserDataModel? _userData;
  User? _currentUser;
  StreamSubscription<User?>? _authSubscription;
  bool _disposed = false;

  bool get isLoading => _isLoading;
  String? get error => _error;
  UserDataModel? get userData => _userData;
  bool get isAuthenticated => _currentUser != null;
  String? get userRole => _userData?.role;

  AuthViewModel() { _initializeAuth(); }

  void _initializeAuth() {
    _authSubscription = _repository.authStateChanges.listen((User? user) async {
      _currentUser = user;
      _userData = null;
      _isLoading = true;
      if (!_disposed) notifyListeners();
      if (user != null) {
        await _loadUserData();
      }
      _isLoading = false;
      if (!_disposed) notifyListeners();
    }, onError: (_) {
      _currentUser = null;
      _userData = null;
      _isLoading = false;
      _setError('Unable to verify your sign-in status. Please try again.');
    });
  }

  Future<bool> signIn({required String email, required String password}) async {
    _setLoading(true);
    _clearError();
    try {
      final result = await _repository.signInUser(email: email.trim(), password: password);
      if (!result.isSuccess) {
        _setError(result.error ?? 'Login failed');
        return false;
      }
      _currentUser = result.user;
      await _loadUserData();
      if (_userData == null) {
        await _repository.signOutUser();
        _currentUser = null;
        _setError('Your account profile is invalid or could not be loaded. Please contact your school administrator.');
        return false;
      }
      return true;
    } catch (_) {
      _setError('An unexpected error occurred during sign in.');
      return false;
    } finally {
      _setLoading(false);
    }
  }

  Future<bool> signUp({required String email, required String password, required String fullName, required String role}) async {
    _setLoading(true);
    _clearError();
    try {
      final normalizedRole = role.trim().toLowerCase();
      if (!['student', 'teacher'].contains(normalizedRole)) {
        _setError('Only student and teacher accounts can be created here.');
        return false;
      }
      final normalizedEmail = email.trim().toLowerCase();
      final normalizedName = fullName.trim();
      if (normalizedName.length < 2 || normalizedName.length > 50 || normalizedEmail.isEmpty) {
        _setError('Please enter a valid name and email address.');
        return false;
      }
      final result = await _repository.createUser(email: normalizedEmail, password: password, fullName: normalizedName, role: normalizedRole);
      if (!result.isSuccess) {
        _setError(result.error ?? 'Sign up failed');
        return false;
      }
      _currentUser = result.user;
      await _loadUserData();
      if (_userData == null) {
        await _repository.signOutUser();
        _currentUser = null;
        _setError('Account profile could not be verified. Please sign in again or contact the administrator.');
        return false;
      }
      return true;
    } catch (_) {
      _setError('An unexpected error occurred during sign up.');
      return false;
    } finally {
      _setLoading(false);
    }
  }

  Future<void> _loadUserData() async {
    try {
      final data = await _repository.getUserData();
      final user = _currentUser;
      if (data == null || user == null || data.uid != user.uid ||
          !['admin', 'teacher', 'student'].contains(data.role.trim().toLowerCase()) ||
          data.email.trim().toLowerCase() != (user.email ?? '').trim().toLowerCase()) {
        _userData = null;
        return;
      }
      _userData = data;
    } catch (_) {
      _userData = null;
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
      // Avoid exposing account-existence or provider details to the UI.
      _setError('Unable to process password-reset request.');
      return false;
    }
  }

  Future<void> signOut() async {
    _setLoading(true);
    try {
      await _repository.signOutUser();
      _currentUser = null;
      _userData = null;
      _clearError();
    } catch (_) {
      _setError('Sign out failed');
    } finally {
      _setLoading(false);
    }
  }

  void clearError() {
    _error = null;
    if (!_disposed) notifyListeners();
  }
  void _setLoading(bool value) { _isLoading = value; if (!_disposed) notifyListeners(); }
  void _setError(String value) { _error = value; if (!_disposed) notifyListeners(); }
  void _clearError() { _error = null; }

  @override
  void dispose() {
    _disposed = true;
    _authSubscription?.cancel();
    super.dispose();
  }
}
).hasMatch(normalizedEmail)) {\n      _setError('Please enter a valid email address.');\n      return false;\n    }
    try {
      await _repository.sendPasswordResetEmail(normalizedEmail);
      return true;
    } catch (e) {
      _setError(e.toString().replaceFirst('Exception: ', ''));
      return false;
    }
  }

  Future<void> signOut() async {
    _setLoading(true);
    try {
      await _repository.signOutUser();
      _currentUser = null;
      _userData = null;
      _clearError();
    } catch (_) {
      _setError('Sign out failed');
    } finally {
      _setLoading(false);
    }
  }

  void clearError() {
    _error = null;
    if (!_disposed) notifyListeners();
  }
  void _setLoading(bool value) { _isLoading = value; if (!_disposed) notifyListeners(); }
  void _setError(String value) { _error = value; if (!_disposed) notifyListeners(); }
  void _clearError() { _error = null; }

  @override
  void dispose() {
    _disposed = true;
    _authSubscription?.cancel();
    super.dispose();
  }
}
