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
  bool _isAdminUser = false; // Track admin status separately

  // Admin credentials - Simple password as requested
  static const String adminEmail = "admin@schoolapp.com";
  static const String adminPassword = "admin123"; // Simplified password

  // Getters
  bool get isLoading => _isLoading;
  String? get error => _error;
  UserDataModel? get userData => _userData;
  bool get isAuthenticated => _currentUser != null || _isAdminUser; // Fixed logic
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
        _isAdminUser = false; // Reset admin flag for Firebase users
      } else {
        _userData = null;
        // Don't reset _isAdminUser here - admin might still be logged in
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
      print("=== Sign In Attempt ===");
      print("Email: $email");
      print("Is Admin Credentials: ${_isAdminCredentials(email, password)}");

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
        _isAdminUser = false;
        print("✅ Regular user login successful");
        return true;
      } else {
        _setError(result.error ?? 'Login failed');
        return false;
      }
    } catch (e) {
      print("❌ Login error: $e");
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
      // Prevent admin signup through regular flow
      if (_isAdminCredentials(email, password)) {
        _setError('Admin account already exists. Use login instead.');
        return false;
      }

      final result = await _repository.createUser(
        email: email,
        password: password,
        fullName: fullName,
        role: role.toLowerCase(),
      );

      if (result.isSuccess) {
        await _loadUserData();
        _isAdminUser = false;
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
      print("🔐 Handling admin login");

      // Create virtual admin user data
      _userData = UserDataModel(
        uid: 'admin_user',
        fullName: 'Administrator',
        email: adminEmail,
        role: 'admin',
        createdAt: DateTime.now(),
        lastLoginAt: DateTime.now(),
      );

      // Set admin flag
      _isAdminUser = true;
      _currentUser = null; // No Firebase user for admin

      print("✅ Admin login successful");
      print("Admin user data: $_userData");
      print("Is authenticated: $isAuthenticated");

      return true;
    } catch (e) {
      print("❌ Admin login failed: $e");
      _setError('Admin login failed');
      return false;
    }
  }

  /// Check if credentials are admin credentials
  bool _isAdminCredentials(String email, String password) {
    final normalizedEmail = email.toLowerCase().trim();
    final result = normalizedEmail == adminEmail.toLowerCase() && password == adminPassword;

    print("=== Admin Credentials Check ===");
    print("Input email: '$normalizedEmail'");
    print("Admin email: '${adminEmail.toLowerCase()}'");
    print("Input password: '$password'");
    print("Admin password: '$adminPassword'");
    print("Result: $result");
    print("===============================");

    return result;
  }

  /// Load user data from repository
  Future<void> _loadUserData() async {
    try {
      _userData = await _repository.getUserData();
      print("=== User Data Loaded ===");
      print("User data: $_userData");
      print("User role: ${_userData?.role}");
      print("Is admin user flag: $_isAdminUser");
      print("======================");
    } catch (e) {
      print("❌ Error loading user data: $e");
    }
  }

  /// Sign out user
  Future<void> signOut() async {
    _setLoading(true);

    try {
      print("🚪 Signing out user");

      // Handle admin logout
      if (_isAdminUser) {
        print("📱 Admin logout");
        _currentUser = null;
        _userData = null;
        _isAdminUser = false;
      } else {
        print("📱 Regular user logout");
        await _repository.signOutUser();
        _isAdminUser = false;
      }

      print("✅ Logout successful");
    } catch (e) {
      print("❌ Logout error: $e");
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
    print("❌ AuthViewModel Error: $error");
    notifyListeners();
  }

  /// Clear error message
  void _clearError() {
    _error = null;
  }
}