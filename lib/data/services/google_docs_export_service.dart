import 'dart:convert';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:http/http.dart' as http;

/// Creates Google Docs in the Drive belonging to the account the user selects.
/// Tokens are held in memory only and are never persisted by this service.
class GoogleDocsExportService {
  static const _scopes = <String>[
    'https://www.googleapis.com/auth/documents',
    'https://www.googleapis.com/auth/drive.file',
  ];

  final GoogleSignIn _signIn = GoogleSignIn(scopes: _scopes);

  GoogleSignInAccount? _account;
  String? _accessToken;

  GoogleSignInAccount? get connectedAccount => _account;

  Future<GoogleSignInAccount?> connect() async {
    if (_account != null) {
      await _signIn.signOut();
      _account = null;
      _accessToken = null;
    }
    final account = await _signIn.signIn();
    if (account == null) return null;
    final authentication = await account.authentication;
    final token = authentication.accessToken;
    if (token == null || token.isEmpty) {
      throw Exception('Google did not provide an access token. Check OAuth configuration.');
    }
    _account = account;
    _accessToken = token;
    return account;
  }

  Future<void> disconnect() async {
    await _signIn.signOut();
    _account = null;
    _accessToken = null;
  }

  Future<String> createDocument({
    required String title,
    required String body,
  }) async {
    final token = _accessToken;
    if (token == null) throw Exception('Connect your Google account first.');

    final createResponse = await http.post(
      Uri.parse('https://docs.googleapis.com/v1/documents'),
      headers: {'Authorization': 'Bearer $token', 'Content-Type': 'application/json'},
      body: jsonEncode({'title': title}),
    );
    if (createResponse.statusCode < 200 || createResponse.statusCode >= 300) {
      throw Exception('Document creation failed (${createResponse.statusCode}): ${createResponse.body}');
    }

    final document = jsonDecode(createResponse.body) as Map<String, dynamic>;
    final documentId = document['documentId'] as String?;
    if (documentId == null || documentId.isEmpty) {
      throw Exception('Google Docs did not return a document ID.');
    }

    final updateResponse = await http.post(
      Uri.parse('https://docs.googleapis.com/v1/documents/$documentId:batchUpdate'),
      headers: {'Authorization': 'Bearer $token', 'Content-Type': 'application/json'},
      body: jsonEncode({
        'requests': [
          {'insertText': {'location': {'index': 1}, 'text': body}}
        ]
      }),
    );
    if (updateResponse.statusCode < 200 || updateResponse.statusCode >= 300) {
      throw Exception('Document content insertion failed (${updateResponse.statusCode}): ${updateResponse.body}');
    }
    return 'https://docs.google.com/document/d/$documentId/edit';
  }
}
