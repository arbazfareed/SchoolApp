// lib/data/repositories/announcement_repository.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:school_system/data/models/announcement_model.dart';

/// Announcement repository with singleton pattern for Firebase operations
/// Handles all announcement-related data operations with caching
class AnnouncementRepository {
  static final AnnouncementRepository _instance = AnnouncementRepository._internal();
  factory AnnouncementRepository() => _instance;
  AnnouncementRepository._internal();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Cache for better performance
  List<AnnouncementModel>? _cachedAnnouncements;
  DateTime? _lastCacheUpdate;
  static const Duration _cacheExpiration = Duration(minutes: 5);

  /// Get all announcements with caching
  Future<List<AnnouncementModel>> getAllAnnouncements() async {
    try {
      print("📢 AnnouncementRepository: Getting all announcements");

      // Return cached data if valid
      if (_isCacheValid() && _cachedAnnouncements != null) {
        print("📋 AnnouncementRepository: Returning cached announcements (${_cachedAnnouncements!.length})");
        return _cachedAnnouncements!;
      }

      // Fetch from Firestore
      final querySnapshot = await _firestore
          .collection('announcements')
          .where('isActive', isEqualTo: true)
          .orderBy('createdAt', descending: true)
          .get();

      final announcements = querySnapshot.docs
          .map((doc) => AnnouncementModel.fromFirestore(doc))
          .toList();

      // Cache the results
      _cacheAnnouncements(announcements);

      print("✅ AnnouncementRepository: Loaded ${announcements.length} announcements from Firestore");
      return announcements;
    } catch (e) {
      print("❌ AnnouncementRepository: Error getting announcements: $e");
      return _cachedAnnouncements ?? [];
    }
  }

  /// Get recent announcements (for dashboard)
  Future<List<AnnouncementModel>> getRecentAnnouncements({int limit = 5}) async {
    try {
      print("📢 AnnouncementRepository: Getting recent announcements (limit: $limit)");

      final querySnapshot = await _firestore
          .collection('announcements')
          .where('isActive', isEqualTo: true)
          .orderBy('createdAt', descending: true)
          .limit(limit)
          .get();

      final announcements = querySnapshot.docs
          .map((doc) => AnnouncementModel.fromFirestore(doc))
          .toList();

      print("✅ AnnouncementRepository: Loaded ${announcements.length} recent announcements");
      return announcements;
    } catch (e) {
      print("❌ AnnouncementRepository: Error getting recent announcements: $e");
      return [];
    }
  }

  /// Get announcements by audience
  Future<List<AnnouncementModel>> getAnnouncementsByAudience(String audience) async {
    try {
      print("📢 AnnouncementRepository: Getting announcements for audience: $audience");

      Query query = _firestore
          .collection('announcements')
          .where('isActive', isEqualTo: true)
          .orderBy('createdAt', descending: true);

      // Add audience filter if not 'all'
      if (audience.toLowerCase() != 'all') {
        query = query.where('audience', whereIn: [audience.toLowerCase(), 'all']);
      }

      final querySnapshot = await query.get();

      final announcements = querySnapshot.docs
          .map((doc) => AnnouncementModel.fromFirestore(doc))
          .toList();

      print("✅ AnnouncementRepository: Found ${announcements.length} announcements for $audience");
      return announcements;
    } catch (e) {
      print("❌ AnnouncementRepository: Error getting announcements by audience: $e");
      return [];
    }
  }

  /// Get announcement by ID
  Future<AnnouncementModel?> getAnnouncementById(String announcementId) async {
    try {
      print("🔍 AnnouncementRepository: Getting announcement by ID: $announcementId");

      final doc = await _firestore.collection('announcements').doc(announcementId).get();

      if (doc.exists) {
        final announcement = AnnouncementModel.fromFirestore(doc);
        print("✅ AnnouncementRepository: Found announcement: ${announcement.title}");
        return announcement;
      }

      print("⚠️ AnnouncementRepository: Announcement not found with ID: $announcementId");
      return null;
    } catch (e) {
      print("❌ AnnouncementRepository: Error getting announcement by ID: $e");
      return null;
    }
  }

  /// Add new announcement
  Future<AnnouncementResult> addAnnouncement(AnnouncementModel announcement) async {
    try {
      print("➕ AnnouncementRepository: Adding new announcement: ${announcement.title}");

      // Add to Firestore
      final docRef = await _firestore.collection('announcements').add(announcement.toFirestore());

      // Create updated announcement with the document ID
      final updatedAnnouncement = announcement.copyWith();

      // Clear cache to force refresh
      _clearCache();

      print("✅ AnnouncementRepository: Announcement added successfully with ID: ${docRef.id}");
      return AnnouncementResult.success(updatedAnnouncement, 'Announcement created successfully');
    } catch (e) {
      print("❌ AnnouncementRepository: Error adding announcement: $e");
      return AnnouncementResult.error('Failed to create announcement: ${e.toString()}');
    }
  }

