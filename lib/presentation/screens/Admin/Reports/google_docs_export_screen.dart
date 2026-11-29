import 'package:flutter/material.dart';
import 'package:school_system/data/services/google_docs_export_service.dart';

class GoogleDocsExportScreen extends StatefulWidget {
  const GoogleDocsExportScreen({super.key});

  @override
  State<GoogleDocsExportScreen> createState() => _GoogleDocsExportScreenState();
}

class _GoogleDocsExportScreenState extends State<GoogleDocsExportScreen> {
  final GoogleDocsExportService _service = GoogleDocsExportService();
  final TextEditingController _titleController = TextEditingController(text: 'School Report TEST');
  final TextEditingController _bodyController = TextEditingController(
    text: 'Dummy school report export\\n\\nThis is a test only. Do not use student data.',
  );
  bool _busy = false;
  String? _accountEmail;
  String? _createdUrl;

  Future<void> _connect() async {
    setState(() => _busy = true);
    try {
      final account = await _service.connect();
      if (!mounted) return;
      setState(() => _accountEmail = account);
      if (account == null) {
        _message('Bridge connection was cancelled.');
      } else {
        _message('Test bridge ready. Documents are created by the Apps Script owner.');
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
      _message('Connect the test bridge first.');
      return;
    }
    if (_titleController.text.trim().isEmpty || _bodyController.text.trim().isEmpty) {
      _message('Enter a document title and content.');
      return;
    }
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Create a TEST Google Doc?'),
        content: const Text('This test bridge is publicly callable and its token is embedded in the app. Use dummy text only—never export confidential student data. The document will be created in the Apps Script owner’s Drive.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Create test document')),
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
      if (mounted) _message('Test document created.');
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
      appBar: AppBar(title: const Text('Google Docs Export (TEST)')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            color: Colors.amber.withValues(alpha: 0.12),
            child: const Padding(
              padding: EdgeInsets.all(16),
              child: Text('TEST-ONLY bridge. It creates documents in the Apps Script owner’s Drive. The token is embedded in this app and is not secure. Use dummy text only; do not export private student records.'),
            ),
          ),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('Apps Script owner account', style: TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                Text(_accountEmail ?? 'Bridge not connected'),
                const SizedBox(height: 12),
                Wrap(spacing: 12, children: [
                  FilledButton.icon(
                    onPressed: _busy ? null : _connect,
                    icon: const Icon(Icons.link),
                    label: Text(_accountEmail == null ? 'Connect test bridge' : 'Reconnect'),
                  ),
                  if (_accountEmail != null)
                    OutlinedButton.icon(
                      onPressed: _busy ? null : _disconnect,
                      icon: const Icon(Icons.link_off),
                      label: const Text('Disconnect'),
                    ),
                ]),
              ]),
            ),
          ),
          const SizedBox(height: 16),
          TextField(controller: _titleController, decoration: const InputDecoration(labelText: 'Test document title', border: OutlineInputBorder())),
          const SizedBox(height: 12),
          TextField(
            controller: _bodyController,
            minLines: 8,
            maxLines: 16,
            decoration: const InputDecoration(labelText: 'Dummy document content', border: OutlineInputBorder(), alignLabelWithHint: true),
          ),
          const SizedBox(height: 16),
          const Text('This test exports manually entered dummy text only; it is not connected to live student, attendance, fee, or exam data.'),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: _busy || _accountEmail == null ? null : _create,
            icon: const Icon(Icons.description),
            label: const Text('Create TEST Google Doc'),
          ),
          if (_busy) const Padding(padding: EdgeInsets.all(16), child: Center(child: CircularProgressIndicator())),
          if (_createdUrl != null) ...[
            const SizedBox(height: 16),
            SelectableText(_createdUrl!),
            TextButton.icon(
              onPressed: () => _message('Open or copy the document link shown above.'),
              icon: const Icon(Icons.link),
              label: const Text('Test document link'),
            ),
          ],
        ],
      ),
    );
  }
}
