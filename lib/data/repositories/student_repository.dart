// lib/data/repositories/student_repository.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:school_system/data/models/student_data_model.dart';

/// Student repository with singleton pattern for Firebase operations
/// Handles all student-related data operations with caching and error handling
class StudentRepository {
  static final StudentRepository _instance = StudentRepository._internal();
  factory StudentRepository() => _instance;
  StudentRepository._internal();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Cache for better performance
  List<StudentDataModel>? _cachedStudents;
  DateTime? _lastCacheUpdate;
  static const Duration _cacheExpiration = Duration(minutes: 10);

  /// Get all students with caching
  Future<List<StudentDataModel>> getAllStudents() async {
    try {
      print("🔍 StudentRepository: Getting all students");

      // Return cached data if valid
      if (_isCacheValid() && _cachedStudents != null) {
        print("📋 StudentRepository: Returning cached students (${_cachedStudents!.length})");
        return _cachedStudents!;
      }

      // Fetch from Firestore
      final querySnapshot = await _firestore
          .collection('students')
          .orderBy('createdAt', descending: true)
          .get();

      final students = querySnapshot.docs
          .map((doc) => StudentDataModel.fromFirestore(doc))
          .toList();

      // Cache the results
      _cacheStudents(students);

      print("✅ StudentRepository: Loaded ${students.length} students from Firestore");
      return students;
    } catch (e) {
      print("❌ StudentRepository: Error getting students: $e");
      return _cachedStudents ?? [];
    }
  }

  /// Get student by ID
  Future<StudentDataModel?> getStudentById(String studentId) async {
    try {
      print("🔍 StudentRepository: Getting student by ID: $studentId");

      final doc = await _firestore.collection('students').doc(studentId).get();

      if (doc.exists) {
        final student = StudentDataModel.fromFirestore(doc);
        print("✅ StudentRepository: Found student: ${student.fullName}");
        return student;
      }

      print("⚠️ StudentRepository: Student not found with ID: $studentId");
      return null;
    } catch (e) {
      print("❌ StudentRepository: Error getting student by ID: $e");
      return null;
    }
  }

  /// Add new student
  Future<StudentResult> addStudent(StudentDataModel student) async {
    try {
      print("➕ StudentRepository: Adding new student: ${student.fullName}");

      // Check for duplicate roll number
      if (await _isRollNumberExists(student.rollNumber, student.studentClass)) {
        return StudentResult.error('Roll number already exists in this class');
      }

      // Add to Firestore
      final docRef = await _firestore.collection('students').add(student.toFirestore());

      // Create updated student with the document ID
      final updatedStudent = student.copyWith();

      // Clear cache to force refresh
      _clearCache();

      print("✅ StudentRepository: Student added successfully with ID: ${docRef.id}");
      return StudentResult.success(updatedStudent, 'Student added successfully');
    } catch (e) {
      print("❌ StudentRepository: Error adding student: $e");
      return StudentResult.error('Failed to add student: ${e.toString()}');
    }
  }

  /// Update existing student
  Future<StudentResult> updateStudent(String studentId, StudentDataModel student) async {
    try {
      print("📝 StudentRepository: Updating student: $studentId");

      // Check if student exists
      final existingDoc = await _firestore.collection('students').doc(studentId).get();
      if (!existingDoc.exists) {
        return StudentResult.error('Student not found');
      }

      // Check for duplicate roll number (excluding current student)
      final existingStudent = StudentDataModel.fromFirestore(existingDoc);
      if (existingStudent.rollNumber != student.rollNumber) {
        if (await _isRollNumberExists(student.rollNumber, student.studentClass, excludeId: studentId)) {
          return StudentResult.error('Roll number already exists in this class');
        }
      }

      // Update with current timestamp
      final updatedStudent = student.copyWith(lastUpdated: DateTime.now());

      await _firestore.collection('students').doc(studentId).update(updatedStudent.toFirestore());

      // Clear cache to force refresh
      _clearCache();

      print("✅ StudentRepository: Student updated successfully");
      return StudentResult.success(updatedStudent, 'Student updated successfully');
    } catch (e) {
      print("❌ StudentRepository: Error updating student: $e");
      return StudentResult.error('Failed to update student: ${e.toString()}');
    }
  }

  /// Delete student
  Future<StudentResult> deleteStudent(String studentId) async {
    try {
      print("🗑️ StudentRepository: Deleting student: $studentId");

      // Check if student exists
      final doc = await _firestore.collection('students').doc(studentId).get();
      if (!doc.exists) {
        return StudentResult.error('Student not found');
      }

      await _firestore.collection('students').doc(studentId).delete();

      // Clear cache to force refresh
      _clearCache();

      print("✅ StudentRepository: Student deleted successfully");
      return StudentResult.success(null, 'Student deleted successfully');
    } catch (e) {
      print("❌ StudentRepository: Error deleting student: $e");
      return StudentResult.error('Failed to delete student: ${e.toString()}');
    }
  }

  /// Get students by class and section
  Future<List<StudentDataModel>> getStudentsByClassAndSection(String className, String section) async {
    try {
      print("🔍 StudentRepository: Getting students for class: $className, section: $section");

      final querySnapshot = await _firestore
          .collection('students')
          .where('class', isEqualTo: className)
          .where('section', isEqualTo: section)
          .orderBy('rollNumber')
          .get();

      final students = querySnapshot.docs
          .map((doc) => StudentDataModel.fromFirestore(doc))
          .toList();

      print("✅ StudentRepository: Found ${students.length} students");
      return students;
    } catch (e) {
      print("❌ StudentRepository: Error getting students by class: $e");
      return [];
    }
  }

  /// Check if roll number exists in the same class
  Future<bool> _isRollNumberExists(String rollNumber, String className, {String? excludeId}) async {
    try {
      Query query = _firestore
          .collection('students')
          .where('rollNumber', isEqualTo: rollNumber)
          .where('class', isEqualTo: className);

      final querySnapshot = await query.get();

      if (excludeId != null) {
        return querySnapshot.docs.any((doc) => doc.id != excludeId);
      }

      return querySnapshot.docs.isNotEmpty;
    } catch (e) {
      print("❌ StudentRepository: Error checking roll number: $e");
      return false;
    }
  }

  /// Cache students data
  void _cacheStudents(List<StudentDataModel> students) {
    _cachedStudents = students;
    _lastCacheUpdate = DateTime.now();
    print("💾 StudentRepository: Cached ${students.length} students");
  }

  /// Check if cache is still valid
  bool _isCacheValid() {
    return _lastCacheUpdate != null &&
        DateTime.now().difference(_lastCacheUpdate!) < _cacheExpiration;
  }

  /// Clear cache
  void _clearCache() {
    _cachedStudents = null;
    _lastCacheUpdate = null;
    print("🗑️ StudentRepository: Cache cleared");
  }

  /// Get stream of students for real-time updates
  Stream<List<StudentDataModel>> getStudentsStream() {
    print("🔄 StudentRepository: Starting students stream");

    return _firestore
        .collection('students')
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) {
      final students = snapshot.docs
          .map((doc) => StudentDataModel.fromFirestore(doc))
          .toList();

      // Update cache with stream data
      _cacheStudents(students);

      return students;
    });
  }
}

/// Result wrapper for student operations
class StudentResult {
  final bool isSuccess;
  final StudentDataModel? student;
  final String message;

  StudentResult._(this.isSuccess, this.student, this.message);

  factory StudentResult.success(StudentDataModel? student, String message) =>
      StudentResult._(true, student, message);

  factory StudentResult.error(String message) =>
      StudentResult._(false, null, message);
}