// lib/data/models/user_data_model.dart
import 'package:cloud_firestore/cloud_firestore.dart';

/// User data model for better data management and performance
/// Separates data structure from Firebase document structure
class UserDataModel {
  final String uid;
  final String fullName;
  final String email;
  final String role;
  final DateTime createdAt;
  final DateTime? lastLoginAt;
  final Map<String, dynamic>? additionalData;

  UserDataModel({
    required this.uid,
    required this.fullName,
    required this.email,
    required this.role,
    required this.createdAt,
    this.lastLoginAt,
    this.additionalData,
  });

  /// Create UserDataModel from Firestore document
  factory UserDataModel.fromFirestore(DocumentSnapshot doc) {
    final raw = doc.data();
    if (raw is! Map<String, dynamic>) {
      throw const FormatException('User profile document is not a valid map.');
    }

    String requiredString(String field) {
      final value = raw[field];
      if (value is String) return value;
      throw FormatException('User profile field "$field" is missing or not a string.');
    }

    DateTime parseCreatedAt() {
      final value = raw['createdAt'];
      if (value is Timestamp) return value.toDate();
      if (value is DateTime) return value;
      // Older/admin-provisioned profiles may omit createdAt. Keep profile
      // authentication usable and use a neutral fallback for this optional metadata.
      return DateTime.fromMillisecondsSinceEpoch(0, isUtc: true);
    }

    DateTime? parseLastLoginAt() {
      final value = raw['lastLoginAt'];
      if (value == null) return null;
      if (value is Timestamp) return value.toDate();
      if (value is DateTime) return value;
      throw const FormatException('User profile lastLoginAt is invalid.');
    }

    final extra = raw['additionalData'];
    if (extra != null && extra is! Map<String, dynamic>) {
      throw const FormatException('User profile additionalData must be a map.');
    }

    final storedUid = raw['uid'];
    if (storedUid != null && storedUid is! String) {
      throw const FormatException('User profile field "uid" must be a string.');
    }

    return UserDataModel(
      // Legacy/admin-created profiles may use an auto-generated document ID.
      // Prefer their explicit Firebase Auth UID field when it is present.
      uid: (storedUid as String?)?.trim().isNotEmpty == true
          ? (storedUid as String).trim()
          : doc.id,
      fullName: requiredString('fullName'),
      email: requiredString('email'),
      role: requiredString('role'),
      createdAt: parseCreatedAt(),
      lastLoginAt: parseLastLoginAt(),
      additionalData: extra as Map<String, dynamic>?,
    );
  }

  /// Convert to Firestore document format
  Map<String, dynamic> toFirestore() {
    return {
      'fullName': fullName,
      'email': email,
      'role': role,
      'createdAt': Timestamp.fromDate(createdAt),
      'lastLoginAt': lastLoginAt != null ? Timestamp.fromDate(lastLoginAt!) : null,
      'additionalData': additionalData,
    };
  }

  /// Create copy with updated fields
  UserDataModel copyWith({
    String? fullName,
    String? email,
    String? role,
    DateTime? lastLoginAt,
    Map<String, dynamic>? additionalData,
  }) {
    return UserDataModel(
      uid: uid,
      fullName: fullName ?? this.fullName,
      email: email ?? this.email,
      role: role ?? this.role,
      createdAt: createdAt,
      lastLoginAt: lastLoginAt ?? this.lastLoginAt,
      additionalData: additionalData ?? this.additionalData,
    );
  }

  /// Get user initials for display
  String get initials {
    final words = fullName.trim().split(' ');
    if (words.length >= 2) {
      return '${words.first[0]}${words.last[0]}'.toUpperCase();
    }
    return fullName.isNotEmpty ? fullName[0].toUpperCase() : 'U';
  }

  /// Get role color for UI
  String get roleColor {
    switch (role.toLowerCase()) {
      case 'admin':
        return 'red';
      case 'teacher':
        return 'blue';
      case 'student':
        return 'green';
      default:
        return 'grey';
    }
  }

  /// Check if user is admin
  bool get isAdmin => role.toLowerCase() == 'admin';

  /// Check if user is teacher
  bool get isTeacher => role.toLowerCase() == 'teacher';

  /// Check if user is student
  bool get isStudent => role.toLowerCase() == 'student';

  @override
  String toString() {
    return 'UserDataModel{uid: $uid, fullName: $fullName, email: $email, role: $role}';
  }
}