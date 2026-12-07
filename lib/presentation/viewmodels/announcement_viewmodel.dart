// lib/presentation/viewmodels/announcement_viewmodel.dart
import 'package:flutter/material.dart';
import 'package:school_system/data/models/announcement_model.dart';
import 'package:school_system/data/repositories/announcement_repository.dart';

/// Announcement ViewModel for managing announcement-related UI state and operations
/// Handles form validation, data operations, and state management
class AnnouncementViewModel extends ChangeNotifier {
  final AnnouncementRepository _repository = AnnouncementRepository();

  // Form controllers
  final TextEditingController titleController = TextEditingController();
  final TextEditingController messageController = TextEditingController();

  // Form state
  String selectedAudience = 'All';
  bool isUrgent = false;

  // State management
  bool _isLoading = false;
  bool _isSaving = false;
  String? _error;
  String? _successMessage;
  List<AnnouncementModel> _announcements = [];
  List<AnnouncementModel> _recentAnnouncements = [];
  bool _isLoadingRecentAnnouncements = false;
  String? _recentAnnouncementsError;
  AnnouncementModel? _currentAnnouncement;
  bool _isEditMode = false;
  String? _editingAnnouncementId;

  // Available options
  final List<String> audienceOptions = ['All', 'Students', 'Teachers', 'Parents'];

  // Getters
  bool get isLoading => _isLoading;
  bool get isSaving => _isSaving;
  String? get error => _error;
  String? get successMessage => _successMessage;
  List<AnnouncementModel> get announcements => _announcements;
  List<AnnouncementModel> get recentAnnouncements => _recentAnnouncements;
  bool get isLoadingRecentAnnouncements => _isLoadingRecentAnnouncements;
  String? get recentAnnouncementsError => _recentAnnouncementsError;
  AnnouncementModel? get currentAnnouncement => _currentAnnouncement;
  bool get isEditMode => _isEditMode;
  bool get isFormValid => _validateForm();

  AnnouncementViewModel() {
    _initializeData();
  }

  /// Initialize data on startup
  void _initializeData() {
    print("📋 AnnouncementViewModel: Initializing data");
    loadAnnouncements();
    loadRecentAnnouncements();
  }

  /// Load all announcements
  Future<void> loadAnnouncements() async {
    print("📥 AnnouncementViewModel: Loading announcements");
    _setLoading(true);
    _clearMessages();

    try {
      _announcements = await _repository.getAllAnnouncements();
      print("✅ AnnouncementViewModel: Loaded ${_announcements.length} announcements");
      notifyListeners();
    } catch (e) {
      print("❌ AnnouncementViewModel: Error loading announcements: $e");
      _setError('Failed to load announcements: ${e.toString()}');
    } finally {
      _setLoading(false);
    }
  }

  /// Load recent announcements for dashboard
  Future<void> loadRecentAnnouncements({int limit = 5, String audience = 'teachers'}) async {
    print("📥 AnnouncementViewModel: Loading recent announcements (limit: $limit, audience: $audience)");
    _isLoadingRecentAnnouncements = true;
    _recentAnnouncementsError = null;
    notifyListeners();

    try {
      final items = await _repository.getRecentAnnouncements(limit: limit, audience: audience);
      _recentAnnouncements = items;
    } catch (e) {
      print("❌ AnnouncementViewModel: Error loading recent announcements: $e");
      _recentAnnouncementsError = 'Unable to load announcements. Check your connection and retry.';
    } finally {
      _isLoadingRecentAnnouncements = false;
      notifyListeners();
    }
  }

  /// Load announcement for editing
  Future<void> loadAnnouncementForEditing(String announcementId) async {
    print("🔍 AnnouncementViewModel: Loading announcement for editing: $announcementId");
    _setLoading(true);
    _clearMessages();

    try {
      _currentAnnouncement = await _repository.getAnnouncementById(announcementId);

      if (_currentAnnouncement != null) {
        _populateFormWithAnnouncement(_currentAnnouncement!);
        _isEditMode = true;
        _editingAnnouncementId = announcementId;
        print("✅ AnnouncementViewModel: Announcement loaded for editing: ${_currentAnnouncement!.title}");
      } else {
        _setError('Announcement not found');
      }
    } catch (e) {
      print("❌ AnnouncementViewModel: Error loading announcement for editing: $e");
      _setError('Failed to load announcement: ${e.toString()}');
    } finally {
      _setLoading(false);
    }
  }

