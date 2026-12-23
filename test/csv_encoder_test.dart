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

    test('neutralizes spreadsheet formulas in untrusted text cells', () {
      expect(
        encodeCsvRows([
          ['Name', 'Note', 'Plus', 'Minus', 'At', 'Leading whitespace'],
          [
            '=HYPERLINK("https://evil.example","open")',
            '+SUM(1,2)',
            '-1+1',
            '@SUM(1,2)',
            '  =1+1',
            '\t=1+1',
          ],
        ]),
        '"Name","Note","Plus","Minus","At","Leading whitespace"\r\n'
        '"\'=HYPERLINK(""https://evil.example"",""open"")","\'+SUM(1,2)",'
        '"\'-1+1","\'@SUM(1,2)","\'  =1+1","\'\t=1+1"',
      );
    });

    test('keeps numeric values numeric, including negative numbers', () {
      expect(encodeCsvRows([[12, -3, 0.5]]), '"12","-3","0.5"');
    });

    test('empty input produces an empty CSV', () {
      expect(encodeCsvRows([]), isEmpty);
    });
  });
}
