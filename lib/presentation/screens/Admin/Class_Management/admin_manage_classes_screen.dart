import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:school_system/presentation/screens/Admin/Class_Management/classes/manage_sections_screen.dart';
import 'package:school_system/presentation/widgets/Admin/Common/admin_bottom_nav.dart';
import 'package:school_system/routes/app_routes.dart';

/// Class overview backed by the canonical school_classes registry.
class AdminManageClassesScreen extends StatelessWidget {
  const AdminManageClassesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final db = FirebaseFirestore.instance;
    final theme = Theme.of(context);
    return Scaffold(
      backgroundColor: theme.colorScheme.surface,
      appBar: AppBar(
        title: const Text('Classes Management'),
        actions: [
          IconButton(
            tooltip: 'Class timetable',
            icon: const Icon(Icons.calendar_month),
            onPressed: () => Navigator.pushNamed(context, AppRoutes.classSchedule),
          ),
        ],
      ),
      bottomNavigationBar: const AdminBottomNav(currentRoute: AppRoutes.manageClasses),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        // Do not order by className: legacy records may not contain that field.
        stream: db.collection('school_classes').snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(child: Text('Unable to load class registry: ${snapshot.error}'));
          }
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
          final docs = snapshot.data!.docs.toList()
            ..sort((a, b) {
              final aName = a.data()['className'];
              final bName = b.data()['className'];
              final aLabel = aName is String && aName.trim().isNotEmpty ? aName.trim() : a.id;
              final bLabel = bName is String && bName.trim().isNotEmpty ? bName.trim() : b.id;
              return aLabel.toLowerCase().compareTo(bLabel.toLowerCase());
            });
          if (docs.isEmpty) {
            return const Center(child: Text('No classes registered. Add a class in Class & Section Registry.'));
          }
          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: docs.length,
            itemBuilder: (context, i) {
              final doc = docs[i];
              final data = doc.data();
              final rawSections = data['sections'];
              final sections = rawSections is List
                  ? (rawSections.whereType<String>().toList()..sort())
                  : <String>[];
              final rawName = data['className'];
              final name = rawName is String && rawName.trim().isNotEmpty
                  ? rawName.trim()
                  : doc.id;
              final active = data['active'] == true;
              return Card(
                child: ListTile(
                  leading: CircleAvatar(child: Icon(Icons.school, color: theme.colorScheme.primary)),
                  title: Text(name),
                  subtitle: Text('${sections.length} section(s): ${sections.isEmpty ? 'none' : sections.join(', ')} • ${active ? 'Active' : 'Inactive'}'),
                  isThreeLine: true,
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => ManageSectionsScreen(initialClassId: doc.id),
                    ),
                  ),
                ),
              );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.pushNamed(context, AppRoutes.manageSections),
        icon: const Icon(Icons.edit_note),
        label: const Text('Manage registry'),
      ),
    );
  }
}
