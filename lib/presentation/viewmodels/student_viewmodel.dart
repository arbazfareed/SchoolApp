// lib/presentation/viewmodels/student_viewmodel.dart
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:school_system/data/models/student_data_model.dart';
import 'package:school_system/data/repositories/student_repository.dart';
import 'package:school_system/data/repositories/class_registry_repository.dart';

/// Student ViewModel for managing student-related UI state and operations
/// Handles form validation, data operations, and state management
class StudentViewModel extends ChangeNotifier {
  final StudentRepository _repository = StudentRepository();
  final ClassRegistryRepository _classRegistryRepository;
  StreamSubscription<Map<String, List<String>>>? _classRegistrySubscription;
  final Map<String, List<String>> _sectionsByClass = {};
  bool _isLoadingClassRegistry = true;
  String? _classRegistryError;

  // Form controllers
  final TextEditingController studentNameController = TextEditingController();
  final TextEditingController fatherNameController = TextEditingController();
  final TextEditingController rollNumberController = TextEditingController();
  final TextEditingController dateOfBirthController = TextEditingController();
  final TextEditingController addressController = TextEditingController();
  final TextEditingController phoneController = TextEditingController();

  // Dropdown selections
  String? selectedClass;
  String? selectedSection;

  // State management
  bool _isLoading = false;
  bool _isSaving = false;
  bool _isLoadingMore = false;
  bool _hasMoreStudents = false;
  String? _loadMoreError;
  DocumentSnapshot<Map<String, dynamic>>? _lastStudentDocument;
  int _studentRequestGeneration = 0;
  String? _studentClassFilter;
  String? _studentSectionFilter;
  static const int _studentPageSize = 50;
  String? _error;
  String? _successMessage;
  List<StudentDataModel> _students = [];
  StudentDataModel? _currentStudent;
  bool _isEditMode = false;
  String? _editingStudentId;

  // Available options
  final List<String> classOptions = [];
  final List<String> sectionOptions = [];

  // Getters
  bool get isLoading => _isLoading;
  bool get isSaving => _isSaving;
  bool get isLoadingMore => _isLoadingMore;
  bool get hasMoreStudents => _hasMoreStudents;
  String? get loadMoreError => _loadMoreError;
  String? get error => _error;
  String? get successMessage => _successMessage;
  List<StudentDataModel> get students => _students;
  StudentDataModel? get currentStudent => _currentStudent;
  bool get isEditMode => _isEditMode;
  bool get isFormValid => _validateForm();
  bool get isLoadingClassRegistry => _isLoadingClassRegistry;
  String? get classRegistryError => _classRegistryError;

  /// Sections configured for a selected class, including an empty list when
  /// the class has no active section configuration.
  List<String> sectionsForClass(String? className) =>
      List<String>.unmodifiable(_sectionsByClass[className] ?? const []);

  Future<List<Map<String, String>>> getAvailableStudentAuthAccounts() {
    final studentId = _editingStudentId;
    if (studentId == null || studentId.isEmpty) {
      throw StateError('Save the school student record before linking a login.');
    }
    return _repository.getAvailableStudentAuthAccounts(
      schoolStudentId: studentId,
    );
  }

  Future<bool> linkStudentAuthAccount(String authUid) async {
    final studentId = _editingStudentId;
    if (studentId == null || studentId.isEmpty) {
      _setError('Save the school student record before linking a login.');
      return false;
    }
    _setSaving(true);
    _clearMessages();
    try {
      await _repository.linkStudentAuthAccount(
        schoolStudentId: studentId,
        authUid: authUid,
      );
      _setSuccessMessage('Student login linked successfully.');
      return true;
    } catch (error) {
      _setError(error.toString().replaceFirst('Bad state: ', ''));
      return false;
    } finally {
      _setSaving(false);
    }
  }

