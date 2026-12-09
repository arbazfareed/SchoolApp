import 'package:cloud_firestore/cloud_firestore.dart';

/// A teacher-authored homework task for one assigned class section.
class HomeworkAssignment {
  const HomeworkAssignment({
    required this.id,
    required this.teacherId,
    required this.courseId,
    required this.className,
    required this.section,
    required this.title,
    required this.instructions,
    required this.isPublished,
    required this.createdAt,
    required this.updatedAt,
    this.dueAt,
  });

  final String id;
  final String teacherId;
  final String courseId;
  final String className;
  final String section;
  final String title;
  final String instructions;
  final DateTime? dueAt;
  final bool isPublished;
  final DateTime createdAt;
  final DateTime updatedAt;

  Map<String, dynamic> toFirestore() => {
        'teacherId': teacherId,
        'courseId': courseId,
        'class': className,
        'section': section,
        'title': title,
        'instructions': instructions,
        'dueAt': dueAt == null ? null : Timestamp.fromDate(dueAt!),
        'isPublished': isPublished,
        'createdAt': Timestamp.fromDate(createdAt),
        'updatedAt': Timestamp.fromDate(updatedAt),
      };

  static HomeworkAssignment? tryFromFirestore({
    required String id,
    required Map<String, dynamic> data,
  }) {
    try {
      final teacherId = data['teacherId'];
      final courseId = data['courseId'];
      final className = data['class'];
      final section = data['section'];
      final title = data['title'];
      final instructions = data['instructions'];
      final published = data['isPublished'];
      final createdAt = _date(data['createdAt']);
      final updatedAt = _date(data['updatedAt']);
      final dueAt = data['dueAt'] == null ? null : _date(data['dueAt']);

      if (id.trim().isEmpty ||
          [teacherId, courseId, className, section, title, instructions]
              .any((value) => value is! String || value.trim().isEmpty) ||
          published is! bool ||
          createdAt == null ||
          updatedAt == null ||
          (data['dueAt'] != null && dueAt == null)) {
        return null;
      }

      final assignment = HomeworkAssignment(
        id: id,
        teacherId: teacherId as String,
        courseId: courseId as String,
        className: className as String,
        section: section as String,
        title: title as String,
        instructions: instructions as String,
        dueAt: dueAt,
        isPublished: published,
        createdAt: createdAt,
        updatedAt: updatedAt,
      );
      return assignment.isValid ? assignment : null;
    } catch (_) {
      return null;
    }
  }

  bool get isValid =>
      id.trim().isNotEmpty &&
      teacherId.trim().isNotEmpty &&
      courseId.trim().isNotEmpty &&
      className.trim().isNotEmpty &&
      section.trim().isNotEmpty &&
      title.trim().isNotEmpty &&
      title.length <= 160 &&
      instructions.trim().isNotEmpty &&
      instructions.length <= 5000;

  static DateTime? _date(Object? value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    return null;
  }
}
