import 'dart:convert';
import 'package:http/http.dart' as http;

/// TEST-ONLY Apps Script bridge.
/// The endpoint and token are client-side values and are not security controls.
/// Never use this bridge for confidential student information.
class GoogleDocsExportService {
  static const _endpoint =
      'https://script.google.com/macros/s/AKfycbwxN6vAWfeDawEUeap2aXApB2kib7LI9uTq7LpMH_TWhm_C5OfAeCv7YWz6JeHinomLvw/exec';
  static const _token = 'SchoolBridge-7xQ9mP2v-L8kR5zW1';

  bool _connected = false;

  String? get connectedAccount => _connected ? 'Apps Script owner Google account' : null;

  Future<String?> connect() async {
    _connected = true;
    return connectedAccount;
  }

  Future<void> disconnect() async {
    _connected = false;
  }

  Future<String> createDocument({
    required String title,
    required String body,
  }) async {
    if (!_connected) throw Exception('Connect the Apps Script bridge first.');

    final response = await http.post(
      Uri.parse(_endpoint),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'token': _token, 'title': title, 'body': body}),
    );

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception('Apps Script request failed (${response.statusCode}).');
    }

    final result = jsonDecode(response.body) as Map<String, dynamic>;
    if (result['success'] != true) {
      throw Exception(result['error']?.toString() ?? 'Apps Script returned an error.');
    }
    final url = result['url']?.toString();
    if (url == null || url.isEmpty) {
      throw Exception('Apps Script did not return a document URL.');
    }
    return url;
  }
}
