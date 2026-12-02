import 'dart:convert';
import 'dart:typed_data';

import 'package:share_plus/share_plus.dart';

/// Shares a UTF-8 CSV file through the platform share sheet.
Future<void> shareCsvFile({
  required String csv,
  required String fileName,
  required String subject,
}) async {
  final file = XFile.fromData(
    Uint8List.fromList(utf8.encode(csv)),
    mimeType: 'text/csv',
    name: fileName,
  );
  await Share.shareXFiles([file], subject: subject);
}
