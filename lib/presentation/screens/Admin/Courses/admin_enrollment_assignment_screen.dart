import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

/// Admin enrollment and assignment with data-driven class/section choices.
class AdminEnrollmentAssignmentScreen extends StatefulWidget {
  const AdminEnrollmentAssignmentScreen({super.key});
  @override
  State<AdminEnrollmentAssignmentScreen> createState() => _AdminEnrollmentAssignmentScreenState();
}

class _AdminEnrollmentAssignmentScreenState extends State<AdminEnrollmentAssignmentScreen> {
  final _db = FirebaseFirestore.instance;
  String? _courseId, _studentId, _teacherId, _className, _section;
  bool _busy = false;

  Stream<QuerySnapshot<Map<String, dynamic>>> get _courses => _db.collection('courses').where('active', isEqualTo: true).snapshots();
  Stream<QuerySnapshot<Map<String, dynamic>>> get _students => _db.collection('students').orderBy('fullName').snapshots();
  Stream<QuerySnapshot<Map<String, dynamic>>> get _teachers => _db.collection('users').where('role', isEqualTo: 'teacher').snapshots();

  void _message(String text) { if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text))); }

  Future<void> _enroll(Map<String,dynamic> student, String studentId, Map<String,dynamic> course, String courseId) async {
    if (_busy) return;
    final studentClass = (student['class'] ?? '').toString().trim();
    if (studentClass != (course['gradeLevel'] ?? '').toString().trim()) {
      _message('Student class does not match this course grade/class.'); return;
    }
    setState(() => _busy = true);
    try {
      final ref = _db.collection('enrollments').doc('${studentId}_${courseId}');
      await _db.runTransaction((tx) async {
        final existing = await tx.get(ref);
        if (existing.exists && existing.data()?['active'] == true) throw Exception('Already enrolled.');
        tx.set(ref, {'studentId': studentId, 'courseId': courseId, 'class': student['class'], 'section': student['section'], 'active': true, 'createdAt': existing.exists ? (existing.data()?['createdAt'] ?? Timestamp.now()) : Timestamp.now()});
      });
      _message('Student enrolled successfully.');
    } catch (e) { _message(e.toString().contains('Already enrolled') ? 'This student is already enrolled.' : 'Enrollment failed: $e'); }
    finally { if (mounted) setState(() => _busy = false); }
  }

  Future<void> _assign(String courseId) async {
    if (_teacherId == null || _className == null || _section == null || _busy) return;
    setState(() => _busy = true);
    try {
      // Canonical class/course/section key prevents two active teachers from being
      // assigned to the same course-section under different teacher document IDs.
      final id = '${courseId}_${_className}_${_section}';
      final ref = _db.collection('course_assignments').doc(id);
      await _db.runTransaction((tx) async {
        final old = await tx.get(ref);
        if (old.exists && old.data()?['active'] == true && old.data()?['teacherId'] != _teacherId) {
          throw Exception('This course, class and section already has another active teacher. Edit or deactivate that assignment first.');
        }
        tx.set(ref, {'teacherId': _teacherId, 'courseId': courseId, 'class': _className, 'section': _section, 'active': true, 'createdAt': old.exists ? (old.data()?['createdAt'] ?? Timestamp.now()) : Timestamp.now()});
      });
      _message('Teacher assignment saved.');
    } catch (e) { _message('Assignment failed: $e'); }
    finally { if (mounted) setState(() => _busy = false); }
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
      return StreamBuilder<QuerySnapshot<Map<String,dynamic>>>(stream: _students, builder: (context, ss) {
        if (ss.hasError) return _error('Students: ${ss.error}');
        if (!ss.hasData) return const Center(child: CircularProgressIndicator());
        final students = ss.data!.docs;
        final classes = students.map((d) => (d.data()['class'] ?? '').toString().trim()).where((s) => s.isNotEmpty).toSet().toList()..sort();
        final classChoices = classes.contains(grade) ? classes : (grade.isEmpty ? classes : [grade, ...classes]);
        final selectedClass = classChoices.contains(_className) ? _className! : (classChoices.isEmpty ? '' : classChoices.first);
        final sectionChoices = students.where((d) => (d.data()['class'] ?? '').toString().trim() == selectedClass).map((d) => (d.data()['section'] ?? '').toString().trim()).where((s) => s.isNotEmpty).toSet().toList()..sort();
        final selectedSection = sectionChoices.contains(_section) ? _section : (sectionChoices.isEmpty ? null : sectionChoices.first);
        final eligible = students.where((d) => (d.data()['class'] ?? '').toString().trim() == grade).toList();
        final selectedStudent = eligible.where((d) => d.id == _studentId).firstOrNull ?? (eligible.isEmpty ? null : eligible.first);
        return ListView(padding: const EdgeInsets.all(16), children: [
          Card(child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Enroll a student', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(value: course.id, decoration: const InputDecoration(labelText: 'Course'), items: courses.map((d) => DropdownMenuItem(value: d.id, child: Text('${d.data()['name']} (${d.data()['gradeLevel']})'))).toList(), onChanged: (v) => setState(() => _courseId = v)),
            const SizedBox(height: 12),
            if (eligible.isEmpty) const Text('No students found in this course grade/class.')
            else DropdownButtonFormField<String>(value: selectedStudent?.id, decoration: const InputDecoration(labelText: 'Student'), items: eligible.map((d) => DropdownMenuItem(value: d.id, child: Text('${d.data()['fullName'] ?? 'Unnamed'} • ${d.data()['rollNumber'] ?? ''} • Section ${d.data()['section'] ?? ''}'))).toList(), onChanged: (v) => setState(() => _studentId = v)),
            const SizedBox(height: 12),
            FilledButton.icon(onPressed: _busy || selectedStudent == null ? null : () => _enroll(selectedStudent.data(), selectedStudent.id, course.data(), course.id), icon: const Icon(Icons.person_add), label: const Text('Enroll student')),
          ]))),
          Card(child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Assign a teacher', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(value: course.id, decoration: const InputDecoration(labelText: 'Course'), items: courses.map((d) => DropdownMenuItem(value: d.id, child: Text('${d.data()['name']} (${d.data()['gradeLevel']})'))).toList(), onChanged: (v) => setState(() => _courseId = v)),
            const SizedBox(height: 12),
            StreamBuilder<QuerySnapshot<Map<String,dynamic>>>(stream: _teachers, builder: (context, ts) {
              if (ts.hasError) return Text('Teachers: ${ts.error}');
              if (!ts.hasData) return const LinearProgressIndicator();
              final docs = ts.data!.docs;
              if (docs.isEmpty) return const Text('No teacher profiles found (role=teacher).');
              final value = docs.any((d) => d.id == _teacherId) ? _teacherId : docs.first.id;
              return DropdownButtonFormField<String>(value: value, decoration: const InputDecoration(labelText: 'Teacher'), items: docs.map((d) => DropdownMenuItem(value: d.id, child: Text((d.data()['fullName'] ?? d.data()['name'] ?? d.data()['email'] ?? d.id).toString()))).toList(), onChanged: (v) => setState(() => _teacherId = v));
            }),
            const SizedBox(height: 12),
            if (classChoices.isEmpty) const Text('Add student records with a class value to populate class choices.')
            else DropdownButtonFormField<String>(value: selectedClass, decoration: const InputDecoration(labelText: 'Class / grade'), items: classChoices.map((v) => DropdownMenuItem(value: v, child: Text(v))).toList(), onChanged: (v) => setState(() { _className = v; _section = null; })),
            const SizedBox(height: 12),
            if (sectionChoices.isEmpty) const Text('No sections are recorded for this class yet. Add students with section values first.')
            else DropdownButtonFormField<String>(value: selectedSection, decoration: const InputDecoration(labelText: 'Section (dynamic from student records)'), items: sectionChoices.map((v) => DropdownMenuItem(value: v, child: Text('Section $v'))).toList(), onChanged: (v) => setState(() => _section = v)),
            const SizedBox(height: 12),
            FilledButton.icon(onPressed: _busy || _teacherId == null || selectedClass.isEmpty || selectedSection == null ? null : () { _className = selectedClass; _section = selectedSection; _assign(course.id); }, icon: const Icon(Icons.assignment_ind), label: const Text('Save teacher assignment')),
          ]))),
          Card(child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Current records', style: Theme.of(context).textTheme.titleLarge),
            StreamBuilder<QuerySnapshot<Map<String,dynamic>>>(stream: _db.collection('enrollments').where('active', isEqualTo: true).snapshots(), builder: (context, s) => s.hasError ? Text('Enrollment count error: ${s.error}') : !s.hasData ? const LinearProgressIndicator() : Text('${s.data!.docs.length} active enrollment(s).')),
            const SizedBox(height: 8),
            StreamBuilder<QuerySnapshot<Map<String,dynamic>>>(stream: _db.collection('course_assignments').where('active', isEqualTo: true).snapshots(), builder: (context, s) => s.hasError ? Text('Assignment count error: ${s.error}') : !s.hasData ? const LinearProgressIndicator() : Text('${s.data!.docs.length} active assignment(s).')),
          ]))),
        ]);
      });
    }),
  );
  Widget _error(String message) => Center(child: Padding(padding: const EdgeInsets.all(20), child: Text(message)));
}
