import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:school_system/data/repositories/course_repository.dart';
import 'package:school_system/presentation/widgets/common/shimmer_loader.dart';
import 'package:school_system/presentation/screens/Teacher/Classes/class_detail_screen.dart';

class ClassesListSection extends StatelessWidget {
  final bool isLoading;
  const ClassesListSection({super.key,this.isLoading=false});

  @override
  Widget build(BuildContext context) {
    final uid=FirebaseAuth.instance.currentUser?.uid;
    if(uid==null) return const Center(child:Text('Please sign in to view your assigned classes.'));
    return StreamBuilder<List<Map<String,dynamic>>>(
      stream:CourseRepository().watchTeacherAssignments(uid),
      builder:(context,snapshot){
        if(snapshot.hasError)return Center(child:Text('Could not load assigned classes. ${snapshot.error}'));
        if(snapshot.connectionState==ConnectionState.waiting)return _shimmer(context);
        final assignments=snapshot.data??[];
        if(assignments.isEmpty)return const Center(child:Padding(padding:EdgeInsets.all(24),child:Text('No active classes are assigned to your account.')));
        return ListView.separated(padding:const EdgeInsets.all(16),itemCount:assignments.length,separatorBuilder:(_,__)=>const SizedBox(height:12),itemBuilder:(context,i){
          final a=assignments[i];final course=(a['courseName']??a['courseCode']??a['courseId']??'Course').toString();final cls=(a['class']??'').toString();final section=(a['section']??'').toString();
          final data={'id':a['id'],'courseId':a['courseId'],'className':cls,'name':'Class $cls','class':cls,'subject':course,'section':section,'studentsCount':null};
          return Card(child:ListTile(leading:const Icon(Icons.school),title:Text('Class $cls • Section $section'),subtitle:Text(course),trailing:const Icon(Icons.chevron_right),onTap:()=>Navigator.push(context,MaterialPageRoute(builder:(_)=>ClassDetailScreen(classData:data)))));
        });
      });
  }
  Widget _shimmer(BuildContext context)=>ListView.builder(padding:const EdgeInsets.all(16),itemCount:4,itemBuilder:(_,__)=>const Padding(padding:EdgeInsets.only(bottom:12),child:ShimmerLoader(width:double.infinity,height:80,borderRadius:BorderRadius.all(Radius.circular(12)))));
}