  /// Update existing announcement
  Future<AnnouncementResult> updateAnnouncement(String announcementId, AnnouncementModel announcement) async {
    try {
      print("📝 AnnouncementRepository: Updating announcement: $announcementId");

      // Check if announcement exists
      final existingDoc = await _firestore.collection('announcements').doc(announcementId).get();
      if (!existingDoc.exists) {
        return AnnouncementResult.error('Announcement not found');
      }

      // Update with current timestamp
      final updatedAnnouncement = announcement.copyWith(updatedAt: DateTime.now());

      await _firestore.collection('announcements').doc(announcementId).update(updatedAnnouncement.toFirestore());

      // Clear cache to force refresh
      _clearCache();

      print("✅ AnnouncementRepository: Announcement updated successfully");
      return AnnouncementResult.success(updatedAnnouncement, 'Announcement updated successfully');
    } catch (e) {
      print("❌ AnnouncementRepository: Error updating announcement: $e");
      return AnnouncementResult.error('Failed to update announcement: ${e.toString()}');
    }
  }

  /// Delete announcement (soft delete)
  Future<AnnouncementResult> deleteAnnouncement(String announcementId) async {
    try {
      print("🗑️ AnnouncementRepository: Deleting announcement: $announcementId");

      // Check if announcement exists
      final doc = await _firestore.collection('announcements').doc(announcementId).get();
      if (!doc.exists) {
        return AnnouncementResult.error('Announcement not found');
      }

      // Soft delete by setting isActive to false
      await _firestore.collection('announcements').doc(announcementId).update({
        'isActive': false,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      // Clear cache to force refresh
      _clearCache();

      print("✅ AnnouncementRepository: Announcement deleted successfully");
      return AnnouncementResult.success(null, 'Announcement deleted successfully');
    } catch (e) {
      print("❌ AnnouncementRepository: Error deleting announcement: $e");
      return AnnouncementResult.error('Failed to delete announcement: ${e.toString()}');
    }
  }

  /// Get urgent announcements
  Future<List<AnnouncementModel>> getUrgentAnnouncements() async {
    try {
      print("🚨 AnnouncementRepository: Getting urgent announcements");

      final querySnapshot = await _firestore
          .collection('announcements')
          .where('isActive', isEqualTo: true)
          .where('isUrgent', isEqualTo: true)
          .orderBy('createdAt', descending: true)
          .get();

      final announcements = querySnapshot.docs
          .map((doc) => AnnouncementModel.fromFirestore(doc))
          .toList();

      print("✅ AnnouncementRepository: Found ${announcements.length} urgent announcements");
      return announcements;
    } catch (e) {
      print("❌ AnnouncementRepository: Error getting urgent announcements: $e");
      return [];
    }
  }

  /// Cache announcements data
  void _cacheAnnouncements(List<AnnouncementModel> announcements) {
    _cachedAnnouncements = announcements;
    _lastCacheUpdate = DateTime.now();
    print("💾 AnnouncementRepository: Cached ${announcements.length} announcements");
  }

  /// Check if cache is still valid
  bool _isCacheValid() {
    return _lastCacheUpdate != null &&
        DateTime.now().difference(_lastCacheUpdate!) < _cacheExpiration;
  }

  /// Clear cache
  void _clearCache() {
    _cachedAnnouncements = null;
    _lastCacheUpdate = null;
    print("🗑️ AnnouncementRepository: Cache cleared");
  }

  /// Get stream of announcements for real-time updates
  Stream<List<AnnouncementModel>> getAnnouncementsStream() {
    print("🔄 AnnouncementRepository: Starting announcements stream");

    return _firestore
        .collection('announcements')
        .where('isActive', isEqualTo: true)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) {
      final announcements = snapshot.docs
          .map((doc) => AnnouncementModel.fromFirestore(doc))
          .toList();

      // Update cache with stream data
      _cacheAnnouncements(announcements);

      return announcements;
    });
  }
}

/// Result wrapper for announcement operations
class AnnouncementResult {
  final bool isSuccess;
  final AnnouncementModel? announcement;
  final String message;

  AnnouncementResult._(this.isSuccess, this.announcement, this.message);

  factory AnnouncementResult.success(AnnouncementModel? announcement, String message) =>
      AnnouncementResult._(true, announcement, message);

  factory AnnouncementResult.error(String message) =>
      AnnouncementResult._(false, null, message);
}