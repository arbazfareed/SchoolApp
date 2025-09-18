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
    final data = doc.data() as Map<String, dynamic>;

    return UserDataModel(
      uid: doc.id,
      fullName: data['fullName'] ?? '',
      email: data['email'] ?? '',
      role: data['role'] ?? 'student',
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      lastLoginAt: (data['lastLoginAt'] as Timestamp?)?.toDate(),
      additionalData: data['additionalData'] as Map<String, dynamic>?,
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