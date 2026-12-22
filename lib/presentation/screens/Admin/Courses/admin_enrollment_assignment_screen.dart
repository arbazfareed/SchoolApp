import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:school_system/presentation/widgets/Admin/Common/admin_bottom_nav.dart';
import 'package:school_system/routes/app_routes.dart';
import 'admin_enrollment_student_picker.dart';

/// Admin enrollment and teacher assignment backed by the school class registry.
class AdminEnrollmentAssignmentScreen extends StatefulWidget {
  const AdminEnrollmentAssignmentScreen({super.key});
  @override
  State<AdminEnrollmentAssignmentScreen> createState() => _AdminEnrollmentAssignmentScreenState();
}

class _AdminEnrollmentAssignmentScreenState extends State<AdminEnrollmentAssignmentScreen> {
  final _db = FirebaseFirestore.instance;
  String? _courseId, _teacherId, _className, _section;
  bool _busy = false;

  Stream<QuerySnapshot<Map<String, dynamic>>> get _courses => _db.collection('courses').where('active', isEqualTo: true).snapshots();
  Stream<QuerySnapshot<Map<String, dynamic>>> get _teachers => _db.collection('users').where('role', isEqualTo: 'teacher').snapshots();
  Stream<QuerySnapshot<Map<String, dynamic>>> get _classes => _db.collection('school_classes').where('active', isEqualTo: true).snapshots();

