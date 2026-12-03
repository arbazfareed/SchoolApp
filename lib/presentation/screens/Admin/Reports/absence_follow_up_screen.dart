import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:school_system/data/repositories/class_registry_repository.dart';
import 'package:school_system/data/utils/daily_absence_policy.dart';
import 'package:school_system/presentation/widgets/Admin/Common/admin_bottom_nav.dart';
import 'package:school_system/routes/app_routes.dart';

class AdminAbsenceFollowUpScreen extends StatefulWidget {
  const AdminAbsenceFollowUpScreen({super.key});
  @override
  State<AdminAbsenceFollowUpScreen> createState() => _AdminAbsenceFollowUpScreenState();
}

class _AdminAbsenceFollowUpScreenState extends State<AdminAbsenceFollowUpScreen> {
  final _db = FirebaseFirestore.instance;
  final _registry = ClassRegistryRepository();
  DateTime _date = DateTime.now();
  String? _classFilter;
  String? _sectionFilter;
  bool _loading = true;
  String? _error;
  List<_AbsenceEntry> _entries = [];

  String get _dateKey => '${_date.year.toString().padLeft(4, '0')}-${_date.month.toString().padLeft(2, '0')}-${_date.day.toString().padLeft(2, '0')}';

  static int _classOrder(String a, String b) {
    int rank(String value) {
      final name = value.trim().toLowerCase();
      if (name == 'nursery') return 0;
      if (name == 'prep' || name == 'preparatory' || name == 'kg' || name == 'kindergarten') return 1;
      final match = RegExp(r'^(?:grade|class)?\s*(\d+)$').firstMatch(name);
      if (match != null) return 2 + int.parse(match.group(1)!);
      return 1000;
    }
    final byRank = rank(a).compareTo(rank(b));
    return byRank != 0 ? byRank : a.toLowerCase().compareTo(b.toLowerCase());
  }

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() { _loading = true; _error = null; });
    try {
      final attendance = await _db.collection('attendance_records')
          .where('dateKey', isEqualTo: _dateKey).get();
      final absentRows = attendance.docs.where((doc) => doc.data()['status'] == 'absent').toList();
      final byStudent = <String, Map<String, dynamic>>{};
      for (final row in absentRows) {
        final data = row.data();
        final id = (data['studentId'] ?? '').toString();
        if (id.isEmpty) continue;
        byStudent.putIfAbsent(id, () => {
          'studentId': id,
          'class': (data['class'] ?? '').toString(),
          'section': (data['section'] ?? '').toString(),
          'courses': <String>{},
          'statuses': <String>{},
        });
        (byStudent[id]!['courses'] as Set<String>).add((data['courseId'] ?? '').toString());
        (byStudent[id]!['statuses'] as Set<String>).add((data['status'] ?? '').toString());
      }

      final studentIds = byStudent.keys.toList();
      for (var start = 0; start < studentIds.length; start += 30) {
        final chunk = studentIds.skip(start).take(30).toList();
        final docs = await _db.collection('students')
            .where(FieldPath.documentId, whereIn: chunk).get();
        for (final studentDoc in docs.docs) {
          final student = studentDoc.data();
          final entry = byStudent[studentDoc.id];
          if (entry == null) continue;
          final extra = student['additionalData'];
          entry['name'] = (student['fullName'] ?? '').toString();
          entry['roll'] = (student['rollNumber'] ?? '').toString();
          entry['phone'] = extra is Map ? (extra['phone'] ?? '').toString().trim() : '';
        }
      }

      final followUpSnapshot = await _db.collection('absence_followups')
          .where('dateKey', isEqualTo: _dateKey).get();
      final followUpsByStudent = <String, Map<String, dynamic>>{
        for (final doc in followUpSnapshot.docs)
          (doc.data()['studentId'] ?? '').toString(): doc.data(),
      };
      final entries = <_AbsenceEntry>[];
      for (final entry in byStudent.values) {
        final id = entry['studentId'] as String;
        final followUp = followUpsByStudent[id];
        entries.add(_AbsenceEntry(
          studentId: id,
          name: (entry['name'] ?? 'Student record unavailable').toString(),
          roll: (entry['roll'] ?? '').toString(),
          className: entry['class'] as String,
          section: entry['section'] as String,
          phone: (entry['phone'] ?? '').toString(),
          courses: (entry['courses'] as Set<String>).where((e) => e.isNotEmpty).toList()..sort(),
          needsReview: !isConfirmedFullDayAbsence(entry['statuses'] as Set<String>),
          statuses: (entry['statuses'] as Set<String>).toList()..sort(),
          called: followUp?['called'] == true,
          reason: (followUp?['reason'] ?? '').toString(),
        ));
      }
      entries.sort((a, b) {
        final classCompare = _classOrder(a.className, b.className);
        if (classCompare != 0) return classCompare;
        final sectionCompare = a.section.compareTo(b.section);
        if (sectionCompare != 0) return sectionCompare;
        return a.name.toLowerCase().compareTo(b.name.toLowerCase());
      });
      if (mounted) setState(() { _entries = entries; _loading = false; });
    } catch (error) {
      if (mounted) setState(() { _error = 'Unable to load absence follow-ups: $error'; _loading = false; });
    }
  }

  Future<void> _call(_AbsenceEntry entry) async {
    if (entry.phone.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('No phone number is saved for this student. Edit the student record to add one.')));
      return;
    }
    final uri = Uri(scheme: 'tel', path: entry.phone);
    if (!await launchUrl(uri)) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Could not open the phone dialer.')));
    }
  }

  Future<void> _recordCall(_AbsenceEntry entry) async {
    final controller = TextEditingController(text: entry.reason);
    final reason = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Call follow-up: ${entry.name}'),
        content: TextField(
          controller: controller,
          autofocus: true,
          maxLines: 3,
          maxLength: 500,
          decoration: const InputDecoration(
            labelText: 'Reason given by parent / guardian',
            hintText: 'e.g. fever, transport issue, family matter',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(context, controller.text.trim()), child: const Text('Save call details')),
        ],
      ),
    );
    controller.dispose();
    if (reason == null || reason.trim().isEmpty) return;
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    try {
      final ref = _db.collection('absence_followups').doc('${entry.studentId}_$_dateKey');
      final existing = await ref.get();
      final callFields = {
        'called': true,
        'reason': reason.trim(),
        'calledAt': FieldValue.serverTimestamp(),
        'calledBy': uid,
        'updatedAt': FieldValue.serverTimestamp(),
      };
      if (existing.exists) {
        await ref.update(callFields);
      } else {
        await ref.set({
          'studentId': entry.studentId,
          'class': entry.className,
          'section': entry.section,
          'dateKey': _dateKey,
          ...callFields,
          'createdAt': FieldValue.serverTimestamp(),
        });
      }
      await _load();
    } catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Could not save call details: $error')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Absence Follow-up'),
        actions: [
          IconButton(tooltip: 'Choose date', icon: const Icon(Icons.calendar_month), onPressed: () async {
            final picked = await showDatePicker(context: context, initialDate: _date, firstDate: DateTime(2000), lastDate: DateTime(2100));
            if (picked != null) { setState(() { _date = picked; }); _load(); }
          }),
          IconButton(tooltip: 'Refresh', onPressed: _load, icon: const Icon(Icons.refresh)),
        ],
      ),
      body: StreamBuilder<Map<String, List<String>>>(
        stream: _registry.watchActiveClasses(),
        builder: (context, snapshot) {
          final classes = (snapshot.data?.keys.toList() ?? <String>[])..sort(_classOrder);
          final sections = _classFilter == null ? <String>[] : (snapshot.data?[_classFilter] ?? <String>[]);
          final filtered = _entries.where((e) =>
            (_classFilter == null || e.className == _classFilter) &&
            (_sectionFilter == null || e.section == _sectionFilter)).toList();
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text('Absent students • $_dateKey', style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 4),
              const Text('Call the parent or guardian, then record the explanation and follow-up status.'),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                value: _classFilter,
                decoration: const InputDecoration(labelText: 'Class', border: OutlineInputBorder()),
                items: [const DropdownMenuItem(value: null, child: Text('All classes')), ...classes.map((c) => DropdownMenuItem(value: c, child: Text(c)))],
                onChanged: (value) => setState(() { _classFilter = value; _sectionFilter = null; }),
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                value: _sectionFilter,
                decoration: const InputDecoration(labelText: 'Section', border: OutlineInputBorder()),
                items: [const DropdownMenuItem(value: null, child: Text('All sections')), ...sections.map((s) => DropdownMenuItem(value: s, child: Text(s)))],
                onChanged: _classFilter == null ? null : (value) => setState(() => _sectionFilter = value),
              ),
              const SizedBox(height: 10),
              Text('Showing ${filtered.where((e) => !e.needsReview).length} confirmed full-day absence(s)', style: Theme.of(context).textTheme.labelLarge),
              if (filtered.any((e) => e.needsReview))
                const Padding(
                  padding: EdgeInsets.only(top: 8),
                  child: Text('Some students have mixed attendance statuses (absent plus present, late or excused). Review these records before calling; they are excluded from the confirmed full-day absence count.'),
                ),
              if (snapshot.hasError) Text('Class registry could not be loaded: ${snapshot.error}'),
              if (_loading) const Padding(padding: EdgeInsets.all(24), child: Center(child: CircularProgressIndicator())),
              if (_error != null) Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
              if (!_loading && _error == null && filtered.isEmpty) const Padding(padding: EdgeInsets.all(24), child: Text('No absent students found for this date and filter.')),
              if (!_loading) ...filtered.map((entry) => Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(children: [
                      Expanded(child: Text(entry.name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16))),
                      Chip(label: Text(entry.needsReview ? 'Review records' : (entry.called ? 'Called' : 'Not called')), avatar: Icon(entry.needsReview ? Icons.warning_amber : (entry.called ? Icons.check_circle : Icons.phone_missed), size: 16)),
                    ]),
                    Text('Class: ${entry.className}  •  Section: ${entry.section}  •  Roll: ${entry.roll}'),
                    Text(entry.phone.isEmpty ? 'Phone: Not provided' : 'Phone: ${entry.phone}'),
                    if (entry.courses.isNotEmpty) Text('Absent in: ${entry.courses.join(', ')}'),
                    if (entry.needsReview) Text('Recorded statuses: ${entry.statuses.join(', ')}. Confirm the class attendance records before contacting the family.'),
                    if (entry.reason.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 6), child: Text('Parent reason: ${entry.reason}')),
                    const SizedBox(height: 8),
                    Wrap(spacing: 8, children: [
                      if (!entry.needsReview) ...[
                        OutlinedButton.icon(onPressed: () => _call(entry), icon: const Icon(Icons.call), label: const Text('Call')),
                        FilledButton.tonalIcon(onPressed: () => _recordCall(entry), icon: const Icon(Icons.edit_note), label: Text(entry.called ? 'Update call record' : 'Mark called & add reason')),
                      ],
                    ]),
                  ]),
                ),
              )),
            ],
          );
        },
      ),
      bottomNavigationBar: const AdminBottomNav(currentRoute: AppRoutes.reports),
    );
  }
}

class _AbsenceEntry {
  final String studentId, name, roll, className, section, phone, reason;
  final List<String> courses, statuses;
  final bool called, needsReview;
  const _AbsenceEntry({required this.studentId, required this.name, required this.roll, required this.className, required this.section, required this.phone, required this.courses, required this.statuses, required this.needsReview, required this.called, required this.reason});
}
