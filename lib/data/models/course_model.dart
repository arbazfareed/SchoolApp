import 'package:cloud_firestore/cloud_firestore.dart';
class CourseModel {
 final String id,name,code,description,gradeLevel; final bool active; final DateTime createdAt,updatedAt;
 CourseModel({required this.id,required this.name,required this.code,required this.description,required this.gradeLevel,this.active=true,required this.createdAt,required this.updatedAt});
 factory CourseModel.fromMap(String id,Map<String,dynamic>d)=>CourseModel(id:id,name:d['name']??'',code:d['code']??'',description:d['description']??'',gradeLevel:d['gradeLevel']??'',active:d['active']??true,createdAt:(d['createdAt'] as Timestamp?)?.toDate()??DateTime.now(),updatedAt:(d['updatedAt'] as Timestamp?)?.toDate()??DateTime.now());
 Map<String,dynamic> toMap()=>{'name':name.trim(),'code':code.trim(),'description':description.trim(),'gradeLevel':gradeLevel.trim(),'active':active,'createdAt':Timestamp.fromDate(createdAt),'updatedAt':Timestamp.fromDate(updatedAt)};
}