import 'package:flutter_test/flutter_test.dart';
import '../lib/data/utils/csv_encoder.dart';

void main() {
  group('encodeCsvRows', () {
    test('quotes every field and escapes embedded quotes', () {
      expect(
        encodeCsvRows([
          ['Name', 'Note'],
          ['Ayesha', 'said "present"'],
        ]),
        '"Name","Note"\r\n"Ayesha","said ""present"""',
      );
    });

    test('preserves commas, line breaks, Unicode and empty cells', () {
      expect(
        encodeCsvRows([
          ['Student', 'Class', 'Note', 'Empty'],
          ['محمد', 'Grade 9, Section A', 'First line\nSecond line', null],
        ]),
        '"Student","Class","Note","Empty"\r\n"محمد","Grade 9, Section A","First line\nSecond line",""',
      );
    });

    test('empty input produces an empty CSV', () {
      expect(encodeCsvRows([]), isEmpty);
    });
  });
}
