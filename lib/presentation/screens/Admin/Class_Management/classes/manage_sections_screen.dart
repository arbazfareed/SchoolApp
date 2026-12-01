import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:school_system/presentation/widgets/Admin/Common/admin_bottom_nav.dart';
import 'package:school_system/routes/app_routes.dart';

class ManageSectionsScreen extends StatefulWidget {
  const ManageSectionsScreen({super.key});
  @override State<ManageSectionsScreen> createState() => _ManageSectionsScreenState();
}
class _ManageSectionsScreenState extends State<ManageSectionsScreen> {
  final db = FirebaseFirestore.instance;
  final classController = TextEditingController();
  final sectionController = TextEditingController();
  String? selectedClass;
  bool busy = false;
  @override void dispose() { classController.dispose(); sectionController.dispose(); super.dispose(); }
  void msg(String text) { if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text))); }

  Future<void> addClass() async {
    final name = classController.text.trim();
    if (name.isEmpty || name.length > 80) { msg('Class name is required and must be at most 80 characters.'); return; }
    if (busy) return;
    setState(() => busy = true);
    try {
      final ref = db.collection('school_classes').doc(name);
      await db.runTransaction((tx) async {
        final existing = await tx.get(ref);
        if (existing.exists) throw StateError('Class already exists.');
        final now = Timestamp.now();
        tx.set(ref, {'className': name, 'sections': <String>[], 'active': true, 'createdAt': now, 'updatedAt': now});
      });
      classController.clear(); msg('Class created.');
    } catch (e) { msg(e.toString().contains('already exists') ? 'This class already exists.' : 'Could not create class: $e'); }
    finally { if (mounted) setState(() => busy = false); }
  }

  Future<void> changeSection(String name, bool add) async {
    final classId = selectedClass;
    if (classId == null || busy) return;
    if (name.trim().isEmpty || name.trim().length > 20) { msg('Section name is required and must be at most 20 characters.'); return; }
    final ref = db.collection('school_classes').doc(classId);
    setState(() => busy = true);
    try {
      await db.runTransaction((tx) async {
        final snap = await tx.get(ref);
        if (!snap.exists || snap.data()?['className'] != classId) throw StateError('Class registry record is invalid.');
        final sections = List<String>.from(snap.data()?['sections'] ?? []);
        if (add) {
          if (sections.contains(name.trim())) throw StateError('Section already exists.');
          if (sections.length >= 100) throw StateError('Maximum 100 sections reached.');
          sections.add(name.trim());
        } else {
          if (!sections.contains(name)) throw StateError('Section not found.');
          sections.remove(name);
        }
        sections.sort();
        tx.update(ref, {'sections': sections, 'updatedAt': Timestamp.now()});
      });
      sectionController.clear(); msg(add ? 'Section added.' : 'Section removed.');
    } catch (e) { msg(e.toString().contains('already exists') ? 'Section already exists.' : 'Update failed: $e'); }
    finally { if (mounted) setState(() => busy = false); }
  }

  @override Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Class & Section Registry')),
    bottomNavigationBar: const AdminBottomNav(currentRoute: AppRoutes.manageClasses),
    body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: db.collection('school_classes').orderBy('className').snapshots(),
      builder: (context, snap) {
        if (snap.hasError) return Center(child: Text('Registry error: ${snap.error}'));
        if (!snap.hasData) return const Center(child: CircularProgressIndicator());
        final docs = snap.data!.docs;
        final current = docs.where((d) => d.id == selectedClass).firstOrNull ?? (docs.isEmpty ? null : docs.first);
        if (current != null && selectedClass != current.id) selectedClass = current.id;
        return ListView(padding: const EdgeInsets.all(16), children: [
          Card(child: Padding(padding: const EdgeInsets.all(16), child: Column(children: [
            TextField(controller: classController, maxLength: 80, decoration: const InputDecoration(labelText: 'New class / grade name')),
            const SizedBox(height: 8), FilledButton(onPressed: busy ? null : addClass, child: const Text('Create class')),
          ]))),
          if (docs.isEmpty) const Text('No classes registered yet.'),
          if (docs.isNotEmpty) DropdownButtonFormField<String>(value: current?.id, decoration: const InputDecoration(labelText: 'Select class'), items: docs.map((d) => DropdownMenuItem(value: d.id, child: Text(d.id))).toList(), onChanged: busy ? null : (v) => setState(() => selectedClass = v)),
          if (current != null) Card(child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Sections for ${current.id}', style: Theme.of(context).textTheme.titleLarge),
            ...(List<String>.from(current.data()['sections'] ?? [])..sort()).map((s) => ListTile(title: Text('Section $s'), trailing: IconButton(icon: const Icon(Icons.delete_outline), onPressed: busy ? null : () => changeSection(s, false)))),
            TextField(controller: sectionController, maxLength: 20, decoration: const InputDecoration(labelText: 'Section name (e.g. A, Blue, 1)')),
            FilledButton(onPressed: busy ? null : () => changeSection(sectionController.text.trim(), true), child: const Text('Add section')),
          ]))),
        ]);
      },
    ),
  );
}
