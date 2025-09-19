// lib/data/models/announcement_model.dart
import 'package:cloud_firestore/cloud_firestore.dart';

/// Announcement data model for managing school announcements
class AnnouncementModel {
  final String id;
  final String title;
  final String message;
  final String audience; // 'all', 'students', 'teachers', 'parents'
  final bool isUrgent;
  final String authorId;
  final String authorName;
  final DateTime createdAt;
  final DateTime? updatedAt;
  final bool isActive;
  final Map<String, dynamic>? additionalData;

  AnnouncementModel({
    required this.id,
    required this.title,
    required this.message,
    required this.audience,
    required this.isUrgent,
    required this.authorId,
    required this.authorName,
    required this.createdAt,
    this.updatedAt,
    this.isActive = true,
    this.additionalData,
  });

  /// Create from Firestore document
  factory AnnouncementModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;

    return AnnouncementModel(
      id: doc.id,
      title: data['title'] ?? '',
      message: data['message'] ?? '',
      audience: data['audience'] ?? 'all',
      isUrgent: data['isUrgent'] ?? false,
      authorId: data['authorId'] ?? '',
      authorName: data['authorName'] ?? '',
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      updatedAt: (data['updatedAt'] as Timestamp?)?.toDate(),
      isActive: data['isActive'] ?? true,
      additionalData: data['additionalData'] as Map<String, dynamic>?,
    );
  }

  /// Convert to Firestore format
  Map<String, dynamic> toFirestore() {
    return {
      'title': title,
      'message': message,
      'audience': audience,
      'isUrgent': isUrgent,
      'authorId': authorId,
      'authorName': authorName,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': updatedAt != null ? Timestamp.fromDate(updatedAt!) : null,
      'isActive': isActive,
      'additionalData': additionalData,
    };
  }

  /// Copy with updated fields
  AnnouncementModel copyWith({
    String? title,
    String? message,
    String? audience,
    bool? isUrgent,
    String? authorId,
    String? authorName,
    DateTime? updatedAt,
    bool? isActive,
    Map<String, dynamic>? additionalData,
  }) {
    return AnnouncementModel(
      id: id,
      title: title ?? this.title,
      message: message ?? this.message,
      audience: audience ?? this.audience,
      isUrgent: isUrgent ?? this.isUrgent,
      authorId: authorId ?? this.authorId,
      authorName: authorName ?? this.authorName,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      isActive: isActive ?? this.isActive,
      additionalData: additionalData ?? this.additionalData,
    );
  }

  /// Get formatted time ago string
  String get timeAgo {
    final now = DateTime.now();
    final difference = now.difference(createdAt);

    if (difference.inDays > 0) {
      return '${difference.inDays} day${difference.inDays > 1 ? 's' : ''} ago';
    } else if (difference.inHours > 0) {
      return '${difference.inHours} hour${difference.inHours > 1 ? 's' : ''} ago';
    } else if (difference.inMinutes > 0) {
      return '${difference.inMinutes} minute${difference.inMinutes > 1 ? 's' : ''} ago';
    } else {
      return 'Just now';
    }
  }

  /// Get audience color for UI
  String get audienceColor {
    switch (audience.toLowerCase()) {
      case 'students':
        return 'blue';
      case 'teachers':
        return 'green';
      case 'parents':
        return 'orange';
      default:
        return 'purple';
    }
  }

  @override
  String toString() {
    return 'AnnouncementModel{id: $id, title: $title, audience: $audience, isUrgent: $isUrgent}';
  }
}