  /// Save announcement (add or update)
  Future<bool> saveAnnouncement({
    required String authorId,
    required String authorName,
  }) async {
    if (!_validateForm()) {
      _setError('Please fill all required fields');
      return false;
    }

    print("💾 AnnouncementViewModel: Saving announcement (Edit mode: $_isEditMode)");
    _setSaving(true);
    _clearMessages();

    try {
      final announcement = AnnouncementModel(
        id: _editingAnnouncementId ?? '',
        title: titleController.text.trim(),
        message: messageController.text.trim(),
        audience: selectedAudience.toLowerCase(),
        isUrgent: isUrgent,
        authorId: authorId,
        authorName: authorName,
        createdAt: DateTime.now(),
        updatedAt: _isEditMode ? DateTime.now() : null,
      );

      AnnouncementResult result;
      if (_isEditMode && _editingAnnouncementId != null) {
        result = await _repository.updateAnnouncement(_editingAnnouncementId!, announcement);
      } else {
        result = await _repository.addAnnouncement(announcement);
      }

      if (result.isSuccess) {
        _setSuccessMessage(result.message);
        _clearForm();
        await loadAnnouncements(); // Refresh the list
        await loadRecentAnnouncements(); // Refresh recent list
        print("✅ AnnouncementViewModel: Announcement saved successfully");
        return true;
      } else {
        _setError(result.message);
        return false;
      }
    } catch (e) {
      print("❌ AnnouncementViewModel: Error saving announcement: $e");
      _setError('Failed to save announcement: ${e.toString()}');
      return false;
    } finally {
      _setSaving(false);
    }
  }

  /// Delete announcement
  Future<bool> deleteAnnouncement(String announcementId) async {
    print("🗑️ AnnouncementViewModel: Deleting announcement: $announcementId");
    _setLoading(true);
    _clearMessages();

    try {
      final result = await _repository.deleteAnnouncement(announcementId);

      if (result.isSuccess) {
        _setSuccessMessage(result.message);
        await loadAnnouncements(); // Refresh the list
        await loadRecentAnnouncements(); // Refresh recent list
        if (_editingAnnouncementId == announcementId) {
          _clearForm(); // Clear form if we were editing this announcement
        }
        print("✅ AnnouncementViewModel: Announcement deleted successfully");
        return true;
      } else {
        _setError(result.message);
        return false;
      }
    } catch (e) {
      print("❌ AnnouncementViewModel: Error deleting announcement: $e");
      _setError('Failed to delete announcement: ${e.toString()}');
      return false;
    } finally {
      _setLoading(false);
    }
  }

  /// Get announcements by audience
  Future<List<AnnouncementModel>> getAnnouncementsByAudience(String audience) async {
    print("🔍 AnnouncementViewModel: Getting announcements for $audience");

    try {
      return await _repository.getAnnouncementsByAudience(audience);
    } catch (e) {
      print("❌ AnnouncementViewModel: Error getting announcements by audience: $e");
      return [];
    }
  }

  /// Get urgent announcements
  Future<List<AnnouncementModel>> getUrgentAnnouncements() async {
    print("🚨 AnnouncementViewModel: Getting urgent announcements");

    try {
      return await _repository.getUrgentAnnouncements();
    } catch (e) {
      print("❌ AnnouncementViewModel: Error getting urgent announcements: $e");
      return [];
    }
  }

  /// Update existing announcement
  Future<bool> updateAnnouncement(
      String announcementId, {
        required String authorId,
        required String authorName,
      }) async {
    if (!_validateForm()) {
      _setError('Please fill all required fields');
      return false;
    }

    print("📝 AnnouncementViewModel: Updating announcement: $announcementId");
    _setSaving(true);
    _clearMessages();

    try {
      final announcement = AnnouncementModel(
        id: announcementId,
        title: titleController.text.trim(),
        message: messageController.text.trim(),
        audience: selectedAudience.toLowerCase(),
        isUrgent: isUrgent,
        authorId: authorId,
        authorName: authorName,
        createdAt: DateTime.now(), // Will be ignored in update
        updatedAt: DateTime.now(),
      );

      final result = await _repository.updateAnnouncement(announcementId, announcement);

      if (result.isSuccess) {
        _setSuccessMessage(result.message);
        _clearForm();
        await loadAnnouncements(); // Refresh the list
        await loadRecentAnnouncements(); // Refresh recent list
        print("✅ AnnouncementViewModel: Announcement updated successfully");
        return true;
      } else {
        _setError(result.message);
        return false;
      }
    } catch (e) {
      print("❌ AnnouncementViewModel: Error updating announcement: $e");
      _setError('Failed to update announcement: ${e.toString()}');
      return false;
    } finally {
      _setSaving(false);
    }
  }

