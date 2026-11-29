import 'package:flutter/material.dart';
import 'package:school_system/data/services/google_docs_export_service.dart';

class GoogleDocsExportScreen extends StatefulWidget {
  const GoogleDocsExportScreen({super.key});

  @override
  State<GoogleDocsExportScreen> createState() => _GoogleDocsExportScreenState();
}

class _GoogleDocsExportScreenState extends State<GoogleDocsExportScreen> {
  final GoogleDocsExportService _service = GoogleDocsExportService();
  final TextEditingController _titleController = TextEditingController(text: 'School Report');
  final TextEditingController _bodyController = TextEditingController(
    text: 'School report export\n\nReview and replace this sample report content before exporting student data.',
  );
  bool _busy = false;
  String? _accountEmail;
  String? _createdUrl;

  Future<void> _connect() async {
    setState(() => _busy = true);
    try {
      final account = await _service.connect();
      if (!mounted) return;
      setState(() => _accountEmail = account?.email);
      if (account == null) {
        _message('Google account selection was cancelled.');
      } else {
        _message('Connected: ${account.email}');
      }
    } catch (e) {
      if (mounted) _message('Connection failed: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _disconnect() async {
    setState(() => _busy = true);
    try {
      await _service.disconnect();
      if (mounted) setState(() { _accountEmail = null; _createdUrl = null; });
    } catch (e) {
      if (mounted) _message('Disconnect failed: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _create() async {
    if (_accountEmail == null) {
      _message('Connect your Google account first.');
      return;
    }
    if (_titleController.text.trim().isEmpty || _bodyController.text.trim().isEmpty) {
      _message('Enter a document title and content.');
      return;
    }
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Export to your Google Drive?'),
        content: Text('This will create a document in $_accountEmail. Check that the text contains only data you are authorized to export.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Create document')),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => _busy = true);
    try {
      final url = await _service.createDocument(
        title: _titleController.text.trim(),
        body: _bodyController.text,
      );
      if (mounted) setState(() => _createdUrl = url);
      if (mounted) _message('Document created in your connected Google Drive.');
    } catch (e) {
      if (mounted) _message('Export failed: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _message(String message) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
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
      appBar: AppBar(title: const Text('Google Docs Export')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('Your Google account', style: TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                Text(_accountEmail ?? 'No Google account connected'),
                const SizedBox(height: 12),
                Wrap(spacing: 12, children: [
                  FilledButton.icon(
                    onPressed: _busy ? null : _connect,
                    icon: const Icon(Icons.login),
                    label: Text(_accountEmail == null ? 'Connect Google' : 'Change account'),
                  ),
                  if (_accountEmail != null)
                    OutlinedButton.icon(
                      onPressed: _busy ? null : _disconnect,
                      icon: const Icon(Icons.logout),
                      label: const Text('Disconnect'),
                    ),
                ]),
              ]),
            ),
          ),
          const SizedBox(height: 16),
          TextField(controller: _titleController, decoration: const InputDecoration(labelText: 'Document title', border: OutlineInputBorder())),
          const SizedBox(height: 12),
          TextField(
            controller: _bodyController,
            minLines: 8,
            maxLines: 16,
            decoration: const InputDecoration(labelText: 'Document content', border: OutlineInputBorder(), alignLabelWithHint: true),
          ),
          const SizedBox(height: 16),
          const Text('This screen currently exports the text entered here. It is not yet connected to live student or attendance report data. Confirm permissions and privacy before exporting sensitive information.'),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: _busy || _accountEmail == null ? null : _create,
            icon: const Icon(Icons.description),
            label: const Text('Create Google Doc'),
          ),
          if (_busy) const Padding(padding: EdgeInsets.all(16), child: Center(child: CircularProgressIndicator())),
          if (_createdUrl != null) ...[
            const SizedBox(height: 16),
            SelectableText(_createdUrl!),
            TextButton.icon(
              onPressed: () => _message('Copy the document link above to open it in your browser.'),
              icon: const Icon(Icons.link),
              label: const Text('Document created'),
            ),
          ],
        ],
      ),
    );
  }
}
