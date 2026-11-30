import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

/// Admin tools for course enrollment and course/teacher/class assignments.
/// Uses the project's existing Firestore collections and admin-only rules.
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

  Future<void> _enroll(Map<String,dynamic> student, String studentId, Map<String,dynamic> course, String courseId) async {
    if (_busy) return;
    if ((student['class'] ?? '').toString().trim() != (course['gradeLevel'] ?? '').toString().trim()) {
      _message('Student class does not match this course grade/class.');
      return;
    }
    setState(() => _busy = true);
    try {
      final ref = _db.collection('enrollments').doc('${studentId}_${courseId}');
      final existing = await ref.get();
      if (existing.exists && existing.data()?['active'] == true) {
        _message('This student is already enrolled in this course.');
        return;
      }
      await ref.set({
        'studentId': studentId, 'courseId': courseId,
        'class': student['class'], 'section': student['section'],
        'active': true, 'createdAt': existing.exists && existing.data() != null ? (existing.data()!['createdAt'] ?? Timestamp.now()) : Timestamp.now(),
      });
      _message('Student enrolled successfully.');
    } catch (e) { _message('Enrollment failed: $e'); }
    finally { if (mounted) setState(() => _busy = false); }
  }

  Future<void> _assign(Map<String,dynamic> course, String courseId) async {
    if (_teacherId == null || _className == null || _section == null || _busy) return;
    setState(() => _busy = true);
    try {
      final id = '${_teacherId}_${courseId}_${_className}_${_section}';
      final ref = _db.collection('course_assignments').doc(id);
      final old = await ref.get();
      await ref.set({'teacherId':_teacherId,'courseId':courseId,'class':_className,'section':_section,'active':true,'createdAt': old.exists && old.data() != null ? (old.data()!['createdAt'] ?? Timestamp.now()) : Timestamp.now()});
      _message('Teacher assignment saved.');
    } catch(e) { _message('Assignment failed: $e'); }
    finally { if(mounted) setState(()=>_busy=false); }
  }

  void _message(String text) { if(mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(text))); }
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Enrollment & Teacher Assignments')),
    body: StreamBuilder<QuerySnapshot<Map<String,dynamic>>>(
      stream:_courses, builder:(context,cs) {
        if(cs.hasError)return _error('Courses: ${cs.error}');
        if(!cs.hasData)return const Center(child:CircularProgressIndicator());
        final courseDocs=cs.data!.docs;
        if(courseDocs.isEmpty)return const Center(child:Text('Create and activate a course first.'));
        final chosenCourse=courseDocs.where((d)=>d.id==_courseId).firstOrNull ?? courseDocs.first;
        _courseId ??= chosenCourse.id;
        return ListView(padding:const EdgeInsets.all(16),children:[
          Card(child:Padding(padding:const EdgeInsets.all(16),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
            Text('Enroll a student',style:Theme.of(context).textTheme.titleLarge),
            const SizedBox(height:12),
            DropdownButtonFormField<String>(value:chosenCourse.id,decoration:const InputDecoration(labelText:'Course'),items:courseDocs.map((d)=>DropdownMenuItem(value:d.id,child:Text('${d.data()['name']} (${d.data()['gradeLevel']})'))).toList(),onChanged:(v)=>setState(()=>_courseId=v)),
            const SizedBox(height:12),
            StreamBuilder<QuerySnapshot<Map<String,dynamic>>>(stream:_students,builder:(context,ss){
              if(ss.hasError)return Text('Students: ${ss.error}');
              if(!ss.hasData)return const LinearProgressIndicator();
              final matched=ss.data!.docs.where((d)=>(d.data()['class']??'').toString().trim()==(chosenCourse.data()['gradeLevel']??'').toString().trim()).toList();
              if(matched.isEmpty)return const Text('No students found for this course grade/class.');
              final picked=matched.any((d)=>d.id==_studentId)?_studentId:matched.first.id;
              return DropdownButtonFormField<String>(value:picked,decoration:const InputDecoration(labelText:'Student'),items:matched.map((d)=>DropdownMenuItem(value:d.id,child:Text('${d.data()['fullName']??'Unnamed'} • ${d.data()['rollNumber']??''} • Section ${d.data()['section']??''}'))).toList(),onChanged:(v)=>setState(()=>_studentId=v));
            }),
            const SizedBox(height:12),
            StreamBuilder<QuerySnapshot<Map<String,dynamic>>>(stream:_students,builder:(context,ss){
              if(!ss.hasData)return const SizedBox.shrink();
              final matched=ss.data!.docs.where((d)=>(d.data()['class']??'').toString().trim()==(chosenCourse.data()['gradeLevel']??'').toString().trim()).toList();
              final doc=matched.where((d)=>d.id==_studentId).firstOrNull??(matched.isEmpty?null:matched.first);
              if(doc==null)return const SizedBox.shrink();
              return FilledButton.icon(onPressed:_busy?null:()=>_enroll(doc.data(),doc.id,chosenCourse.data(),chosenCourse.id),icon:const Icon(Icons.person_add),label:const Text('Enroll student'));
            }),
          ]))),
          Card(child:Padding(padding:const EdgeInsets.all(16),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
            Text('Assign a teacher',style:Theme.of(context).textTheme.titleLarge),
            const SizedBox(height:12),
            DropdownButtonFormField<String>(value:_courseId,decoration:const InputDecoration(labelText:'Course'),items:courseDocs.map((d)=>DropdownMenuItem(value:d.id,child:Text('${d.data()['name']} (${d.data()['gradeLevel']})'))).toList(),onChanged:(v)=>setState(()=>_courseId=v)),
            const SizedBox(height:12),
            StreamBuilder<QuerySnapshot<Map<String,dynamic>>>(stream:_teachers,builder:(context,ts){
              if(ts.hasError)return Text('Teachers: ${ts.error}');
              if(!ts.hasData)return const LinearProgressIndicator();
              final docs=ts.data!.docs;
              if(docs.isEmpty)return const Text('No teacher profiles (users with role teacher) found.');
              final val=docs.any((d)=>d.id==_teacherId)?_teacherId:docs.first.id;
              return DropdownButtonFormField<String>(value:val,decoration:const InputDecoration(labelText:'Teacher'),items:docs.map((d)=>DropdownMenuItem(value:d.id,child:Text((d.data()['fullName']??d.data()['name']??d.data()['email']??d.id).toString()))).toList(),onChanged:(v)=>setState(()=>_teacherId=v));
            }),
            const SizedBox(height:12),
            StreamBuilder<QuerySnapshot<Map<String,dynamic>>>(stream:_students,builder:(context,ss){
              if(!ss.hasData)return const LinearProgressIndicator();
              final docs=ss.data!.docs;final classes=docs.map((d)=>(d.data()['class']??'').toString()).where((v)=>v.isNotEmpty).toSet().toList()..sort();
              if(classes.isEmpty)return const Text('Add student class records first.');
              final grade=chosenCourse.data()['gradeLevel'].toString();
              final classOptions=classes.contains(grade)?classes:[grade,...classes];
              final cls=classOptions.contains(_className)?_className:classOptions.first;
              return DropdownButtonFormField<String>(value:cls,decoration:const InputDecoration(labelText:'Class / grade'),items:classOptions.map((v)=>DropdownMenuItem(value:v,child:Text(v))).toList(),onChanged:(v)=>setState(()=>_className=v));
            }),
            const SizedBox(height:12),
            DropdownButtonFormField<String>(value:_section,decoration:const InputDecoration(labelText:'Section'),items:['A','B','C','D','E'].map((v)=>DropdownMenuItem(value:v,child:Text('Section $v'))).toList(),onChanged:(v)=>setState(()=>_section=v)),
            const SizedBox(height:12),
            FilledButton.icon(onPressed:_busy||_teacherId==null?null:()=>_assign(chosenCourse.data(),chosenCourse.id),icon:const Icon(Icons.assignment_ind),label:const Text('Save teacher assignment')),
          ]))),
          Card(child:Padding(padding:const EdgeInsets.all(16),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
            Text('Current enrollment records',style:Theme.of(context).textTheme.titleLarge),
            const SizedBox(height:8),
            StreamBuilder<QuerySnapshot<Map<String,dynamic>>>(stream:_db.collection('enrollments').where('active',isEqualTo:true).snapshots(),builder:(context,s){
              if(s.hasError)return Text('Enrollments: ${s.error}');
              if(!s.hasData)return const LinearProgressIndicator();
              return Text('${s.data!.docs.length} active enrollment record(s).');
            }),
            const SizedBox(height:8),
            StreamBuilder<QuerySnapshot<Map<String,dynamic>>>(stream:_db.collection('course_assignments').where('active',isEqualTo:true).snapshots(),builder:(context,s){
              if(s.hasError)return Text('Assignments: ${s.error}');
              if(!s.hasData)return const LinearProgressIndicator();
              return Text('${s.data!.docs.length} active teacher assignment(s).');
            }),
          ]))),
        ]);
      }),
  );
  Widget _error(String msg)=>Center(child:Padding(padding:const EdgeInsets.all(20),child:Text(msg)));
}
