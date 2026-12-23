/// RFC 4180-style CSV serialization. Every cell is quoted and embedded
/// quotes are doubled; CRLF is used between records.
///
/// Spreadsheet applications may evaluate cells beginning with formula
/// operators even when the CSV field is quoted. Prefix untrusted text cells
/// with an apostrophe when their first non-whitespace character is dangerous.
String _spreadsheetSafeCell(Object? value) {
  if (value == null) return '';
  final cell = value.toString();
  if (value is! num &&
      RegExp(r'^[\\s]*[=+\\-@]').hasMatch(cell)) {
    return "'$cell";
  }
  if (value is! num && RegExp(r'^[\\t\\r\\n]').hasMatch(cell)) {
    return "'$cell";
  }
  return cell;
}

String encodeCsvRows(Iterable<Iterable<Object?>> rows) {
  return rows
      .map((row) => row.map((value) {
            final cell = _spreadsheetSafeCell(value);
            return '"${cell.replaceAll('"', '""')}"';
          }).join(','))
      .join('\\r\\n');
}
