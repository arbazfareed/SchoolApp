import 'package:flutter/material.dart';
import 'package:school_system/data/repositories/course_repository.dart';
import 'package:school_system/presentation/screens/Teacher/Classes/Widget/student_list_header.dart';
import 'package:school_system/presentation/screens/Teacher/Classes/Widget/student_search_bar.dart';
import 'package:school_system/presentation/screens/Teacher/Classes/Widget/students_list_section.dart';
import 'package:school_system/presentation/screens/Teacher/Classes/student_detail_screen.dart';
import 'package:school_system/presentation/screens/Teacher/Dashboard/Widget/teacher_bottom_navigation.dart';
import 'package:school_system/routes/app_routes.dart';

class StudentListScreen extends StatefulWidget {
 final Map<String,dynamic> classData;
 const StudentListScreen({super.key,required this.classData});
 @override State<StudentListScreen> createState()=>_StudentListScreenState();
}
class _StudentListScreenState extends State<StudentListScreen>{
 int _selectedIndex=1;final _searchController=TextEditingController();String _query='';
 @override void initState(){super.initState();_searchController.addListener(()=>setState(()=>_query=_searchController.text.trim().toLowerCase()));}
 @override void dispose(){_searchController.dispose();super.dispose();}
 void _onBottomNavTap(int index){setState(()=>_selectedIndex=index);switch(index){case 0:Navigator.pushNamedAndRemoveUntil(context,AppRoutes.teacherDashboard,(_)=>false);break;case 1:Navigator.pushNamed(context,AppRoutes.teacherClasses);break;case 2:Navigator.pushNamed(context,AppRoutes.teacherAssignments);break;case 3:Navigator.pushNamed(context,AppRoutes.teacherAnnouncements);break;}}
 Map<String,dynamic> _detailData(Map<String,dynamic> e)=>{'id':e['studentId']??e['id'],'name':e['studentName']??'Student','rollNo':e['rollNumber']??'—','attendance':0,'subjects':{},'assignments':[],'contact':{'parent':'Not provided','phone':'Not provided','email':'Not provided'}};
 @override Widget build(BuildContext context){
  final c=widget.classData;final courseId=(c['courseId']??'').toString(),cls=(c['class']??c['className']??'').toString(),section=(c['section']??'').toString();
  final theme=Theme.of(context);
  if(courseId.isEmpty||cls.isEmpty||section.isEmpty)return Scaffold(body:Center(child:Text('Missing course, class or section details.')));
  return Scaffold(backgroundColor:theme.scaffoldBackgroundColor,body:Column(children:[
   StudentListHeader(classData:c,onBackPressed:()=>Navigator.pop(context),isLoading:false),
   StudentSearchBar(controller:_searchController,isLoading:false),
   Expanded(child:StreamBuilder<List<Map<String,dynamic>>>(stream:CourseRepository().watchAssignedRoster(courseId:courseId,className:cls,section:section),builder:(context,snapshot){
    if(snapshot.hasError)return Center(child:Padding(padding:const EdgeInsets.all(16),child:Text('Roster could not be loaded. Please verify assignment and enrollment access.')));
    if(snapshot.connectionState==ConnectionState.waiting)return const StudentsListSection(students:[],onStudentTap:(_){},isLoading:true);
    final entries=(snapshot.data??[]).where((e){final name=(e['studentName']??'').toString().toLowerCase(),roll=(e['rollNumber']??'').toString().toLowerCase();return name.contains(_query)||roll.contains(_query);}).toList();
    final students=entries.map(_detailData).toList();
    return StudentsListSection(students:students,onStudentTap:(student)=>Navigator.push(context,MaterialPageRoute(builder:(_)=>StudentDetailScreen(studentData:student,classData:c))),isLoading:false);
   })),
  ]),bottomNavigationBar:TeacherBottomNavigation(selectedIndex:_selectedIndex,onTap:_onBottomNavTap));
 }
}
