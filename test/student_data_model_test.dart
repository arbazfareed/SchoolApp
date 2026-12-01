import 'package:flutter_test/flutter_test.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:school_system/data/models/student_data_model.dart';

StudentDataModel sample({String uid = 'student-doc', DateTime? updated}) => StudentDataModel(
  uid: uid, fullName: 'Student Example', email: 'student@example.com',
  rollNumber: '12', studentClass: 'Grade 8', section: 'A',
  attendancePercent: 88.5, additionalData: {'fatherName': 'Parent'},
  createdAt: DateTime.utc(2026, 1, 2), lastUpdated: updated,
);

void main() {
  test('Firestore serialization preserves student fields and class key', () {
    final model = sample(updated: DateTime.utc(2026, 1, 3));
    final map = model.toFirestore();
    expect(map['fullName'], model.fullName);
    expect(map['email'], model.email);
    expect(map['rollNumber'], model.rollNumber);
    expect(map['class'], model.studentClass);
    expect(map['section'], model.section);
    expect(map['attendancePercent'], model.attendancePercent);
    expect(map['additionalData'], model.additionalData);
    expect(map['createdAt'], Timestamp.fromDate(model.createdAt));
    expect(map['lastUpdated'], Timestamp.fromDate(model.lastUpdated!));
    expect(map.containsKey('uid'), isFalse, reason: 'UID is the Firestore document ID.');
  });

  test('copyWith retains document identity and creation date', () {
    final original = sample();
    final updated = original.copyWith(fullName: 'Updated Student', section: 'B');
    expect(updated.uid, original.uid);
    expect(updated.createdAt, original.createdAt);
    expect(updated.fullName, 'Updated Student');
    expect(updated.section, 'B');
    expect(updated.rollNumber, original.rollNumber);
  });

  test('null lastUpdated is serialized as null', () {
    expect(sample().toFirestore()['lastUpdated'], isNull);
  });
}
