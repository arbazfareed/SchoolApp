import 'package:flutter_test/flutter_test.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:school_system/data/models/course_model.dart';

void main() {
  group('CourseModel identity', () {
    test('uses the Firestore document ID as the immutable course identity', () {
      final now = DateTime.utc(2026, 12, 21);
      final course = CourseModel(
        id: 'generated-course-id',
        name: 'Mathematics',
        code: 'MATH',
        description: '',
        gradeLevel: 'Grade 1',
        createdAt: now,
        updatedAt: now,
      );

      expect(course.id, 'generated-course-id');
      expect(course.toMap().containsKey('id'), isFalse);
      expect(course.toMap()['name'], 'Mathematics');
    });

    test('restores the document ID separately from course fields', () {
      final now = Timestamp.fromDate(DateTime.utc(2026, 12, 21));
      final course = CourseModel.fromMap('course-document-id', {
        'name': 'Science',
        'code': 'SCI',
        'description': 'Basic science',
        'gradeLevel': 'Grade 2',
        'active': true,
        'createdAt': now,
        'updatedAt': now,
      });

      expect(course.id, 'course-document-id');
      expect(course.name, 'Science');
    });
  });
}
