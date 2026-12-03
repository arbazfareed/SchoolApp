import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:school_system/presentation/widgets/Admin/Common/admin_bottom_nav.dart';
import 'package:school_system/routes/app_routes.dart';

class ManageSectionsScreen extends StatefulWidget {
  const ManageSectionsScreen({super.key, this.initialClassId});

  /// When opened from a class row, edit that exact class rather than silently
  /// selecting the first class in the registry.
  final String? initialClassId;

  @override
  State<ManageSectionsScreen> createState() => _ManageSectionsScreenState();
}

class _ManageSectionsScreenState extends State<ManageSectionsScreen> {
  final db = FirebaseFirestore.instance;
  final classController = TextEditingController();
  final sectionController = TextEditingController();
  String? selectedClass;
  bool busy = false;

  @override
  void initState() {
    super.initState();
    selectedClass = widget.initialClassId;
  }

  @override
  void dispose() {
    classController.dispose();
    sectionController.dispose();
    super.dispose();
  }

  void msg(String text) {
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> addClass() async {
    final name = classController.text.trim();
    if (name.isEmpty || name.length > 80) {
      msg('Class name is required and must be at most 80 characters.');
      return;
    }
    if (busy) return;
    setState(() => busy = true);
    try {
      final ref = db.collection('school_classes').doc(name);
      await db.runTransaction((tx) async {
        final existing = await tx.get(ref);
        if (existing.exists) throw StateError('Class already exists.');
        final now = Timestamp.now();
        tx.set(ref, {
          'className': name,
          'sections': <String>[],
          'active': true,
          'createdAt': now,
          'updatedAt': now,
        });
      });
      classController.clear();
      msg('Class created.');
    } catch (e) {
      msg(e.toString().contains('already exists')
          ? 'This class already exists.'
          : 'Could not create class: $e');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> changeSection(String name, bool add) async {
    final classId = selectedClass;
    if (classId == null || busy) return;
    final sectionName = name.trim();
    if (sectionName.isEmpty || sectionName.length > 20) {
      msg('Section name is required and must be at most 20 characters.');
      return;
    }
    final ref = db.collection('school_classes').doc(classId);
    setState(() => busy = true);
    try {
      await db.runTransaction((tx) async {
        final snap = await tx.get(ref);
        if (!snap.exists || snap.data()?['className'] != classId) {
          throw StateError('This class uses a legacy registry record and cannot be edited here. Create a canonical class record first.');
        }
        final rawSections = snap.data()?['sections'];
        final sections = rawSections is List
            ? rawSections.whereType<String>().toList()
            : <String>[];
        if (add) {
          if (sections.contains(sectionName)) throw StateError('Section already exists.');
          if (sections.length >= 100) throw StateError('Maximum 100 sections reached.');
          sections.add(sectionName);
        } else {
          if (!sections.contains(sectionName)) throw StateError('Section not found.');
          sections.remove(sectionName);
        }
        sections.sort();
        tx.update(ref, {'sections': sections, 'updatedAt': Timestamp.now()});
      });
      sectionController.clear();
      msg(add ? 'Section added.' : 'Section removed.');
    } catch (e) {
      final error = e.toString();
      msg(error.contains('already exists')
          ? 'Section already exists.'
          : error.contains('legacy registry')
              ? 'This legacy class is read-only. Create a canonical class record before changing its sections.'
              : 'Update failed: $e');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Class & Section Registry')),
        bottomNavigationBar: const AdminBottomNav(currentRoute: AppRoutes.manageClasses),
        body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          // Fetch without orderBy so legacy documents lacking className remain visible.
          stream: db.collection('school_classes').snapshots(),
          builder: (context, snap) {
            if (snap.hasError) return Center(child: Text('Registry error: ${snap.error}'));
            if (!snap.hasData) return const Center(child: CircularProgressIndicator());

            final docs = snap.data!.docs.toList()
              ..sort((a, b) {
                final aRaw = a.data()['className'];
                final bRaw = b.data()['className'];
                final aName = aRaw is String && aRaw.trim().isNotEmpty ? aRaw.trim() : a.id;
                final bName = bRaw is String && bRaw.trim().isNotEmpty ? bRaw.trim() : b.id;
                return aName.toLowerCase().compareTo(bName.toLowerCase());
              });

            if (selectedClass == null && docs.isNotEmpty) {
              selectedClass = docs.first.id;
            }
            QueryDocumentSnapshot<Map<String, dynamic>>? current;
            for (final doc in docs) {
              if (doc.id == selectedClass) {
                current = doc;
                break;
              }
            }

            return ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      children: [
                        TextField(
                          controller: classController,
                          maxLength: 80,
                          decoration: const InputDecoration(labelText: 'New class / grade name'),
                        ),
                        const SizedBox(height: 8),
                        FilledButton(
                          onPressed: busy ? null : addClass,
                          child: const Text('Create class'),
                        ),
                      ],
                    ),
                  ),
                ),
                if (docs.isEmpty) const Text('No classes registered yet.'),
                if (docs.isNotEmpty)
                  DropdownButtonFormField<String>(
                    value: current?.id,
                    decoration: const InputDecoration(labelText: 'Select class'),
                    items: docs.map((d) {
                      final rawName = d.data()['className'];
                      final label = rawName is String && rawName.trim().isNotEmpty
                          ? rawName.trim()
                          : '${d.id} (legacy)';
                      return DropdownMenuItem(value: d.id, child: Text(label));
                    }).toList(),
                    onChanged: busy ? null : (v) => setState(() => selectedClass = v),
                  ),
                if (selectedClass != null && current == null)
                  const Padding(
                    padding: EdgeInsets.only(top: 12),
                    child: Text('The selected class is no longer in the registry. Choose another class.'),
                  ),
                if (current != null) ...[
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Sections for ${current.data()['className'] is String ? current.data()['className'] : current.id}',
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                          if (current.data()['className'] != current.id)
                            const Padding(
                              padding: EdgeInsets.symmetric(vertical: 8),
                              child: Text('Legacy class record: section changes are disabled until the record is migrated to the canonical schema.'),
                            ),
                          ...((current.data()['sections'] is List
                                  ? (current.data()['sections'] as List).whereType<String>().toList()
                                  : <String>[])
                                ..sort())
                              .map((section) => ListTile(
                                    title: Text('Section $section'),
                                    trailing: IconButton(
                                      icon: const Icon(Icons.delete_outline),
                                      onPressed: busy || current!.data()['className'] != current!.id
                                          ? null
                                          : () => changeSection(section, false),
                                    ),
                                  )),
                          TextField(
                            controller: sectionController,
                            maxLength: 20,
                            enabled: current.data()['className'] == current.id,
                            decoration: const InputDecoration(labelText: 'Section name (e.g. A, Blue, 1)'),
                          ),
                          FilledButton(
                            onPressed: busy || current.data()['className'] != current.id
                                ? null
                                : () => changeSection(sectionController.text, true),
                            child: const Text('Add section'),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ],
            );
          },
        ),
      );
}
