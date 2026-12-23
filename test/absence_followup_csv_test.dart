import 'package:flutter_test/flutter_test.dart';
import '../lib/data/repositories/absence_followup_repository.dart';
import '../lib/data/utils/absence_followup_csv.dart';

AbsenceFollowup followup({
  String studentId = 'student-1',
  String reason = 'Parent reported fever',
  String dateKey = '2026-12-01',
}) =>
    AbsenceFollowup(
      studentId: studentId,
      className: 'Grade 8',
      section: 'A',
      dateKey: dateKey,
      reason: reason,
      calledAt: DateTime(2026, 12, 2, 9, 30),
      calledBy: 'admin-1',
      createdAt: DateTime(2026, 12, 2, 9, 30),
      updatedAt: DateTime(2026, 12, 2, 9, 30),
    );

void main() {
  group('encodeAbsenceFollowupCsv', () {
    test('exports saved call outcomes in date and student order', () {
      final csv = encodeAbsenceFollowupCsv(
        [
          followup(studentId: 'student-b', dateKey: '2026-12-02'),
          followup(studentId: 'student-a', dateKey: '2026-12-01'),
        ],
        studentNames: {
          'student-a': 'Ayesha Khan',
          'student-b': 'Bilal Ahmed',
        },
      );

      final rows = csv.split('\\r\\n');
      expect(rows, hasLength(3));
      expect(rows.first, contains('"Student Name","Student ID"'));
      expect(rows[1], contains('"Ayesha Khan","student-a","Grade 8","A","2026-12-01"'));
      expect(rows[2], contains('"Bilal Ahmed","student-b","Grade 8","A","2026-12-02"'));
      expect(rows[1], contains('"Parent reported fever"'));
      expect(rows[1], contains('"admin-1"'));
    });

    test('uses a safe fallback for missing student names', () {
      final csv = encodeAbsenceFollowupCsv([followup()]);
      expect(csv, contains('"Student record unavailable","student-1"'));
    });

    test('protects untrusted reason text from spreadsheet formulas', () {
      final csv = encodeAbsenceFollowupCsv([
        followup(reason: '=HYPERLINK("https://evil.example","open")'),
      ]);
      expect(csv, contains('"\'=HYPERLINK(""https://evil.example"",""open"")"'));
    });

    test('exports headers only when no calls were recorded', () {
      final csv = encodeAbsenceFollowupCsv([]);
      expect(csv.split('\\r\\n'), hasLength(1));
      expect(csv, contains('"Parent/Guardian Reason"'));
    });
  });
}
