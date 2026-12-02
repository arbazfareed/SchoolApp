// lib/data/repositories/announcement_repository.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:school_system/data/models/announcement_model.dart';

/// Firestore access for the announcements collection.
class AnnouncementRepository {
  static final AnnouncementRepository _instance = AnnouncementRepository._internal();
  factory AnnouncementRepository() => _instance;
  AnnouncementRepository._internal();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  List<AnnouncementModel>? _cachedAnnouncements;
  DateTime? _allCacheUpdated;
  static const Duration _cacheExpiration = Duration(minutes: 5);

  final Map<int, List<AnnouncementModel>> _recentCache = {};
  final Map<int, DateTime> _recentCacheUpdated = {};
  final Map<String, List<AnnouncementModel>> _audienceCache = {};
  final Map<String, DateTime> _audienceCacheUpdated = {};

  bool _isFresh(DateTime? updated) =>
      updated != null && DateTime.now().difference(updated) < _cacheExpiration;

  Future<List<AnnouncementModel>> getAllAnnouncements() async {
    if (_cachedAnnouncements != null && _isFresh(_allCacheUpdated)) {
      return _cachedAnnouncements!;
    }
    try {
      final snapshot = await _firestore.collection('announcements')
          .where('isActive', isEqualTo: true)
          .orderBy('createdAt', descending: true).get();
      final items = snapshot.docs.map(AnnouncementModel.fromFirestore).toList();
      _cachedAnnouncements = items;
      _allCacheUpdated = DateTime.now();
      return items;
    } catch (e) {
      print('AnnouncementRepository: load-all failed: $e');
      return _cachedAnnouncements ?? [];
    }
  }

  Future<List<AnnouncementModel>> getRecentAnnouncements({int limit = 5}) async {
    final safeLimit = limit.clamp(1, 50).toInt();
    if (_recentCache.containsKey(safeLimit) && _isFresh(_recentCacheUpdated[safeLimit])) {
      return _recentCache[safeLimit]!;
    }
    try {
      final snapshot = await _firestore.collection('announcements')
          .where('isActive', isEqualTo: true)
          .orderBy('createdAt', descending: true)
          .limit(safeLimit).get();
      final items = snapshot.docs.map(AnnouncementModel.fromFirestore).toList();
      _recentCache[safeLimit] = items;
      _recentCacheUpdated[safeLimit] = DateTime.now();
      return items;
    } catch (e) {
      print('AnnouncementRepository: load-recent failed: $e');
      return _recentCache[safeLimit] ?? [];
    }
  }

  Future<List<AnnouncementModel>> getAnnouncementsByAudience(String audience) async {
    final normalized = audience.toLowerCase().trim();
    if (_audienceCache.containsKey(normalized) && _isFresh(_audienceCacheUpdated[normalized])) {
      return _audienceCache[normalized]!;
    }
    try {
      Query query = _firestore.collection('announcements')
          .where('isActive', isEqualTo: true)
          .orderBy('createdAt', descending: true);
      if (normalized != 'all') {
        query = query.where('audience', whereIn: [normalized, 'all']);
      }
      final snapshot = await query.get();
      final items = snapshot.docs.map(AnnouncementModel.fromFirestore).toList();
      _audienceCache[normalized] = items;
      _audienceCacheUpdated[normalized] = DateTime.now();
      return items;
    } catch (e) {
      print('AnnouncementRepository: audience query failed: $e');
      return _audienceCache[normalized] ?? [];
    }
  }

  Future<AnnouncementModel?> getAnnouncementById(String announcementId) async {
    try {
      final doc = await _firestore.collection('announcements').doc(announcementId).get();
      return doc.exists ? AnnouncementModel.fromFirestore(doc) : null;
    } catch (e) {
      print('AnnouncementRepository: get-by-id failed: $e');
      return null;
    }
  }

  Future<AnnouncementResult> addAnnouncement(AnnouncementModel announcement) async {
    try {
      final ref = await _firestore.collection('announcements').add(announcement.toFirestore());
      _clearCache();
      return AnnouncementResult.success(
        announcement.copyWith(id: ref.id),
        'Announcement created successfully',
      );
    } catch (e) {
      return AnnouncementResult.error('Failed to create announcement: $e');
    }
  }

  Future<AnnouncementResult> updateAnnouncement(
    String announcementId,
    AnnouncementModel announcement,
  ) async {
    try {
      final ref = _firestore.collection('announcements').doc(announcementId);
      final existing = await ref.get();
      if (!existing.exists) return AnnouncementResult.error('Announcement not found');

      // Keep authorId and createdAt immutable; Firestore Rules explicitly enforce this.
      final updatedAt = DateTime.now();
      await ref.update({
        'title': announcement.title,
        'message': announcement.message,
        'audience': announcement.audience,
        'isUrgent': announcement.isUrgent,
        'authorName': announcement.authorName,
        'updatedAt': Timestamp.fromDate(updatedAt),
        'isActive': announcement.isActive,
        'additionalData': announcement.additionalData,
      });
      _clearCache();
      return AnnouncementResult.success(
        announcement.copyWith(updatedAt: updatedAt),
        'Announcement updated successfully',
      );
    } catch (e) {
      return AnnouncementResult.error('Failed to update announcement: $e');
    }
  }

  Future<AnnouncementResult> deleteAnnouncement(String announcementId) async {
    try {
      final ref = _firestore.collection('announcements').doc(announcementId);
      final doc = await ref.get();
      if (!doc.exists) return AnnouncementResult.error('Announcement not found');
      await ref.update({
        'isActive': false,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      _clearCache();
      return AnnouncementResult.success(null, 'Announcement deleted successfully');
    } catch (e) {
      return AnnouncementResult.error('Failed to delete announcement: $e');
    }
  }

  Future<List<AnnouncementModel>> getUrgentAnnouncements() async {
    try {
      final snapshot = await _firestore.collection('announcements')
          .where('isActive', isEqualTo: true)
          .where('isUrgent', isEqualTo: true)
          .orderBy('createdAt', descending: true).get();
      return snapshot.docs.map(AnnouncementModel.fromFirestore).toList();
    } catch (e) {
      print('AnnouncementRepository: urgent query failed: $e');
      return [];
    }
  }

  void _clearCache() {
    _cachedAnnouncements = null;
    _allCacheUpdated = null;
    _recentCache.clear();
    _recentCacheUpdated.clear();
    _audienceCache.clear();
    _audienceCacheUpdated.clear();
  }

  Stream<List<AnnouncementModel>> getAnnouncementsStream() {
    return _firestore.collection('announcements')
        .where('isActive', isEqualTo: true)
        .orderBy('createdAt', descending: true)
        .snapshots().map((snapshot) {
      final items = snapshot.docs.map(AnnouncementModel.fromFirestore).toList();
      _cachedAnnouncements = items;
      _allCacheUpdated = DateTime.now();
      _recentCache.clear();
      _recentCacheUpdated.clear();
      _audienceCache.clear();
      _audienceCacheUpdated.clear();
      return items;
    });
  }
}

class AnnouncementResult {
  final bool isSuccess;
  final AnnouncementModel? announcement;
  final String message;
  AnnouncementResult._(this.isSuccess, this.announcement, this.message);
  factory AnnouncementResult.success(AnnouncementModel? announcement, String message) =>
      AnnouncementResult._(true, announcement, message);
  factory AnnouncementResult.error(String message) => AnnouncementResult._(false, null, message);
}
