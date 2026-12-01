import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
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
      backgroundColor: theme.colorScheme.background,
      appBar: AppBar(title: const Text('Classes Management')),
      bottomNavigationBar: const AdminBottomNav(currentRoute: AppRoutes.manageClasses),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: db.collection('school_classes').orderBy('className').snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) return Center(child: Text('Unable to load class registry: ${snapshot.error}'));
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
          final docs = snapshot.data!.docs;
          if (docs.isEmpty) return const Center(child: Text('No classes registered. Add a class in Class & Section Registry.'));
          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: docs.length,
            itemBuilder: (context, i) {
              final doc = docs[i];
              final data = doc.data();
              final sections = List<String>.from(data['sections'] ?? [])..sort();
              final active = data['active'] == true;
              return Card(
                child: ListTile(
                  leading: CircleAvatar(child: Icon(Icons.school, color: theme.colorScheme.primary)),
                  title: Text(doc.id),
                  subtitle: Text('${sections.length} section(s): ${sections.isEmpty ? 'none' : sections.join(', ')} • ${active ? 'Active' : 'Inactive'}'),
                  isThreeLine: true,
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.pushNamed(context, AppRoutes.manageSections),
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