  void _message(String text) { if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text))); }

  Future<void> _enroll(Map<String,dynamic> student, String studentId, Map<String,dynamic> course, String courseId, Map<String,dynamic> registry) async {
    if (_busy) return;
    final grade = (course['gradeLevel'] ?? '').toString().trim();
    final studentClass = (student['class'] ?? '').toString().trim();
    final section = (student['section'] ?? '').toString().trim();
    final registeredSections = List<String>.from(registry['sections'] ?? []);
    if (studentClass != grade || !registeredSections.contains(section)) {
      _message('Student class or section is not valid in the active class registry.'); return;
    }
    setState(() => _busy = true);
    try {
      final studentRef = _db.collection('students').doc(studentId);
      final courseRef = _db.collection('courses').doc(courseId);
      final classRef = _db.collection('school_classes').doc(grade);
      final enrollmentRef = _db.collection('enrollments').doc('${studentId}_${courseId}');
      final assignmentRef = _db.collection('course_assignments').doc('${courseId}_${grade}_${section}');
      await _db.runTransaction((tx) async {
        // Re-read all authoritative records inside the transaction. This
        // prevents a stale picker selection from enrolling a student after a
        // concurrent class/section transfer or course deactivation.
        final currentStudent = await tx.get(studentRef);
        final currentCourse = await tx.get(courseRef);
        final currentClass = await tx.get(classRef);
        final assignment = await tx.get(assignmentRef);
        final existing = await tx.get(enrollmentRef);
        if (!currentStudent.exists) {
          throw StateError('The selected student record no longer exists.');
        }
        final currentStudentData = currentStudent.data()!;
        final currentClassName = (currentStudentData['class'] ?? '').toString().trim();
        final currentSection = (currentStudentData['section'] ?? '').toString().trim();
        if (currentClassName != studentClass || currentSection != section) {
          throw StateError('The student class or section changed. Refresh the student list and try again.');
        }
        final courseData = currentCourse.data();
        if (!currentCourse.exists || courseData?['active'] != true ||
            (courseData?['gradeLevel'] ?? '').toString().trim() != currentClassName) {
          throw StateError('The selected course is no longer active for this student class.');
        }
        final classData = currentClass.data();
        final currentSections = List<String>.from(classData?['sections'] ?? const []);
        if (!currentClass.exists || classData?['active'] != true ||
            !currentSections.contains(currentSection)) {
          throw StateError('The student class or section is no longer active in the class registry.');
        }
        if (!assignment.exists || assignment.data()?['active'] != true) {
          throw StateError('Assign an active teacher to this course, class and section before enrolling students.');
        }
        final assignedTeacherId = (assignment.data()?['teacherId'] ?? '').toString();
        if (assignedTeacherId.isEmpty ||
            assignment.data()?['courseId'] != courseId ||
            assignment.data()?['class'] != currentClassName ||
            assignment.data()?['section'] != currentSection) {
          throw StateError('The teacher assignment is invalid. Refresh assignments and try again.');
        }
        final teacher = await tx.get(_db.collection('users').doc(assignedTeacherId));
        if (!teacher.exists || teacher.data()?['role'] != 'teacher' ||
            teacher.data()?['accountDisabled'] == true) {
          throw StateError('The assigned teacher account is missing or disabled. Assign an active teacher before enrolling students.');
        }
        if (existing.exists && existing.data()?['active'] == true) {
          throw StateError('Already enrolled.');
        }
        tx.set(enrollmentRef, {
          'studentId': studentId,
          'courseId': courseId,
          'class': currentClassName,
          'section': currentSection,
          'active': true,
          'createdAt': existing.exists
              ? (existing.data()?['createdAt'] ?? Timestamp.now())
              : Timestamp.now(),
          'studentName': (currentStudentData['fullName'] ?? '').toString().trim(),
          'rollNumber': (currentStudentData['rollNumber'] ?? '').toString().trim(),
        });
      });
      _message('Student enrolled successfully.');
    } catch (e) {
      final message = e.toString();
      if (message.contains('Already enrolled')) {
        _message('This student is already enrolled.');
      } else if (message.startsWith('Bad state: ')) {
        _message(message.replaceFirst('Bad state: ', ''));
      } else {
        _message('Enrollment failed: $e');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _assign(String courseId) async {
    if (_teacherId == null || _className == null || _section == null || _busy) return;
    final teacherId = _teacherId!;
    final className = _className!;
    final section = _section!;
    setState(() => _busy = true);
    try {
      final id = '${courseId}_${className}_${section}';
      final ref = _db.collection('course_assignments').doc(id);
      final courseRef = _db.collection('courses').doc(courseId);
      final classRef = _db.collection('school_classes').doc(className);
      final teacherRef = _db.collection('users').doc(teacherId);
      await _db.runTransaction((tx) async {
        final old = await tx.get(ref);
        final course = await tx.get(courseRef);
        final schoolClass = await tx.get(classRef);
        final teacher = await tx.get(teacherRef);
        if (!course.exists || course.data()?['active'] != true ||
            (course.data()?['gradeLevel'] ?? '').toString().trim() != className) {
          throw StateError('The selected course must be active and match the selected class.');
        }
        final sections = schoolClass.data()?['sections'];
        if (!schoolClass.exists || schoolClass.data()?['active'] != true ||
            sections is! List || !sections.contains(section)) {
          throw StateError('The selected class and section must be active in the class registry.');
        }
        if (!teacher.exists || teacher.data()?['role'] != 'teacher' ||
            teacher.data()?['accountDisabled'] == true) {
          throw StateError('Select an existing, active teacher account.');
        }
        tx.set(ref, {
          'teacherId': teacherId,
          'courseId': courseId,
          'class': className,
          'section': section,
          'active': true,
          'createdAt': old.exists ? (old.data()?['createdAt'] ?? Timestamp.now()) : Timestamp.now(),
        });
      });
      _message('Teacher assignment saved.');
    } catch (e) {
      final message = e.toString().replaceFirst('Bad state: ', '');
      _message('Assignment failed: $message');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _deactivateAssignment(String assignmentId) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await _db.collection('course_assignments').doc(assignmentId).update({
        'active': false,
      });
      _message('Teacher assignment deactivated.');
    } catch (e) {
      _message('Could not deactivate assignment: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _deactivateEnrollment(String enrollmentId) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await _db.collection('enrollments').doc(enrollmentId).update({
        'active': false,
      });
      _message('Student enrollment deactivated.');
    } catch (e) {
      _message('Could not deactivate enrollment: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _reassignTeacher(
    QueryDocumentSnapshot<Map<String, dynamic>> assignment,
  ) async {
    final teacherSnapshot = await _db
        .collection('users')
        .where('role', isEqualTo: 'teacher')
        .get();
    final teachers = teacherSnapshot.docs
        .where((doc) => doc.data()['accountDisabled'] != true)
        .toList();
    if (!mounted) return;
    if (teachers.isEmpty) {
      _message('No active teacher accounts are available.');
      return;
    }
    String? selectedTeacher = assignment.data()['teacherId'] as String?;
    final chosen = await showDialog<String>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Reassign teacher'),
          content: DropdownButtonFormField<String>(
            value: teachers.any((doc) => doc.id == selectedTeacher)
                ? selectedTeacher
                : teachers.first.id,
            decoration: const InputDecoration(labelText: 'New teacher'),
            items: teachers.map((doc) => DropdownMenuItem(
              value: doc.id,
              child: Text((doc.data()['fullName'] ??
                  doc.data()['name'] ??
                  doc.data()['email'] ??
                  doc.id).toString()),
            )).toList(),
            onChanged: (value) => setDialogState(() => selectedTeacher = value),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(
                dialogContext,
                selectedTeacher ?? teachers.first.id,
              ),
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
    if (chosen == null || !mounted) return;
    setState(() {
      _teacherId = chosen;
      _className = (assignment.data()['class'] ?? '').toString();
      _section = (assignment.data()['section'] ?? '').toString();
    });
    await _assign((assignment.data()['courseId'] ?? '').toString());
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Enrollment & Teacher Assignments')),
    body: StreamBuilder<QuerySnapshot<Map<String,dynamic>>>(stream: _courses, builder: (context, cs) {
      if (cs.hasError) return _error('Courses: ${cs.error}');
      if (!cs.hasData) return const Center(child: CircularProgressIndicator());
      final courses = cs.data!.docs;
      if (courses.isEmpty) return const Center(child: Text('Create and activate a course first.'));
      final course = courses.where((d) => d.id == _courseId).firstOrNull ?? courses.first;
      if (_courseId != course.id) _courseId = course.id;
      final grade = (course.data()['gradeLevel'] ?? '').toString().trim();
      return StreamBuilder<QuerySnapshot<Map<String,dynamic>>>(stream: _classes, builder: (context, cl) {
        if (cl.hasError) return _error('Class registry: ${cl.error}');
        if (!cl.hasData) return const Center(child: CircularProgressIndicator());
        final registryDocs = cl.data!.docs;
        final gradeRegistry = registryDocs.where((d) => d.id == grade).firstOrNull;
        final registeredClasses = registryDocs.where((d)=>d.id==grade).map((d)=>d.id).toList()..sort();
        final classSelection = registeredClasses.contains(_className) ? _className! : (registeredClasses.isEmpty ? '' : registeredClasses.first);
        final registryForAssignment = registryDocs.where((d)=>d.id==classSelection).firstOrNull;
        final sectionsForAssignment = registryForAssignment == null ? <String>[] : List<String>.from(registryForAssignment.data()['sections']??[])..sort();
        final selectedAssignmentSection = sectionsForAssignment.contains(_section) ? _section : (sectionsForAssignment.isEmpty ? null : sectionsForAssignment.first);
        final sectionsForEnrollment = gradeRegistry == null
            ? <String>[]
            : List<String>.from(gradeRegistry.data()['sections'] ?? [])..sort();
        return ListView(padding: const EdgeInsets.all(16), children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Enroll a student', style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  value: course.id,
                  decoration: const InputDecoration(labelText: 'Course'),
                  items: courses.map((d) => DropdownMenuItem(
                    value: d.id,
                    child: Text('${d.data()['name']} • ID: ${d.id} • ${d.data()['gradeLevel']}'),
                  )).toList(),
                  onChanged: _busy ? null : (v) => setState(() => _courseId = v),
                ),
                const SizedBox(height: 12),
                if (gradeRegistry == null)
                  Text('Class "$grade" is not registered or active. Create/activate it in Class & Section Registry.')
                else if (sectionsForEnrollment.isEmpty)
                  const Text('No sections configured for this registered class.')
                else
                  StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                    stream: _db.collection('course_assignments')
                        .where('courseId', isEqualTo: course.id)
                        .where('class', isEqualTo: grade)
                        .where('active', isEqualTo: true)
                        .snapshots(),
                    builder: (context, assignmentsSnapshot) {
                      if (assignmentsSnapshot.hasError) {
                        return const Text(
                          'Teacher assignment status could not be checked. Retry after checking access.',
                        );
                      }
                      if (!assignmentsSnapshot.hasData) {
                        return const LinearProgressIndicator();
                      }
                      final assignedSections = assignmentsSnapshot.data!.docs
                          .map((doc) => (doc.data()['section'] ?? '').toString().trim())
                          .where((section) => sectionsForEnrollment.contains(section))
                          .toSet()
                          .toList()
                        ..sort();
                      if (assignedSections.isEmpty) {
                        return const Text(
                          'No active teacher assignment exists for this course and class. '
                          'Assign a teacher to each section before enrolling students.',
                        );
                      }
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Teacher assignment found for ${assignedSections.length} '
                            'section(s). Students can be enrolled only in these sections.',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                          const SizedBox(height: 8),
                          AdminEnrollmentStudentPicker(
                            key: ValueKey(course.id + '_' + assignedSections.join('|')),
                            firestore: _db,
                            className: grade,
                            registeredSections: assignedSections,
                            busy: _busy,
                            onEnroll: (student, studentId) => _enroll(
                              student, studentId, course.data(), course.id, gradeRegistry.data(),
                            ),
                          ),
                        ],
                      );
                    },
                  ),
              ]),
            ),
          ),
          Card(child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Assign a teacher', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              value: course.id,
              decoration: const InputDecoration(labelText: 'Course'),
              items: courses.map((d) => DropdownMenuItem(value: d.id, child: Text('${d.data()['name']} • ID: ${d.id} • ${d.data()['gradeLevel']}'))).toList(),
              onChanged: (v) => setState(() => _courseId = v),
            ),
            const SizedBox(height: 12),
            StreamBuilder<QuerySnapshot<Map<String,dynamic>>>(stream: _teachers, builder: (context,ts) {
              if (ts.hasError) return Text('Teachers: ${ts.error}');
              if (!ts.hasData) return const LinearProgressIndicator();
              final docs = ts.data!.docs
                  .where((d) => d.data()['accountDisabled'] != true)
                  .toList();
              if (docs.isEmpty) {
                return const Text('No active teacher accounts are available. Reactivate a teacher account or create one before assigning this course.');
              }
              final value = docs.any((d) => d.id == _teacherId) ? _teacherId : null;
              return DropdownButtonFormField<String>(
                value: value,
                decoration: const InputDecoration(labelText: 'Teacher'),
                items: docs.map((d) => DropdownMenuItem(value: d.id, child: Text((d.data()['fullName'] ?? d.data()['name'] ?? d.data()['email'] ?? d.id).toString()))).toList(),
                onChanged: (v) => setState(() => _teacherId = v),
              );
            }),
            const SizedBox(height: 12),
            if (registeredClasses.isEmpty)
              const Text('No active classes. Add a class and sections in Class & Section Registry.')
            else
              DropdownButtonFormField<String>(
                value: classSelection,
                decoration: const InputDecoration(labelText: 'Class (from registry)'),
                items: registeredClasses.map((v) => DropdownMenuItem(value: v, child: Text(v))).toList(),
                onChanged: (v) => setState(() => _className = v),
              ),
            const SizedBox(height: 12),
            if (registryForAssignment == null || sectionsForAssignment.isEmpty)
              const Text('Choose a registered class with at least one section.')
            else
              DropdownButtonFormField<String>(
                value: selectedAssignmentSection,
                decoration: const InputDecoration(labelText: 'Section (from registry)'),
                items: sectionsForAssignment.map((v) => DropdownMenuItem(value: v, child: Text('Section $v'))).toList(),
                onChanged: (v) => setState(() => _section = v),
              ),
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: _busy || _teacherId == null || classSelection.isEmpty || selectedAssignmentSection == null
                  ? null
                  : () { _className = classSelection; _section = selectedAssignmentSection; _assign(course.id); },
              icon: const Icon(Icons.assignment_ind),
              label: const Text('Save teacher assignment'),
            ),
          ]))),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Teacher assignments', style: Theme.of(context).textTheme.titleLarge),
                  const SizedBox(height: 8),
                  StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                    stream: _db.collection('course_assignments')
                        .where('active', isEqualTo: true).snapshots(),
                    builder: (context, snapshot) {
                      if (snapshot.hasError) return Text('Assignments: ${snapshot.error}');
                      if (!snapshot.hasData) return const LinearProgressIndicator();
                      if (snapshot.data!.docs.isEmpty) {
                        return const Text('No active teacher assignments yet.');
                      }
                      return Column(children: snapshot.data!.docs.map((doc) {
                        final data = doc.data();
                        final teacherId = (data['teacherId'] ?? '').toString();
                        return ListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text((data['courseId'] ?? 'Unknown course').toString()),
                          subtitle: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
                            stream: _db.collection('users').doc(teacherId).snapshots(),
                            builder: (context, teacherSnapshot) {
                              final teacherData = teacherSnapshot.data?.data();
                              final teacherName = (teacherData?['fullName'] ??
                                  teacherData?['name'] ??
                                  teacherData?['email'] ??
                                  teacherId).toString();
                              final teacherUnavailable = teacherSnapshot.hasError ||
                                  !teacherSnapshot.hasData ||
                                  !teacherSnapshot.data!.exists ||
                                  teacherData?['role'] != 'teacher' ||
                                  teacherData?['accountDisabled'] == true;
                              return Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text('Teacher: $teacherName • ${data['class']} / Section ${data['section']}'),
                                  if (teacherUnavailable)
                                    Text(
                                      teacherSnapshot.hasError
                                          ? 'Teacher status could not be verified. Check connection or access.'
                                          : 'Teacher unavailable or disabled — reassign this class before relying on this assignment.',
                                      style: TextStyle(
                                        color: Theme.of(context).colorScheme.error,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                ],
                              );
                            },
                          ),
                          trailing: PopupMenuButton<String>(
                            enabled: !_busy,
                            onSelected: (choice) {
                              if (choice == 'reassign') _reassignTeacher(doc);
                              if (choice == 'deactivate') _deactivateAssignment(doc.id);
                            },
                            itemBuilder: (_) => const [
                              PopupMenuItem(value: 'reassign', child: Text('Change teacher')),
                              PopupMenuItem(value: 'deactivate', child: Text('Deactivate assignment')),
                            ],
                          ),
                        );
                      }).toList());
                    },
                  ),
                  const Divider(),
                  Text('Student enrollments', style: Theme.of(context).textTheme.titleLarge),
                  const SizedBox(height: 8),
                  StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                    stream: _db.collection('enrollments')
                        .where('active', isEqualTo: true).snapshots(),
                    builder: (context, snapshot) {
                      if (snapshot.hasError) return Text('Enrollments: ${snapshot.error}');
                      if (!snapshot.hasData) return const LinearProgressIndicator();
                      if (snapshot.data!.docs.isEmpty) {
                        return const Text('No active student enrollments yet.');
                      }
                      return Column(children: snapshot.data!.docs.map((doc) {
                        final data = doc.data();
                        return ListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text((data['studentName'] ?? 'Student').toString()),
                          subtitle: Text('Roll: ${data['rollNumber'] ?? '—'} • Course: ${data['courseId']} • ${data['class']} / ${data['section']}'),
                          trailing: IconButton(
                            tooltip: 'Deactivate enrollment',
                            onPressed: _busy ? null : () => _deactivateEnrollment(doc.id),
                            icon: const Icon(Icons.person_remove_outlined),
                          ),
                        );
                      }).toList());
                    },
                  ),
                ],
              ),
            ),
          ),
        ]);
      });
    }),
    bottomNavigationBar: const AdminBottomNav(currentRoute: AppRoutes.assignTeacher),
  );
  Widget _error(String message)=>Center(child:Padding(padding:const EdgeInsets.all(20),child:Text(message)));
}
