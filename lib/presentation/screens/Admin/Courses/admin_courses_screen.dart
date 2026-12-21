import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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
    // Firestore generates the same kind of ID used by document references.
    // Allocate it before displaying the form so the admin sees it immediately.
    final courseId = course?.id ?? _repo.generateCourseId();
    final name = TextEditingController(text: course?.name ?? '');
    final code = TextEditingController(text: course?.code ?? '');
    final description = TextEditingController(text: course?.description ?? '');
    final grade = TextEditingController(text: course?.gradeLevel ?? '');
    final classSnapshot = await FirebaseFirestore.instance
        .collection('school_classes')
        .where('active', isEqualTo: true)
        .get();
    final registeredClasses = classSnapshot.docs
        .where((doc) => doc.data()['className'] == doc.id)
        .map((doc) => doc.id)
        .toList()
      ..sort();
    if (course != null && !registeredClasses.contains(course.gradeLevel)) {
      registeredClasses.add(course.gradeLevel);
    }
    if (grade.text.isEmpty && registeredClasses.isNotEmpty) {
      grade.text = registeredClasses.first;
    }
    final formKey = GlobalKey<FormState>();
    try {
      await showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(course == null ? 'Add course' : 'Edit course'),
          content: SingleChildScrollView(
            child: Form(
              key: formKey,
              child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
                InputDecorator(
                  decoration: const InputDecoration(
                    labelText: 'Course ID (generated automatically)',
                    helperText: 'Permanent ID used by assignments and enrollments. It cannot be changed after creation.',
                    border: OutlineInputBorder(),
                  ),
                  child: Row(children: [
                    Expanded(child: SelectableText(courseId, key: const Key('course-id-value'))),
                    IconButton(
                      tooltip: 'Copy Course ID',
                      onPressed: () {
                        Clipboard.setData(ClipboardData(text: courseId));
                        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Course ID copied')));
                      },
                      icon: const Icon(Icons.copy),
                    ),
                  ]),
                ),
                const SizedBox(height: 12),
                TextFormField(controller: name, decoration: const InputDecoration(labelText: 'Course name'), maxLength: 120, validator: (v) => v == null || v.trim().isEmpty ? 'Required' : null),
                TextFormField(controller: code, decoration: const InputDecoration(labelText: 'Course code'), maxLength: 30, validator: (v) => v == null || v.trim().isEmpty ? 'Required' : null),
                if (registeredClasses.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 8),
                    child: Text('Create an active class in Class & Section Registry before creating a course.'),
                  )
                else
                  DropdownButtonFormField<String>(
                    value: registeredClasses.contains(grade.text) ? grade.text : registeredClasses.first,
                    decoration: const InputDecoration(
                      labelText: 'Class / Grade (from registry)',
                      helperText: 'Only registered active classes can be selected.',
                    ),
                    items: registeredClasses
                        .map((className) => DropdownMenuItem(
                              value: className,
                              child: Text(className),
                            ))
                        .toList(),
                    onChanged: (value) {
                      if (value != null) grade.text = value;
                    },
                    validator: (value) => value == null || value.trim().isEmpty
                        ? 'Select a registered class'
                        : null,
                  ),
                TextFormField(controller: description, decoration: const InputDecoration(labelText: 'Description'), maxLength: 2000, maxLines: 3),
              ]),
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
            FilledButton(onPressed: () async {
              if (registeredClasses.isEmpty || !formKey.currentState!.validate()) return;
              Navigator.pop(ctx);
              try {
                if (course == null) {
                  await _repo.createCourse(id: courseId, name: name.text.trim(), code: code.text.trim(), description: description.text.trim(), gradeLevel: grade.text.trim());
                } else {
                  // Keep the original document ID immutable; renaming a course
                  // must not orphan teacher assignments or student enrollments.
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
      name.dispose();
      code.dispose();
      description.dispose();
      grade.dispose();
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
                  subtitle: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                    Text('Course ID: ${course.id}', key: Key('course-id-${course.id}')),
                    Text('Code: ${course.code} • Grade: ${course.gradeLevel}'),
                    Text(course.description.isEmpty ? 'No description' : course.description, maxLines: 2, overflow: TextOverflow.ellipsis),
                    Text(course.active ? 'Active' : 'Inactive', style: TextStyle(color: course.active ? theme.colorScheme.primary : theme.colorScheme.error)),
                  ]),
                  isThreeLine: true,
                  onTap: () => _form(course),
                  trailing: PopupMenuButton<String>(
                    onSelected: (choice) async {
                      if (choice == 'edit') {
                        await _form(course);
                        return;
                      }
                      if (choice != 'toggle') return;

                      // Ask for confirmation only when turning an active course off.
                      if (course.active) {
                        final confirmed = await showDialog<bool>(
                          context: context,
                          builder: (dialogContext) => AlertDialog(
                            title: const Text('Deactivate course?'),
                            content: Text(
                              '“${course.name}” will no longer be available for new teacher assignments or student enrollments. Existing active assignments or enrollments must be deactivated first.',
                            ),
                            actions: [
                              TextButton(
                                onPressed: () => Navigator.pop(dialogContext, false),
                                child: const Text('Cancel'),
                              ),
                              FilledButton(
                                onPressed: () => Navigator.pop(dialogContext, true),
                                child: const Text('Deactivate'),
                              ),
                            ],
                          ),
                        );
                        if (confirmed != true || !mounted) return;
                      }

                      try {
                        await _repo.setCourseActive(course.id, !course.active);
                        if (!mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text(course.active
                              ? 'Course deactivated.'
                              : 'Course activated.')),
                        );
                      } catch (e) {
                        if (!mounted) return;
                        final message = e.toString().replaceFirst('Bad state: ', '');
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text(message.startsWith('StateError:')
                              ? message.replaceFirst('StateError: ', '')
                              : 'Course status could not be changed: $message')),
                        );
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
