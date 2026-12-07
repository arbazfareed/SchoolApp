import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:school_system/presentation/widgets/Admin/Common/admin_bottom_nav.dart';
import 'package:school_system/routes/app_routes.dart';

/// Paged directory of teacher accounts. The first page stays live while
/// subsequent pages are fetched on demand to avoid an unbounded initial read.
class AdminTeacherDirectoryScreen extends StatefulWidget {
  const AdminTeacherDirectoryScreen({super.key});

  @override
  State<AdminTeacherDirectoryScreen> createState() => _AdminTeacherDirectoryScreenState();
}

class _AdminTeacherDirectoryScreenState extends State<AdminTeacherDirectoryScreen> {
  static const int _pageSize = 50;

  final TextEditingController _searchController = TextEditingController();
  final Query<Map<String, dynamic>> _baseQuery = FirebaseFirestore.instance
      .collection('users')
      .where('role', isEqualTo: 'teacher')
      .orderBy(FieldPath.documentId);

  final List<QueryDocumentSnapshot<Map<String, dynamic>>> _additionalTeachers = [];
  String _search = '';
  bool _loadingMore = false;
  bool _hasMore = true;
  bool _hasLoadedAdditionalPage = false;
  Object? _loadMoreError;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadMore(
    List<QueryDocumentSnapshot<Map<String, dynamic>>> firstPage,
  ) async {
    if (_loadingMore || !_hasMore) return;
    final loaded = [...firstPage, ..._additionalTeachers];
    if (loaded.isEmpty) return;

    setState(() {
      _loadingMore = true;
      _loadMoreError = null;
    });
    try {
      final page = await _baseQuery
          .startAfterDocument(loaded.last)
          .limit(_pageSize)
          .get();
      if (!mounted) return;
      setState(() {
        _additionalTeachers.addAll(page.docs);
        _hasLoadedAdditionalPage = true;
        _hasMore = page.docs.length == _pageSize;
        _loadingMore = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loadMoreError = error;
        _loadingMore = false;
      });
    }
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
                hintText: 'Search loaded teachers by name or email',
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
              stream: _baseQuery.limit(_pageSize).snapshots(),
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

                final firstPage = snapshot.data?.docs ?? [];
                final allTeachersById = <String, QueryDocumentSnapshot<Map<String, dynamic>>>{
                  for (final teacher in [...firstPage, ..._additionalTeachers]) teacher.id: teacher,
                };
                final allTeachers = allTeachersById.values.toList();
                if (!_hasLoadedAdditionalPage) {
                  _hasMore = firstPage.length == _pageSize;
                }
                final filtered = allTeachers.where((doc) {
                  final data = doc.data();
                  final name = (data['fullName'] ?? '').toString().toLowerCase();
                  final email = (data['email'] ?? '').toString().toLowerCase();
                  return name.contains(_search) || email.contains(_search);
                }).toList()
                  ..sort((a, b) => (a.data()['fullName'] ?? '')
                      .toString()
                      .toLowerCase()
                      .compareTo((b.data()['fullName'] ?? '').toString().toLowerCase()));

                if (allTeachers.isEmpty) {
                  return _state(
                    icon: Icons.people_outline,
                    message: 'No teacher accounts are registered yet.',
                  );
                }

                return ListView(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                  children: [
                    if (filtered.isEmpty)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 24),
                        child: _state(
                          icon: Icons.search_off,
                          message: _hasMore
                              ? 'No matches in the loaded teachers. Load more records to continue searching.'
                              : 'No teachers match your search.',
                        ),
                      )
                    else
                      ...filtered.map((teacher) {
                        final data = teacher.data();
                        final name = (data['fullName'] ?? 'Unnamed teacher').toString().trim();
                        final email = (data['email'] ?? '').toString().trim();
                        final initials = name.isEmpty
                            ? 'T'
                            : name.split(RegExp(r'\s+')).where((part) => part.isNotEmpty).take(2).map((part) => part[0].toUpperCase()).join();
                        return Card(
                          child: ListTile(
                            leading: CircleAvatar(child: Text(initials.isEmpty ? 'T' : initials)),
                            title: Text(name.isEmpty ? 'Unnamed teacher' : name),
                            subtitle: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(email.isEmpty ? 'No email on profile' : email),
                                const SizedBox(height: 5),
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      data['accountDisabled'] == true
                                          ? Icons.pause_circle_outline
                                          : Icons.check_circle_outline,
                                      size: 15,
                                      color: data['accountDisabled'] == true
                                          ? theme.colorScheme.error
                                          : theme.colorScheme.primary,
                                    ),
                                    const SizedBox(width: 5),
                                    Text(
                                      data['accountDisabled'] == true
                                          ? 'Account disabled'
                                          : 'Account active',
                                      style: theme.textTheme.labelSmall?.copyWith(
                                        color: data['accountDisabled'] == true
                                            ? theme.colorScheme.error
                                            : theme.colorScheme.primary,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                            trailing: const Icon(Icons.chevron_right),
                            onTap: () => Navigator.pushNamed(
                              context,
                              AppRoutes.teacherProfileDetails,
                              arguments: teacher.id,
                            ),
                          ),
                        );
                      }),
                    if (_loadMoreError != null)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: Text(
                          'Could not load more teachers. Please try again.',
                          style: TextStyle(color: theme.colorScheme.error),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    if (_hasMore)
                      Padding(
                        padding: const EdgeInsets.only(top: 12),
                        child: Center(
                          child: OutlinedButton.icon(
                            onPressed: _loadingMore ? null : () => _loadMore(firstPage),
                            icon: _loadingMore
                                ? const SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(strokeWidth: 2),
                                  )
                                : const Icon(Icons.expand_more),
                            label: Text(_loadingMore ? 'Loading...' : 'Load more teachers'),
                          ),
                        ),
                      ),
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text(
                        'Showing ${allTeachers.length} loaded teacher(s)',
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodySmall,
                      ),
                    ),
                  ],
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
