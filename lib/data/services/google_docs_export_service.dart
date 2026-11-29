import 'dart:convert';
import 'package:http/http.dart' as http;

/// TEST-ONLY Apps Script bridge. Configure DOCS_BRIDGE_TOKEN at build time.
/// This is not a secure backend; never send confidential student data.
class GoogleDocsExportService {
  static const _endpoint =
      'https://script.google.com/macros/s/AKfycbwxN6vAWfeDawEUeap2aXApB2kib7LI9uTq7LpMH_TWhm_C5OfAeCv7YWz6JeHinomLvw/exec';
  static const _token = String.fromEnvironment('DOCS_BRIDGE_TOKEN');

  Future<String> createDocument({
    required String title,
    required String body,
  }) async {
    if (_token.isEmpty) {
      throw Exception('Test bridge token is not configured. Provide DOCS_BRIDGE_TOKEN at build time.');
    }

    final response = await http.post(
      Uri.parse(_endpoint),
      headers: {'Content-Type': 'text/plain;charset=utf-8'},
      body: jsonEncode({'token': _token, 'title': title, 'body': body}),
    ).timeout(const Duration(seconds: 30));

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception('Apps Script request failed (${response.statusCode}).');
    }

    final dynamic decoded;
    try {
      decoded = jsonDecode(response.body);
    } catch (_) {
      throw Exception('Apps Script returned an unreadable response.');
    }
    if (decoded is! Map<String, dynamic>) {
      throw Exception('Apps Script response format was invalid.');
    }
    if (decoded['success'] != true) {
      throw Exception(decoded['error']?.toString() ?? 'Apps Script reported an error.');
    }
    final documentId = decoded['documentId']?.toString();
    final url = decoded['url']?.toString();
    if (documentId == null || documentId.isEmpty || url == null || url.isEmpty) {
      throw Exception('Apps Script did not return a document ID and URL.');
    }
    final uri = Uri.tryParse(url);
    if (uri == null || uri.scheme != 'https' || uri.host != 'docs.google.com') {
      throw Exception('Apps Script returned an invalid Google Docs URL.');
    }
    return url;
  }
}
