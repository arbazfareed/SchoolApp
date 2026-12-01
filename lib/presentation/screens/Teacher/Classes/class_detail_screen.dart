import 'package:flutter/material.dart';
import 'package:school_system/presentation/screens/Teacher/Classes/Widget/class_detail_header.dart';
import 'package:school_system/presentation/screens/Teacher/Classes/Widget/class_action_cards.dart';
import 'package:school_system/presentation/screens/Teacher/Classes/student_list_screen.dart';
import 'package:school_system/presentation/screens/Teacher/Classes/teacher_attendance_screen.dart';
import 'package:school_system/presentation/screens/Teacher/Marks/teacher_marks_screen.dart';
class ClassDetailScreen extends StatefulWidget {
 final Map<String,dynamic> classData;
 const ClassDetailScreen({super.key,required this.classData});
 @override State<ClassDetailScreen> createState()=>_ClassDetailScreenState();
}
class _ClassDetailScreenState extends State<ClassDetailScreen>{
 bool _isLoading=true;
 @override void initState(){super.initState();Future.delayed(const Duration(milliseconds:800),(){if(mounted)setState(()=>_isLoading=false);});}
 void _onActionTap(String type){switch(type){case 'attendance':Navigator.push(context,MaterialPageRoute(builder:(_)=>TeacherAttendanceScreen(classData:widget.classData)));break;case 'marks':Navigator.push(context,MaterialPageRoute(builder:(_)=>TeacherMarksScreen(classData:widget.classData)));break;case 'assignments':ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('Assignments workflow is not connected yet.')));break;case 'students':Navigator.push(context,MaterialPageRoute(builder:(_)=>StudentListScreen(classData:widget.classData)));break;}}
 @override Widget build(BuildContext context){final theme=Theme.of(context);return Scaffold(backgroundColor:theme.scaffoldBackgroundColor,body:Column(children:[ClassDetailHeader(classData:widget.classData,onBackPressed:()=>Navigator.pop(context),isLoading:_isLoading),Expanded(child:ClassActionCards(onActionTap:_onActionTap,isLoading:_isLoading))]));}
}