import 'package:flutter_test/flutter_test.dart';
import 'package:school_system/data/utils/daily_absence_policy.dart';

void main() {
  group('isConfirmedFullDayAbsence', () {
    test('confirms when every recorded course is absent', () {
      expect(isConfirmedFullDayAbsence(['absent', 'absent']), isTrue);
    });

    test('requires review when any course is present or late', () {
      expect(isConfirmedFullDayAbsence(['absent', 'present']), isFalse);
      expect(isConfirmedFullDayAbsence(['absent', 'late']), isFalse);
    });

    test('requires review when an absent record is mixed with excused', () {
      expect(isConfirmedFullDayAbsence(['absent', 'excused']), isFalse);
    });

    test('does not classify a student with no records as absent', () {
      expect(isConfirmedFullDayAbsence([]), isFalse);
    });
  });
}
