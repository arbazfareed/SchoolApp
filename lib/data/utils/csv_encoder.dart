/// RFC 4180-style CSV serialization. Every cell is quoted and embedded
/// quotes are doubled; CRLF is used between records.
String encodeCsvRows(Iterable<Iterable<Object?>> rows) {
  return rows
      .map((row) => row.map((value) {
            final cell = value?.toString() ?? '';
            return '"${cell.replaceAll('"', '""')}"';
          }).join(','))
      .join('\r\n');
}
