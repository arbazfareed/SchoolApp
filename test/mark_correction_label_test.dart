import 'package:flutter_test/flutter_test.dart';
import 'package:school_system/data/utils/mark_correction_label.dart';

void main() {
  group('markCorrectionLabel', () {
    test('shows the correction date when updatedAt is later', () {
      final label = markCorrectionLabel(
        createdAt: DateTime.utc(2026, 12, 1, 8),
        updatedAt: DateTime.utc(2026, 12, 2, 8),
      );

      final local = DateTime.utc(2026, 12, 2, 8).toLocal();
      final expected = 'Corrected: ${local.year.toString().padLeft(4, '0')}-'
          '${local.month.toString().padLeft(2, '0')}-'
          '${local.day.toString().padLeft(2, '0')}';
      expect(label, expected);
    });

    test('does not label a newly published assessment as corrected', () {
      final timestamp = DateTime.utc(2026, 12, 1, 8);
      expect(
        markCorrectionLabel(createdAt: timestamp, updatedAt: timestamp),
        isNull,
      );
    });

    test('does not label an older update timestamp as a correction', () {
      expect(
        markCorrectionLabel(
          createdAt: DateTime.utc(2026, 12, 2),
          updatedAt: DateTime.utc(2026, 12, 1),
        ),
        isNull,
      );
    });
  });
}
