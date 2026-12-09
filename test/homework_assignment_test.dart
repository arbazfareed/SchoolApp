import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:school_system/data/models/homework_assignment.dart';

void main() {
  final createdAt = DateTime(2026, 12, 9, 8);
  final updatedAt = DateTime(2026, 12, 9, 9);

  Map<String, dynamic> payload() => {
        'teacherId': 'teacher-1',
        'courseId': 'math',
        'class': 'Grade 7',
        'section': 'A',
        'title': 'Fractions practice',
        'instructions': 'Complete questions 1–10.',
        'dueAt': Timestamp.fromDate(DateTime(2026, 12, 12)),
        'isPublished': true,
        'createdAt': Timestamp.fromDate(createdAt),
        'updatedAt': Timestamp.fromDate(updatedAt),
      };

  test('parses valid homework and retains due date and publication state', () {
    final result = HomeworkAssignment.tryFromFirestore(
      id: 'homework-1',
      data: payload(),
    );

    expect(result, isNotNull);
    expect(result!.title, 'Fractions practice');
    expect(result.dueAt, DateTime(2026, 12, 12));
    expect(result.isPublished, isTrue);
    expect(result.createdAt, createdAt);
  });

  test('rejects malformed or oversized persisted homework safely', () {
    expect(
      HomeworkAssignment.tryFromFirestore(
        id: 'homework-1',
        data: {...payload(), 'title': 42},
      ),
      isNull,
    );
    expect(
      HomeworkAssignment.tryFromFirestore(
        id: 'homework-1',
        data: {...payload(), 'instructions': List.filled(5001, 'x').join()},
      ),
      isNull,
    );
    expect(
      HomeworkAssignment.tryFromFirestore(
        id: 'homework-1',
        data: {...payload(), 'dueAt': 'not-a-date'},
      ),
      isNull,
    );
  });

  test('serializes optional due date as null for undated homework', () {
    final result = HomeworkAssignment(
      id: 'homework-2',
      teacherId: 'teacher-1',
      courseId: 'math',
      className: 'Grade 7',
      section: 'A',
      title: 'Read chapter',
      instructions: 'Read chapter 4 and prepare questions.',
      dueAt: null,
      isPublished: false,
      createdAt: createdAt,
      updatedAt: updatedAt,
    );

    expect(result.toFirestore()['dueAt'], isNull);
    expect(result.toFirestore()['isPublished'], isFalse);
  });
}