  StudentViewModel({ClassRegistryRepository? classRegistryRepository})
      : _classRegistryRepository =
            classRegistryRepository ?? ClassRegistryRepository() {
    _classRegistrySubscription =
        _classRegistryRepository.watchActiveClasses().listen(
      _applyClassRegistry,
      onError: (Object error) {
        _isLoadingClassRegistry = false;
        _classRegistryError =
            'Unable to load classes and sections. Check admin access and connection.';
        notifyListeners();
      },
    );
  }

  void _applyClassRegistry(Map<String, List<String>> registry) {
    _sectionsByClass
      ..clear()
      ..addAll(registry);
    classOptions
      ..clear()
      ..addAll(registry.keys.toList()..sort());
    final preserveLegacyClass = _isEditMode &&
        _currentStudent != null &&
        selectedClass == _currentStudent!.studentClass;
    if (selectedClass != null && !classOptions.contains(selectedClass)) {
      if (preserveLegacyClass) {
        classOptions.add(selectedClass!);
      } else {
        selectedClass = null;
        selectedSection = null;
      }
    }
    sectionOptions
      ..clear()
      ..addAll(selectedClass == null
          ? <String>[]
          : List<String>.from(_sectionsByClass[selectedClass] ?? const []));
    final preserveLegacySection = _isEditMode &&
        _currentStudent != null &&
        selectedSection == _currentStudent!.section;
    if (selectedSection != null && !sectionOptions.contains(selectedSection)) {
      if (preserveLegacySection) {
        sectionOptions.add(selectedSection!);
        sectionOptions.sort();
      } else {
        selectedSection = null;
      }
    }
    _isLoadingClassRegistry = false;
    _classRegistryError = null;
    notifyListeners();
  }

  /// Loads the first bounded page. Older requests cannot overwrite a refresh.
  Future<void> loadStudents({String? studentClass, String? studentSection}) async {
    final request = ++_studentRequestGeneration;
    _studentClassFilter = studentClass?.trim().isNotEmpty == true
        ? studentClass!.trim()
        : null;
    _studentSectionFilter = studentSection?.trim().isNotEmpty == true
        ? studentSection!.trim()
        : null;
    if (_studentSectionFilter != null && _studentClassFilter == null) {
      _studentSectionFilter = null;
    }
    _setLoading(true);
    _isLoadingMore = false;
    _hasMoreStudents = false;
    _lastStudentDocument = null;
    _loadMoreError = null;
    _students = [];
    _clearMessages();
    notifyListeners();
    try {
      final page = await _repository.getStudentsPage(
        pageSize: _studentPageSize,
        studentClass: _studentClassFilter,
        studentSection: _studentSectionFilter,
      );
      if (request != _studentRequestGeneration) return;
      _students = page.students;
      _lastStudentDocument = page.lastDocument;
      _hasMoreStudents = page.hasMore;
      notifyListeners();
    } catch (e) {
      if (request != _studentRequestGeneration) return;
      _setError('Failed to load students: ${e.toString()}');
    } finally {
      if (request == _studentRequestGeneration) _setLoading(false);
    }
  }

  /// Appends the next page without replacing already displayed records.
  Future<void> loadMoreStudents() async {
    if (_isLoading || _isLoadingMore || !_hasMoreStudents ||
        _lastStudentDocument == null) return;
    final request = _studentRequestGeneration;
    _isLoadingMore = true;
    _loadMoreError = null;
    notifyListeners();
    try {
      final page = await _repository.getStudentsPage(
        startAfter: _lastStudentDocument,
        pageSize: _studentPageSize,
        studentClass: _studentClassFilter,
        studentSection: _studentSectionFilter,
      );
      if (request != _studentRequestGeneration) return;
      final existingIds = _students.map((student) => student.uid).toSet();
      _students = [
        ..._students,
        ...page.students.where((student) => existingIds.add(student.uid)),
      ];
      _lastStudentDocument = page.lastDocument;
      _hasMoreStudents = page.hasMore;
      notifyListeners();
    } catch (_) {
      if (request != _studentRequestGeneration) return;
      _loadMoreError = 'Could not load more students. Please try again.';
      notifyListeners();
    } finally {
      if (request == _studentRequestGeneration) {
        _isLoadingMore = false;
        notifyListeners();
      }
    }
  }

