// lib/presentation/viewmodels/auth_viewmodel.dart
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../data/repositories/firebase_repository.dart';
import '../../data/models/user_data_model.dart';

class AuthViewModel extends ChangeNotifier {
  final FirebaseRepository _repository = FirebaseRepository();

  // State variables
  bool _isLoading = false;
  String? _error;
  UserDataModel? _userData;
  User? _currentUser;

  // Admin credentials
  static const String adminEmail = "admin@schoolapp.com";
  static const String adminPassword = "admin123!@#";

  // Getters
  bool get isLoading => _isLoading;
  String? get error => _error;
  UserDataModel? get userData => _userData;
  bool get isAuthenticated => _currentUser != null;
  String? get userRole => _userData?.role;

  AuthViewModel() {
    _initializeAuth();
  }

  /// Initialize authentication state
  void _initializeAuth() {
    _repository.authStateChanges.listen((User? user) async {
      _currentUser = user;

      if (user != null) {
        await _loadUserData();
      } else {
        _userData = null;
      }

      notifyListeners();
    });
  }

  /// Sign in with email and password
  Future<bool> signIn({
    required String email,
    required String password,
  }) async {
    _setLoading(true);
    _clearError();

    try {
      // Check if this is an admin login
      if (_isAdminCredentials(email, password)) {
        return await _handleAdminLogin();
      }

      // Regular user login
      final result = await _repository.signInUser(
        email: email,
        password: password,
      );

      if (result.isSuccess) {
        await _loadUserData();
        return true;
      } else {
        _setError(result.error ?? 'Login failed');
        return false;
      }
    } catch (e) {
      _setError('An unexpected error occurred');
      return false;
    } finally {
      _setLoading(false);
    }
  }

  /// Sign up new user
  Future<bool> signUp({
    required String email,
    required String password,
    required String fullName,
    required String role,
  }) async {
    _setLoading(true);
    _clearError();

    try {
      final result = await _repository.createUser(
        email: email,
        password: password,
        fullName: fullName,
        role: role.toLowerCase(),
      );

      if (result.isSuccess) {
        await _loadUserData();
        return true;
      } else {
        _setError(result.error ?? 'Sign up failed');
        return false;
      }
    } catch (e) {
      _setError('An unexpected error occurred');
      return false;
    } finally {
      _setLoading(false);
    }
  }

  /// Handle admin login (creates virtual admin user)
  Future<bool> _handleAdminLogin() async {
    try {
      // Create virtual admin user data
      _userData = UserDataModel(
        uid: 'admin_user',
        fullName: 'Administrator',
        email: adminEmail,
        role: 'admin',
        createdAt: DateTime.now(),
        lastLoginAt: DateTime.now(),
      );

      // Create a mock Firebase user for admin
      _currentUser = FirebaseAuth.instance.currentUser; // This will be null, but we handle admin separately

      print("=== Admin Login Success ===");
      print("Admin user data created: $_userData");
      print("=========================");

      return true;
    } catch (e) {
      _setError('Admin login failed');
      return false;
    }
  }

  /// Check if credentials are admin credentials
  bool _isAdminCredentials(String email, String password) {
    final normalizedEmail = email.toLowerCase().trim();
    return normalizedEmail == adminEmail.toLowerCase() && password == adminPassword;
  }

  /// Load user data from repository
  Future<void> _loadUserData() async {
    try {
      _userData = await _repository.getUserData();
      print("=== User Data Loaded ===");
      print("User data: $_userData");
      print("User role: ${_userData?.role}");
      print("======================");
    } catch (e) {
      print("Error loading user data: $e");
    }
  }

  /// Sign out user
  Future<void> signOut() async {
    _setLoading(true);

    try {
      // Handle admin logout
      if (_userData?.uid == 'admin_user') {
        _currentUser = null;
        _userData = null;
      } else {
        await _repository.signOutUser();
      }
    } catch (e) {
      _setError('Sign out failed');
    } finally {
      _setLoading(false);
    }
  }

  /// Clear error
  void clearError() {
    _error = null;
    notifyListeners();
  }

  /// Set loading state
  void _setLoading(bool loading) {
    _isLoading = loading;
    notifyListeners();
  }

  /// Set error message
  void _setError(String error) {
    _error = error;
    notifyListeners();
  }

  /// Clear error message
  void _clearError() {
    _error = null;
  }
}