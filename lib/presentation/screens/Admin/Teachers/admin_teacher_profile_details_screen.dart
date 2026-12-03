import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter/material.dart';
import 'package:school_system/presentation/widgets/Admin/Common/admin_bottom_nav.dart';
import 'package:school_system/routes/app_routes.dart';

/// Admin-managed teacher profile. All privileged writes are performed by
/// admin-checked callable functions; the client never edits roles or Auth state.
class AdminTeacherProfileDetailsScreen extends StatelessWidget {
  final String teacherDocumentId;

  const AdminTeacherProfileDetailsScreen({
    super.key,
    required this.teacherDocumentId,
  });

  static const Map<String, String> _detailLabels = {
    'phone': 'Phone',
    'subject': 'Subject',
    'department': 'Department',
    'qualification': 'Qualification',
    'experience': 'Experience',
    'address': 'Address',
  };

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Teacher Profile'), centerTitle: true),
      body: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance.collection('users').doc(teacherDocumentId).snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return _message(context, icon: Icons.error_outline,
                text: 'Unable to load this teacher profile. Check admin access and try again.');
          }
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (!snapshot.hasData || !snapshot.data!.exists) {
            return _message(context, icon: Icons.person_off_outlined,
                text: 'This teacher profile is no longer available.');
          }

          final data = snapshot.data!.data() ?? <String, dynamic>{};
          if ((data['role'] ?? '').toString().trim().toLowerCase() != 'teacher') {
            return _message(context, icon: Icons.verified_user_outlined,
                text: 'This account is no longer registered as a teacher.');
          }

          final name = (data['fullName'] ?? '').toString().trim();
          final email = (data['email'] ?? '').toString().trim();
          final additional = data['additionalData'];
          final extra = additional is Map ? Map<String, dynamic>.from(additional) : <String, dynamic>{};
          final isDisabled = data['accountDisabled'] == true;

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    children: [
                      CircleAvatar(radius: 36, child: Text(_initials(name),
                          style: const TextStyle(fontSize: 22))),
                      const SizedBox(height: 12),
                      Text(name.isEmpty ? 'Unnamed teacher' : name,
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.titleLarge),
                      const SizedBox(height: 6),
                      Chip(
                        avatar: Icon(isDisabled ? Icons.pause_circle_outline : Icons.school_outlined, size: 18),
                        label: Text(isDisabled ? 'Account disabled' : 'Teacher'),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        alignment: WrapAlignment.center,
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          OutlinedButton.icon(
                            onPressed: () => _editTeacher(context, teacherDocumentId, data),
                            icon: const Icon(Icons.edit_outlined),
                            label: const Text('Edit profile'),
                          ),
                          OutlinedButton.icon(
                            onPressed: () => _changeAccountStatus(context, teacherDocumentId, isDisabled),
                            icon: Icon(isDisabled ? Icons.check_circle_outline : Icons.block_outlined),
                            label: Text(isDisabled ? 'Reactivate account' : 'Disable account'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              _section(context, 'Account information', [
                _row(context, Icons.email_outlined, 'Email',
                    email.isEmpty ? 'Not provided' : email),
                _row(context, Icons.badge_outlined, 'Account role', 'Teacher'),
                _row(context, Icons.calendar_today_outlined, 'Registered',
                    _formatDate(data['createdAt'])),
                _row(context, Icons.login_outlined, 'Last login',
                    _formatDate(data['lastLoginAt'])),
                _row(context, Icons.verified_user_outlined, 'Account status',
                    isDisabled ? 'Disabled' : 'Active'),
              ]),
              const SizedBox(height: 16),
              _section(
                context,
                'Professional and contact information',
                _detailLabels.entries.where((entry) {
                  final value = extra[entry.key] ?? data[entry.key];
                  return value != null && value.toString().trim().isNotEmpty;
                }).map((entry) {
                  final value = extra[entry.key] ?? data[entry.key];
                  return _row(context, _iconFor(entry.key), entry.value, value.toString().trim());
                }).toList(),
                emptyMessage: 'No additional teacher details are available.',
              ),
            ],
          );
        },
      ),
      bottomNavigationBar: const AdminBottomNav(currentRoute: AppRoutes.manageTeachers),
    );
  }

  static Future<void> _editTeacher(
    BuildContext context,
    String documentId,
    Map<String, dynamic> profile,
  ) async {
    final existing = profile['additionalData'];
    final extra = existing is Map ? Map<String, dynamic>.from(existing) : <String, dynamic>{};
    final controllers = <String, TextEditingController>{
      'fullName': TextEditingController(text: (profile['fullName'] ?? '').toString()),
      for (final key in _detailLabels.keys)
        key: TextEditingController(text: (extra[key] ?? profile[key] ?? '').toString()),
    };
    final formKey = GlobalKey<FormState>();
    var saving = false;
    try {
      await showDialog<void>(
        context: context,
        builder: (dialogContext) => StatefulBuilder(
          builder: (dialogContext, setDialogState) => AlertDialog(
            title: const Text('Edit teacher profile'),
            content: SizedBox(
              width: 440,
              child: SingleChildScrollView(
                child: Form(
                  key: formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TextFormField(
                        controller: controllers['fullName'],
                        decoration: const InputDecoration(labelText: 'Full name'),
                        validator: (value) {
                          final text = (value ?? '').trim();
                          return text.length < 2 || text.length > 50
                              ? 'Enter 2–50 characters' : null;
                        },
                      ),
                      for (final entry in _detailLabels.entries)
                        TextFormField(
                          controller: controllers[entry.key],
                          maxLines: entry.key == 'address' ? 2 : 1,
                          decoration: InputDecoration(labelText: entry.value),
                        ),
                    ],
                  ),
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: saving ? null : () => Navigator.pop(dialogContext),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: saving ? null : () async {
                  if (!formKey.currentState!.validate()) return;
                  setDialogState(() => saving = true);
                  try {
                    final payload = <String, dynamic>{
                      'teacherDocumentId': documentId,
                      for (final entry in controllers.entries)
                        entry.key: entry.value.text.trim(),
                    };
                    await FirebaseFunctions.instanceFor(region: 'us-central1')
                        .httpsCallable('updateTeacherProfile').call(payload);
                    if (dialogContext.mounted) Navigator.pop(dialogContext);
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Teacher profile updated.')),
                      );
                    }
                  } on FirebaseFunctionsException catch (error) {
                    setDialogState(() => saving = false);
                    ScaffoldMessenger.of(dialogContext).showSnackBar(
                      SnackBar(content: Text(error.message ?? 'Unable to update teacher profile.')),
                    );
                  } catch (_) {
                    setDialogState(() => saving = false);
                    ScaffoldMessenger.of(dialogContext).showSnackBar(
                      const SnackBar(content: Text('Unable to update teacher profile.')),
                    );
                  }
                },
                child: saving
                    ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                    : const Text('Save changes'),
              ),
            ],
          ),
        ),
      );
    } finally {
      for (final controller in controllers.values) {
        controller.dispose();
      }
    }
  }

  static Future<void> _changeAccountStatus(
    BuildContext context,
    String documentId,
    bool currentlyDisabled,
  ) async {
    final action = currentlyDisabled ? 'reactivate' : 'disable';
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(currentlyDisabled ? 'Reactivate teacher account?' : 'Disable teacher account?'),
        content: Text(currentlyDisabled
            ? 'This teacher will be able to sign in again.'
            : 'This teacher will no longer be able to sign in. Their profile, assignments and historical records will be kept.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Cancel')),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(currentlyDisabled ? 'Reactivate' : 'Disable'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    try {
      await FirebaseFunctions.instanceFor(region: 'us-central1')
          .httpsCallable('setTeacherAccountDisabled')
          .call({'teacherDocumentId': documentId, 'disabled': !currentlyDisabled});
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Teacher account $action' + (currentlyDisabled ? 'd.' : 'd.'))),
        );
      }
    } on FirebaseFunctionsException catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(error.message ?? 'Unable to $action teacher account.')),
        );
      }
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Unable to $action teacher account.')),
        );
      }
    }
  }

  static String _initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+')).where((part) => part.isNotEmpty);
    final selected = parts.take(2).map((part) => part[0].toUpperCase()).join();
    return selected.isEmpty ? 'T' : selected;
  }

  static String _formatDate(dynamic value) {
    DateTime? date;
    if (value is Timestamp) date = value.toDate();
    if (value is DateTime) date = value;
    if (date == null) return 'Not available';
    final local = date.toLocal();
    final day = local.day.toString().padLeft(2, '0');
    final month = local.month.toString().padLeft(2, '0');
    return '$day/$month/${local.year}';
  }

  static IconData _iconFor(String key) {
    switch (key) {
      case 'phone': return Icons.phone_outlined;
      case 'address': return Icons.location_on_outlined;
      case 'subject': return Icons.menu_book_outlined;
      case 'department': return Icons.account_tree_outlined;
      case 'qualification': return Icons.school_outlined;
      default: return Icons.work_outline;
    }
  }

  static Widget _section(BuildContext context, String title, List<Widget> rows,
      {String emptyMessage = 'No information available.'}) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 12),
            if (rows.isEmpty) Text(emptyMessage, style: Theme.of(context).textTheme.bodyMedium)
            else ...rows,
          ],
        ),
      ),
    );
  }

  static Widget _row(BuildContext context, IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: Theme.of(context).colorScheme.secondary),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: Theme.of(context).textTheme.labelMedium),
                const SizedBox(height: 3),
                SelectableText(value),
              ],
            ),
          ),
        ],
      ),
    );
  }

  static Widget _message(BuildContext context, {required IconData icon, required String text}) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 48, color: Theme.of(context).colorScheme.error),
            const SizedBox(height: 12),
            Text(text, textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }
}