  /// Populate form with announcement data for editing
  void _populateFormWithAnnouncement(AnnouncementModel announcement) {
    print("📝 AnnouncementViewModel: Populating form with announcement data");

    titleController.text = announcement.title;
    messageController.text = announcement.message;
    selectedAudience = _capitalizeFirst(announcement.audience);
    isUrgent = announcement.isUrgent;

    notifyListeners();
  }

  /// Clear form and reset to add mode
  void clearForm() {
    print("🧹 AnnouncementViewModel: Clearing form");
    _clearForm();
    notifyListeners();
  }

  void _clearForm() {
    titleController.clear();
    messageController.clear();
    selectedAudience = 'All';
    isUrgent = false;
    _currentAnnouncement = null;
    _isEditMode = false;
    _editingAnnouncementId = null;
  }

  /// Form validation
  bool _validateForm() {
    return titleController.text.trim().isNotEmpty &&
        messageController.text.trim().isNotEmpty &&
        selectedAudience.isNotEmpty;
  }

  /// Notify listeners when text-controller values change so form validity updates.
  void notifyFormChanged() {
    notifyListeners();
  }

  /// Update audience selection
  void updateAudienceSelection(String? value) {
    selectedAudience = value ?? 'All';
    print("📢 AnnouncementViewModel: Audience selected: $selectedAudience");
    notifyListeners();
  }

  /// Update urgent status
  void updateUrgentStatus(bool value) {
    isUrgent = value;
    print("🚨 AnnouncementViewModel: Urgent status: $isUrgent");
    notifyListeners();
  }

  /// Search announcements
  List<AnnouncementModel> searchAnnouncements(String query) {
    if (query.isEmpty) return _announcements;

    final lowercaseQuery = query.toLowerCase();
    return _announcements.where((announcement) =>
    announcement.title.toLowerCase().contains(lowercaseQuery) ||
        announcement.message.toLowerCase().contains(lowercaseQuery) ||
        announcement.audience.toLowerCase().contains(lowercaseQuery) ||
        announcement.authorName.toLowerCase().contains(lowercaseQuery)
    ).toList();
  }

  /// Filter announcements by audience
  List<AnnouncementModel> filterAnnouncementsByAudience(String audience) {
    if (audience.toLowerCase() == 'all') return _announcements;

    return _announcements.where((announcement) =>
    announcement.audience.toLowerCase() == audience.toLowerCase() ||
        announcement.audience.toLowerCase() == 'all'
    ).toList();
  }

  /// Clear messages
  void clearMessages() {
    _clearMessages();
    notifyListeners();
  }

  void _clearMessages() {
    _error = null;
    _successMessage = null;
  }

  /// Set loading state
  void _setLoading(bool loading) {
    _isLoading = loading;
    notifyListeners();
  }

  /// Set saving state
  void _setSaving(bool saving) {
    _isSaving = saving;
    notifyListeners();
  }

  /// Set error message
  void _setError(String message) {
    _error = message;
    print("❌ AnnouncementViewModel: Error set: $message");
    notifyListeners();
  }

  /// Set success message
  void _setSuccessMessage(String message) {
    _successMessage = message;
    print("✅ AnnouncementViewModel: Success message set: $message");
    notifyListeners();
  }

  /// Capitalize first letter
  String _capitalizeFirst(String text) {
    if (text.isEmpty) return text;
    return text[0].toUpperCase() + text.substring(1).toLowerCase();
  }

  @override
  void dispose() {
    print("🧹 AnnouncementViewModel: Disposing resources");
    titleController.dispose();
    messageController.dispose();
    super.dispose();
  }
}