  /// Load student for editing
  Future<void> loadStudentForEditing(String studentId) async {
    print("📝 StudentViewModel: Loading student for editing: $studentId");
    _setLoading(true);
    _clearMessages();

    try {
      _currentStudent = await _repository.getStudentById(studentId);

      if (_currentStudent != null) {
        // Set edit identity before populating so an early registry snapshot
        // can preserve this record's legacy class/section values.
        _isEditMode = true;
        _editingStudentId = studentId;
        _populateFormWithStudent(_currentStudent!);
        print("✅ StudentViewModel: Student loaded for editing: ${_currentStudent!.fullName}");
      } else {
        _setError('Student not found');
      }
    } catch (e) {
      print("❌ StudentViewModel: Error loading student for editing: $e");
      _setError('Failed to load student: ${e.toString()}');
    } finally {
      _setLoading(false);
    }
  }

  /// Save student (add or update)
  Future<bool> saveStudent() async {
    if (!_validateForm()) {
      _setError('Please fill all required fields correctly');
      return false;
    }

    print("💾 StudentViewModel: Saving student (Edit mode: $_isEditMode)");
    _setSaving(true);
    _clearMessages();

    try {
      final student = StudentDataModel(
        uid: _editingStudentId ?? '',
        fullName: studentNameController.text.trim(),
        email: '', // Will be filled from user data if needed
        rollNumber: rollNumberController.text.trim(),
        studentClass: selectedClass!,
        section: selectedSection!,
        attendancePercent: 0.0, // Default value
        additionalData: {
          'fatherName': fatherNameController.text.trim(),
          'dateOfBirth': dateOfBirthController.text.trim(),
          'address': addressController.text.trim(),
          'phone': phoneController.text.trim(),
        },
        createdAt: _isEditMode && _currentStudent != null ? _currentStudent!.createdAt : DateTime.now(),
        lastUpdated: _isEditMode ? DateTime.now() : null,
      );

      StudentResult result;
      if (_isEditMode && _editingStudentId != null) {
        result = await _repository.updateStudent(_editingStudentId!, student);
      } else {
        result = await _repository.addStudent(student);
      }

      if (result.isSuccess) {
        _setSuccessMessage(result.message);
        _clearForm();
        await loadStudents(); // Refresh the list
        print("✅ StudentViewModel: Student saved successfully");
        return true;
      } else {
        _setError(result.message);
        return false;
      }
    } catch (e) {
      print("❌ StudentViewModel: Error saving student: $e");
      _setError('Failed to save student: ${e.toString()}');
      return false;
    } finally {
      _setSaving(false);
    }
  }

  /// Delete student
  Future<bool> deleteStudent(String studentId) async {
    print("🗑️ StudentViewModel: Deleting student: $studentId");
    _setLoading(true);
    _clearMessages();

    try {
      final result = await _repository.deleteStudent(studentId);

      if (result.isSuccess) {
        _setSuccessMessage(result.message);
        await loadStudents(); // Refresh the list
        if (_editingStudentId == studentId) {
          _clearForm(); // Clear form if we were editing this student
        }
        print("✅ StudentViewModel: Student deleted successfully");
        return true;
      } else {
        _setError(result.message);
        return false;
      }
    } catch (e) {
      print("❌ StudentViewModel: Error deleting student: $e");
      _setError('Failed to delete student: ${e.toString()}');
      return false;
    } finally {
      _setLoading(false);
    }
  }

  /// Get students by class and section
  Future<List<StudentDataModel>> getStudentsByClassAndSection(String className, String section) async {
    print("🔍 StudentViewModel: Getting students for $className - $section");

    try {
      return await _repository.getStudentsByClassAndSection(className, section);
    } catch (e) {
      print("❌ StudentViewModel: Error getting students by class: $e");
      return [];
    }
  }

