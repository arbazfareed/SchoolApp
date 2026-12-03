import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:school_system/presentation/widgets/Admin/Common/admin_bottom_nav.dart';
import 'package:school_system/routes/app_routes.dart';

/// Read-only directory of teacher accounts. Authentication account lifecycle
/// remains owned by Firebase Auth; this screen never edits role or credentials.
class AdminTeacherDirectoryScreen extends StatefulWidget {
  const AdminTeacherDirectoryScreen({super.key});

  @override
  State<AdminTeacherDirectoryScreen> createState() => _AdminTeacherDirectoryScreenState();
}

class _AdminTeacherDirectoryScreenState extends State<AdminTeacherDirectoryScreen> {
  final TextEditingController _searchController = TextEditingController();
  final Stream<QuerySnapshot<Map<String, dynamic>>> _teachers = FirebaseFirestore
      .instance
      .collection('users')
      .where('role', isEqualTo: 'teacher')
      .snapshots();

  String _search = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Teacher Directory'),
        centerTitle: true,
        actions: [
          IconButton(
            tooltip: 'Create teacher account',
            icon: const Icon(Icons.person_add_alt_1),
            onPressed: () => Navigator.pushNamed(context, AppRoutes.createTeacherAccount),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: TextField(
              controller: _searchController,
              onChanged: (value) => setState(() => _search = value.trim().toLowerCase()),
              decoration: InputDecoration(
                prefixIcon: const Icon(Icons.search),
                hintText: 'Search teachers by name or email',
                suffixIcon: _search.isEmpty
                    ? null
                    : IconButton(
                        tooltip: 'Clear search',
                        onPressed: () {
                          _searchController.clear();
                          setState(() => _search = '');
                        },
                        icon: const Icon(Icons.clear),
                      ),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ),
          Expanded(
            child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: _teachers,
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return _state(
                    icon: Icons.error_outline,
                    message: 'Unable to load teachers. Check admin access and try again.',
                    color: theme.colorScheme.error,
                  );
                }
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                final teachers = snapshot.data?.docs ?? [];
                final filtered = teachers.where((doc) {
                  final data = doc.data();
                  final name = (data['fullName'] ?? '').toString().toLowerCase();
                  final email = (data['email'] ?? '').toString().toLowerCase();
                  return name.contains(_search) || email.contains(_search);
                }).toList()
                  ..sort((a, b) => (a.data()['fullName'] ?? '')
                      .toString()
                      .toLowerCase()
                      .compareTo((b.data()['fullName'] ?? '').toString().toLowerCase()));

                if (teachers.isEmpty) {
                  return _state(
                    icon: Icons.people_outline,
                    message: 'No teacher accounts are registered yet.',
                  );
                }
                if (filtered.isEmpty) {
                  return _state(
                    icon: Icons.search_off,
                    message: 'No teachers match your search.',
                  );
                }

                return ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                  itemCount: filtered.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 8),
                  itemBuilder: (context, index) {
                    final data = filtered[index].data();
                    final name = (data['fullName'] ?? 'Unnamed teacher').toString().trim();
                    final email = (data['email'] ?? '').toString().trim();
                    final initials = name.isEmpty
                        ? 'T'
                        : name.split(RegExp(r'\s+')).where((part) => part.isNotEmpty).take(2).map((part) => part[0].toUpperCase()).join();
                    return Card(
                      child: ListTile(
                        leading: CircleAvatar(child: Text(initials.isEmpty ? 'T' : initials)),
                        title: Text(name.isEmpty ? 'Unnamed teacher' : name),
                        subtitle: Text(email.isEmpty ? 'No email on profile' : email),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () => Navigator.pushNamed(
                          context,
                          AppRoutes.teacherProfileDetails,
                          arguments: filtered[index].id,
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
      bottomNavigationBar: const AdminBottomNav(currentRoute: AppRoutes.manageTeachers),
    );
  }

  Widget _state({required IconData icon, required String message, Color? color}) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 44, color: color ?? Theme.of(context).disabledColor),
            const SizedBox(height: 12),
            Text(message, textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }
}
