import 'package:flutter/material.dart';
import 'package:school_system/presentation/widgets/Admin/Common/admin_bottom_nav.dart';
import 'package:school_system/routes/app_routes.dart';
import '../../../../data/models/course_model.dart';
import '../../../../data/repositories/course_repository.dart';

class AdminCoursesScreen extends StatefulWidget {
  const AdminCoursesScreen({super.key});
  @override
  State<AdminCoursesScreen> createState() => _AdminCoursesScreenState();
}

class _AdminCoursesScreenState extends State<AdminCoursesScreen> {
  final CourseRepository _repo = CourseRepository();

  Future<void> _form([CourseModel? course]) async {
    final name = TextEditingController(text: course?.name ?? '');
    final code = TextEditingController(text: course?.code ?? '');
    final description = TextEditingController(text: course?.description ?? '');
    final grade = TextEditingController(text: course?.gradeLevel ?? '');
    final formKey = GlobalKey<FormState>();
    try {
      await showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(course == null ? 'Add course' : 'Edit course'),
          content: SingleChildScrollView(
            child: Form(
              key: formKey,
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                TextFormField(controller: name, decoration: const InputDecoration(labelText: 'Course name'), validator: (v) => v == null || v.trim().isEmpty ? 'Required' : null),
                TextFormField(controller: code, decoration: const InputDecoration(labelText: 'Course code'), validator: (v) => v == null || v.trim().isEmpty ? 'Required' : null),
                TextFormField(controller: grade, decoration: const InputDecoration(labelText: 'Grade / Class'), validator: (v) => v == null || v.trim().isEmpty ? 'Required' : null),
                TextFormField(controller: description, decoration: const InputDecoration(labelText: 'Description'), maxLines: 3),
              ]),
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
            FilledButton(onPressed: () async {
              if (!formKey.currentState!.validate()) return;
              Navigator.pop(ctx);
              try {
                if (course == null) {
                  await _repo.createCourse(name: name.text.trim(), code: code.text.trim(), description: description.text.trim(), gradeLevel: grade.text.trim());
                } else {
                  await _repo.updateCourse(CourseModel(id: course.id, name: name.text.trim(), code: code.text.trim(), description: description.text.trim(), gradeLevel: grade.text.trim(), active: course.active, createdAt: course.createdAt, updatedAt: DateTime.now()));
                }
                if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Course saved')));
              } catch (e) {
                if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Save failed: $e')));
              }
            }, child: const Text('Save')),
          ],
        ),
      );
    } finally {
      name.dispose(); code.dispose(); description.dispose(); grade.dispose();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Course management')),
      floatingActionButton: FloatingActionButton.extended(onPressed: () => _form(), icon: const Icon(Icons.add), label: const Text('Add course')),
      body: StreamBuilder<List<CourseModel>>(
        stream: _repo.watchCourses(),
        builder: (context, snapshot) {
          if (snapshot.hasError) return Center(child: Text('Unable to load courses. Check access and connection.\n${snapshot.error}'));
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
          final courses = snapshot.data!;
          if (courses.isEmpty) return const Center(child: Text('No courses yet. Tap Add course to create one.'));
          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: courses.length,
            separatorBuilder: (_, __) => const SizedBox(height: 8),
            itemBuilder: (context, index) {
              final course = courses[index];
              return Card(
                child: ListTile(
                  leading: CircleAvatar(backgroundColor: theme.colorScheme.primaryContainer, child: Icon(Icons.menu_book, color: theme.colorScheme.onPrimaryContainer)),
                  title: Text(course.name),
                  subtitle: Text('${course.code} • Grade ${course.gradeLevel}\n${course.description.isEmpty ? 'No description' : course.description}', maxLines: 3, overflow: TextOverflow.ellipsis),
                  isThreeLine: true,
                  onTap: () => _form(course),
                  trailing: PopupMenuButton<String>(
                    onSelected: (choice) async {
                      try {
                        if (choice == 'edit') await _form(course);
                        if (choice == 'toggle') await _repo.setCourseActive(course.id, !course.active);
                      } catch (e) {
                        if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Action failed: $e')));
                      }
                    },
                    itemBuilder: (_) => [
                      const PopupMenuItem(value: 'edit', child: Text('Edit')),
                      PopupMenuItem(value: 'toggle', child: Text(course.active ? 'Deactivate' : 'Activate')),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
      bottomNavigationBar: const AdminBottomNav(currentRoute: AppRoutes.manageClasses),
    );
  }
}
