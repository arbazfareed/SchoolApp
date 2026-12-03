import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

/// Bounded, cursor-based student picker for the admin enrollment workflow.
/// Only students belonging to the selected course grade are fetched.
class AdminEnrollmentStudentPicker extends StatefulWidget {
  const AdminEnrollmentStudentPicker({
    super.key,
    required this.firestore,
    required this.className,
    required this.registeredSections,
    required this.busy,
    required this.onEnroll,
  });

  final FirebaseFirestore firestore;
  final String className;
  final List<String> registeredSections;
  final bool busy;
  final Future<void> Function(Map<String, dynamic> student, String studentId) onEnroll;

  @override
  State<AdminEnrollmentStudentPicker> createState() => _AdminEnrollmentStudentPickerState();
}

class _AdminEnrollmentStudentPickerState extends State<AdminEnrollmentStudentPicker> {
  static const int _pageSize = 50;
  final List<QueryDocumentSnapshot<Map<String, dynamic>>> _students = [];
  DocumentSnapshot<Map<String, dynamic>>? _cursor;
  bool _loading = true;
  bool _loadingMore = false;
  bool _hasMore = false;
  String? _error;
  String? _selectedStudentId;
  int _generation = 0;

  @override
  void initState() {
    super.initState();
    _loadFirstPage();
  }

  @override
  void didUpdateWidget(covariant AdminEnrollmentStudentPicker oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.className != widget.className ||
        oldWidget.firestore != widget.firestore ||
        !_sameSections(oldWidget.registeredSections, widget.registeredSections)) {
      _loadFirstPage();
    }
  }

  bool _sameSections(List<String> a, List<String> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  Future<void> _loadFirstPage() async {
    final request = ++_generation;
    setState(() {
      _loading = true;
      _loadingMore = false;
      _hasMore = false;
      _error = null;
      _cursor = null;
      _selectedStudentId = null;
      _students.clear();
    });
    await _fetchPage(request, append: false);
  }

  Future<void> _loadMore() async {
    if (_loadingMore || _loading || !_hasMore || _cursor == null) return;
    final request = _generation;
    setState(() {
      _loadingMore = true;
      _error = null;
    });
    await _fetchPage(request, append: true);
  }

  Future<void> _fetchPage(int request, {required bool append}) async {
    try {
      Query<Map<String, dynamic>> query = widget.firestore
          .collection('students')
          .where('class', isEqualTo: widget.className)
          .orderBy(FieldPath.documentId)
          .limit(_pageSize + 1);
      if (append && _cursor != null) query = query.startAfterDocument(_cursor!);
      final snapshot = await query.get();
      if (!mounted || request != _generation) return;
      final hasMore = snapshot.docs.length > _pageSize;
      final page = snapshot.docs.take(_pageSize).toList(growable: false);
      final knownIds = _students.map((doc) => doc.id).toSet();
      setState(() {
        _students.addAll(page.where((doc) => knownIds.add(doc.id)));
        if (page.isNotEmpty) _cursor = page.last;
        _hasMore = hasMore;
        _loading = false;
        _loadingMore = false;
      });
    } catch (_) {
      if (!mounted || request != _generation) return;
      setState(() {
        _loading = false;
        _loadingMore = false;
        _error = 'Could not load students for this class. Check access and try again.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading && _students.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 20),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    if (_error != null && _students.isEmpty) {
      return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(_error!),
        TextButton.icon(onPressed: _loadFirstPage, icon: const Icon(Icons.refresh), label: const Text('Retry')),
      ]);
    }

    final eligible = _students.where((doc) {
      final section = (doc.data()['section'] ?? '').toString().trim();
      return widget.registeredSections.contains(section);
    }).toList(growable: false);
    final selected = eligible.where((doc) => doc.id == _selectedStudentId).firstOrNull
        ?? (eligible.isEmpty ? null : eligible.first);

    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      if (eligible.isEmpty)
        Text(_hasMore
            ? 'No eligible students in the loaded page. Load more to continue searching.'
            : 'No students in this class have a registered section.')
      else
        DropdownButtonFormField<String>(
          value: selected!.id,
          decoration: const InputDecoration(labelText: 'Student'),
          items: eligible.map((doc) => DropdownMenuItem(
            value: doc.id,
            child: Text('${doc.data()['fullName'] ?? 'Unnamed'} • ${doc.data()['rollNumber'] ?? ''} • Section ${doc.data()['section'] ?? ''}'),
          )).toList(),
          onChanged: widget.busy ? null : (value) => setState(() => _selectedStudentId = value),
        ),
      if (_error != null) Padding(
        padding: const EdgeInsets.only(top: 8),
        child: Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
      ),
      if (_hasMore)
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: _loadingMore || widget.busy ? null : _loadMore,
            icon: _loadingMore
                ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                : const Icon(Icons.expand_more),
            label: Text(_loadingMore ? 'Loading students…' : 'Load more students (${_students.length} loaded)'),
          ),
        )
      else
        Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Text('${_students.length} student record(s) checked for this class.', style: Theme.of(context).textTheme.bodySmall),
        ),
      const SizedBox(height: 12),
      SizedBox(
        width: double.infinity,
        child: FilledButton.icon(
          onPressed: widget.busy || selected == null
              ? null
              : () => widget.onEnroll(selected.data(), selected.id),
          icon: const Icon(Icons.person_add),
          label: const Text('Enroll student'),
        ),
      ),
    ]);
  }
}