  /// Populate form with student data for editing
  void _populateFormWithStudent(StudentDataModel student) {
    print("📝 StudentViewModel: Populating form with student data");

    studentNameController.text = student.fullName;
    rollNumberController.text = student.rollNumber;
    selectedClass = student.studentClass;
    // Preserve legacy values so existing records remain reviewable if a
    // class or section has since been removed from the registry.
    if (!classOptions.contains(selectedClass)) classOptions.add(selectedClass!);
    sectionOptions
      ..clear()
      ..addAll(_sectionsByClass[selectedClass] ?? const []);
    selectedSection = student.section;
    if (!sectionOptions.contains(selectedSection)) {
      sectionOptions.add(selectedSection!);
      sectionOptions.sort();
    }

    // Fill additional data if available
    if (student.additionalData != null) {
      fatherNameController.text = student.additionalData!['fatherName'] ?? '';
      dateOfBirthController.text = student.additionalData!['dateOfBirth'] ?? '';
      addressController.text = student.additionalData!['address'] ?? '';
      phoneController.text = student.additionalData!['phone'] ?? '';
    }

    notifyListeners();
  }

  /// Clear form and reset to add mode
  void clearForm() {
    print("🧹 StudentViewModel: Clearing form");
    _clearForm();
    notifyListeners();
  }

  void _clearForm() {
    studentNameController.clear();
    fatherNameController.clear();
    rollNumberController.clear();
    dateOfBirthController.clear();
    addressController.clear();
    phoneController.clear();
    selectedClass = null;
    selectedSection = null;
    sectionOptions.clear();
    _currentStudent = null;
    _isEditMode = false;
    _editingStudentId = null;
  }

  /// Form validation
  bool _validateForm() {
    final name = studentNameController.text.trim();
    final roll = rollNumberController.text.trim();
    return name.isNotEmpty && name.length <= 120 &&
        roll.isNotEmpty && roll.length <= 40 &&
        !_isLoadingClassRegistry && _classRegistryError == null &&
        selectedClass != null &&
        selectedSection != null &&
        (_sectionsByClass[selectedClass]?.contains(selectedSection) ?? false);
  }

  /// Update dropdown selections
  void updateClassSelection(String? value) {
    selectedClass = value;
    selectedSection = null;
    sectionOptions
      ..clear()
      ..addAll(value == null
          ? <String>[]
          : List<String>.from(_sectionsByClass[value] ?? const []));
    print("📝 StudentViewModel: Class selected: $value");
    notifyListeners();
  }

  void updateSectionSelection(String? value) {
    selectedSection = value;
    print("📝 StudentViewModel: Section selected: $value");
    notifyListeners();
  }

  /// Search students
  List<StudentDataModel> searchStudents(String query) {
    if (query.isEmpty) return _students;

    final lowercaseQuery = query.toLowerCase();
    return _students.where((student) =>
    student.fullName.toLowerCase().contains(lowercaseQuery) ||
        student.rollNumber.toLowerCase().contains(lowercaseQuery) ||
        student.studentClass.toLowerCase().contains(lowercaseQuery) ||
        student.section.toLowerCase().contains(lowercaseQuery)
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
    print("❌ StudentViewModel: Error set: $message");
    notifyListeners();
  }

  /// Set success message
  void _setSuccessMessage(String message) {
    _successMessage = message;
    print("✅ StudentViewModel: Success message set: $message");
    notifyListeners();
  }

  @override
  void dispose() {
    print("🧹 StudentViewModel: Disposing resources");
    _classRegistrySubscription?.cancel();
    studentNameController.dispose();
    fatherNameController.dispose();
    rollNumberController.dispose();
    dateOfBirthController.dispose();
    addressController.dispose();
    phoneController.dispose();
    super.dispose();
  }
}