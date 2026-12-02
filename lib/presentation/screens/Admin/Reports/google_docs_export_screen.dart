import 'package:flutter/material.dart';
import 'package:school_system/presentation/widgets/Admin/Common/admin_bottom_nav.dart';
import 'package:school_system/routes/app_routes.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:school_system/data/services/google_docs_export_service.dart';

class GoogleDocsExportScreen extends StatefulWidget {
  const GoogleDocsExportScreen({super.key});

  @override
  State<GoogleDocsExportScreen> createState() => _GoogleDocsExportScreenState();
}

class _GoogleDocsExportScreenState extends State<GoogleDocsExportScreen> {
  final GoogleDocsExportService _service = GoogleDocsExportService();
  final TextEditingController _titleController =
      TextEditingController(text: 'School Report TEST');
  final TextEditingController _bodyController = TextEditingController(
    text: 'Dummy school report export\n\nThis is a test only. Do not use student data.',
  );

  bool _busy = false;
  String? _createdUrl;

  Future<void> _create() async {
    if (_titleController.text.trim().isEmpty ||
        _bodyController.text.trim().isEmpty) {
      _message('Enter a document title and dummy content.');
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Create a TEST Google Doc?'),
        content: const Text(
          'The test bridge requires a build-time token. '
          'It creates the document in the Apps Script owner’s Google Drive. '
          'Use dummy text only. Never export confidential student information.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Create test document'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    setState(() {
      _busy = true;
      _createdUrl = null;
    });

    try {
      final url = await _service.createDocument(
        title: _titleController.text.trim(),
        body: _bodyController.text,
      );
      if (!mounted) return;
      setState(() => _createdUrl = url);
      _message('Google Docs reported that the test document was created.');
    } catch (error) {
      if (mounted) _message('Export failed: $error');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _openDocument() async {
    final value = _createdUrl;
    if (value == null) return;

    final uri = Uri.tryParse(value);
    if (uri == null || uri.scheme != 'https' || uri.host != 'docs.google.com') {
      _message('The returned document link is not a valid Google Docs URL.');
      return;
    }

    try {
      final opened = await launchUrl(uri, mode: LaunchMode.platformDefault);
      if (!opened && mounted) {
        _message('Could not open the document. Copy the link shown above.');
      }
    } catch (error) {
      if (mounted) _message('Could not open the document: $error');
    }
  }

  void _message(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  @override
  void dispose() {
    _titleController.dispose();
    _bodyController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Google Docs Export (TEST)')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            color: Colors.amber.withValues(alpha: 0.12),
            child: const Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                'TEST-ONLY Apps Script bridge. This is not Google sign-in. '
                'Documents are created in the Apps Script owner’s Drive. '
                'The token is not a security control. Use dummy text only; '
                'do not export private student records.',
              ),
            ),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _titleController,
            decoration: const InputDecoration(
              labelText: 'Test document title',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _bodyController,
            minLines: 8,
            maxLines: 16,
            decoration: const InputDecoration(
              labelText: 'Dummy document content',
              border: OutlineInputBorder(),
              alignLabelWithHint: true,
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'Only manually entered dummy text is sent. This test is not '
            'connected to live student, attendance, fee, or exam data.',
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: _busy ? null : _create,
            icon: const Icon(Icons.description),
            label: const Text('Create TEST Google Doc'),
          ),
          if (_busy)
            const Padding(
              padding: EdgeInsets.all(16),
              child: Center(child: CircularProgressIndicator()),
            ),
          if (_createdUrl != null) ...[
            const SizedBox(height: 16),
            const Text(
              'Document URL returned by Apps Script:',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            SelectableText(_createdUrl!),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: _openDocument,
              icon: const Icon(Icons.open_in_new),
              label: const Text('Open Google Doc'),
            ),
          ],
        ],
      ),
      bottomNavigationBar: const AdminBottomNav(currentRoute: AppRoutes.reports),
    );
  }
}
