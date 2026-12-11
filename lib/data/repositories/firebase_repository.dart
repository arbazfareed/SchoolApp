// lib/data/repositories/firebase_repository.dart
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:school_system/data/models/user_data_model.dart';
import 'package:school_system/data/repositories/auth_repository.dart';

export 'package:school_system/data/repositories/auth_repository.dart' show AuthResult;

/// Firebase repository with singleton pattern
/// Separates data fetching from data display for better performance
class FirebaseRepository implements AuthRepository {
  static final FirebaseRepository _instance = FirebaseRepository._internal();
  factory FirebaseRepository() => _instance;
  FirebaseRepository._internal();

  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Cached data for better performance
  UserDataModel? _cachedUserData;
  String? _cachedUserRole;
  DateTime? _lastCacheUpdate;
  String? _cachedUid;

  // Cache duration (5 minutes)
  static const Duration _cacheExpiration = Duration(minutes: 5);

  /// Get current user stream
  Stream<User?> get authStateChanges => _auth.authStateChanges();

  /// Get current user
  User? get currentUser => _auth.currentUser;

  /// Create user account
  Future<AuthResult> createUser({
    required String email,
    required String password,
    required String fullName,
    required String role,
  }) async {
    if (role.trim().toLowerCase() != 'student') {
      return AuthResult.error(
        'Public sign-up is limited to student accounts. Teacher accounts must be created by an administrator.',
      );
    }
    try {
      final userCredential = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );

      final user = userCredential.user;
      if (user != null) {
        await user.updateDisplayName(fullName);

        // Save user data
        final userData = UserDataModel(
          uid: user.uid,
          fullName: fullName,
          email: email,
          role: role,
          createdAt: DateTime.now(),
        );

        await _saveUserData(userData);
        _cacheUserData(userData);

        return AuthResult.success(user);
      }

      return AuthResult.error('User creation failed');
    } on FirebaseAuthException catch (e) {
      return AuthResult.error(_getAuthErrorMessage(e.code));
    } catch (e) {
      return AuthResult.error('Account creation failed unexpectedly: $e');
    }
  }

  /// Sign in user
  Future<AuthResult> signInUser({
    required String email,
    required String password,
  }) async {
    try {
      final userCredential = await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );

      // Profile loading/verification is owned by AuthViewModel. Do not perform
      // a second cache-backed read here; it can race with the server read.
      return AuthResult.success(userCredential.user);
    } on FirebaseAuthException catch (e) {
      return AuthResult.error(_getAuthErrorMessage(e.code));
    } catch (e) {
      return AuthResult.error('Sign-in operation failed unexpectedly: $e');
    }
  }

  /// Send password reset email through Firebase Authentication.
  Future<void> sendPasswordResetEmail(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email.trim());
    } on FirebaseAuthException catch (e) {
      throw Exception(_getAuthErrorMessage(e.code));
    }
  }

  /// Send password reset email through Firebase Authentication.
  Future<void> sendPasswordResetEmail(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email.trim());
    } on FirebaseAuthException catch (e) {
      throw Exception(_getAuthErrorMessage(e.code));
    }
  }

  /// Sign out user
  Future<void> signOutUser() async {
    _clearCache();
    await _auth.signOut();
  }

  /// Get user data (with caching for performance)
  Future<UserDataModel?> getUserData() async {
    final user = currentUser;
    if (user == null) return null;

    // Return cached data if still valid
    if (_isCacheValid(user.uid) && _cachedUserData != null && _cachedUserData!.uid == user.uid) {
      return _cachedUserData;
    }

    return await _loadAndCacheUserData();
  }

  /// Force a fresh server-side profile read for a specific authenticated UID.
  /// Avoids stale cache and makes Firestore errors available to auth diagnostics.
  Future<UserDataModel?> fetchUserProfile(String uid) async {
    final users = _firestore.collection('users');
    final doc = await users.doc(uid).get(
      const GetOptions(source: Source.server),
    );

    // Preferred schema: users/{authUid}. Keep this direct lookup first.
    if (doc.exists) {
      final data = UserDataModel.fromFirestore(doc);
      if (data.uid != uid) return null;
      _cacheUserData(data);
      return data;
    }

    // Backward compatibility for admin-provisioned profiles whose document
    // ID was auto-generated but whose data contains the Firebase Auth UID.
    final matchingProfiles = await users
        .where('uid', isEqualTo: uid)
        .limit(1)
        .get(const GetOptions(source: Source.server));
    if (matchingProfiles.docs.isEmpty) return null;

    final data = UserDataModel.fromFirestore(matchingProfiles.docs.first);
    if (data.uid != uid) return null;
    _cacheUserData(data);
    return data;
  }

  /// Get user role (with caching)
  Future<String?> getUserRole() async {
    // Return cached role if still valid
    if (_isCacheValid(currentUser?.uid) && _cachedUserRole != null) {
      return _cachedUserRole;
    }

    final userData = await getUserData();
    return userData?.role;
  }

  /// Load and cache user data
  Future<UserDataModel?> _loadAndCacheUserData() async {
    final user = currentUser;
    if (user == null) return null;

    try {
      final doc = await _firestore.collection('users').doc(user.uid).get();

      if (doc.exists) {
        final userData = UserDataModel.fromFirestore(doc);
        _cacheUserData(userData);
        return userData;
      }
    } catch (e) {
      // Log error but don't throw
      print('Error loading user data: $e');
    }

    return null;
  }

  /// Save user data to Firestore
  Future<void> _saveUserData(UserDataModel userData) async {
    await _firestore.collection('users').doc(userData.uid).set(userData.toFirestore());
  }

  /// Cache user data
  void _cacheUserData(UserDataModel userData) {
    _cachedUserData = userData;
    _cachedUserRole = userData.role;
    _lastCacheUpdate = DateTime.now();
    _cachedUid = userData.uid;
  }

  /// Check if cache is still valid
  bool _isCacheValid(String? uid) {
    return uid != null && _cachedUid == uid && _lastCacheUpdate != null &&
        DateTime.now().difference(_lastCacheUpdate!) < _cacheExpiration;
  }

  /// Clear all cached data
  void _clearCache() {
    _cachedUserData = null;
    _cachedUserRole = null;
    _lastCacheUpdate = null;
    _cachedUid = null;
  }

  /// Convert Firebase error codes to user-friendly messages
  String _getAuthErrorMessage(String code) {
    switch (code) {
      case 'weak-password':
        return 'Password is too weak';
      case 'email-already-in-use':
        return 'Email is already registered';
      case 'invalid-email':
        return 'Invalid email address';
      case 'user-not-found':
        return 'No user found with this email';
      case 'wrong-password':
      case 'invalid-credential':
        return 'Email or password is incorrect. Verify the account password in Firebase Authentication.';
      case 'user-disabled':
        return 'This account has been disabled in Firebase Authentication.';
      case 'operation-not-allowed':
        return 'Email/password sign-in is disabled for this Firebase project.';
      case 'network-request-failed':
        return 'Network connection failed. Check your internet connection and try again.';
      case 'too-many-requests':
        return 'Too many attempts. Please try again later';
      default:
        return 'Authentication failed ($code). Check Firebase Authentication settings and account status.';
    }
  }
}
