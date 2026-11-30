import 'package:cloud_firestore/cloud_firestore.dart';
enum AttendanceStatus { present, absent, late, excused }
class AttendanceRecord {
 final String studentId,courseId,className,section,dateKey,markedBy;
 final AttendanceStatus status; final DateTime createdAt,updatedAt; final String? note;
 AttendanceRecord({required this.studentId,required this.courseId,required this.className,required this.section,required this.dateKey,required this.status,required this.markedBy,required this.createdAt,required this.updatedAt,this.note});
 String get id=>'${studentId}_${courseId}_${dateKey}';
 Map<String,dynamic> toFirestore()=>{'studentId':studentId,'courseId':courseId,'class':className,'section':section,'dateKey':dateKey,'status':status.name,'markedBy':markedBy,'createdAt':Timestamp.fromDate(createdAt),'updatedAt':Timestamp.fromDate(updatedAt),'note':note};
 factory AttendanceRecord.fromFirestore(DocumentSnapshot<Map<String,dynamic>> doc){final d=doc.data()!;return AttendanceRecord(studentId:d['studentId'],courseId:d['courseId'],className:d['class'],section:d['section'],dateKey:d['dateKey'],status:AttendanceStatus.values.firstWhere((s)=>s.name==d['status']),markedBy:d['markedBy'],createdAt:(d['createdAt'] as Timestamp).toDate(),updatedAt:(d['updatedAt'] as Timestamp).toDate(),note:d['note'] as String?);}
 static String dateKeyFor(DateTime d)=>'${d.year.toString().padLeft(4,'0')}-${d.month.toString().padLeft(2,'0')}-${d.day.toString().padLeft(2,'0')}';
}