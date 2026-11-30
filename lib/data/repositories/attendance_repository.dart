import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/attendance_record.dart';

class AttendanceRepository {
 AttendanceRepository({FirebaseFirestore? firestore}):_db=firestore??FirebaseFirestore.instance;
 final FirebaseFirestore _db;
 CollectionReference<Map<String,dynamic>> get _records=>_db.collection('attendance_records');
 Future<void> save(AttendanceRecord r) async {if([r.studentId,r.courseId,r.className,r.section,r.markedBy].any((s)=>s.trim().isEmpty))throw ArgumentError('Required attendance fields are missing.');if(!RegExp(r'^\d{4}-\d{2}-\d{2}).hasMatch(r.dateKey))throw ArgumentError('Date key must be YYYY-MM-DD.');if(r.note!=null&&r.note!.length>500)throw ArgumentError('Note is too long.');await _records.doc(r.id).set(r.toFirestore());}
 Future<AttendanceRecord?> get(String studentId,String courseId,String dateKey) async {final s=await _records.doc('${studentId}_${courseId}_${dateKey}').get();return s.exists?AttendanceRecord.fromFirestore(s):null;}
 Future<List<AttendanceRecord>> classDate(String courseId,String className,String section,String dateKey) async {final s=await _records.where('courseId',isEqualTo:courseId).where('class',isEqualTo:className).where('section',isEqualTo:section).where('dateKey',isEqualTo:dateKey).get();return s.docs.map(AttendanceRecord.fromFirestore).toList();}
 Future<List<AttendanceRecord>> classRange({required String className,required String section,required DateTime start,required DateTime end, String? courseId}) async {
  Query<Map<String,dynamic>> q=_records.where('class',isEqualTo:className).where('section',isEqualTo:section).where('dateKey',isGreaterThanOrEqualTo:AttendanceRecord.dateKeyFor(start)).where('dateKey',isLessThanOrEqualTo:AttendanceRecord.dateKeyFor(end));
  if(courseId!=null&&courseId.trim().isNotEmpty)q=q.where('courseId',isEqualTo:courseId.trim());
  final s=await q.orderBy('dateKey').get();return s.docs.map(AttendanceRecord.fromFirestore).toList();
 }
 Future<List<AttendanceRecord>> studentHistory(String studentId,{String? courseId}) async {Query<Map<String,dynamic>> q=_records.where('studentId',isEqualTo:studentId);if(courseId!=null)q=q.where('courseId',isEqualTo:courseId);final s=await q.orderBy('dateKey',descending:true).get();return s.docs.map(AttendanceRecord.fromFirestore).toList();}
}
).hasMatch(r.dateKey))throw ArgumentError('Date key must be YYYY-MM-DD.');if(r.note!=null&&r.note!.length>500)throw ArgumentError('Note is too long.');await _records.doc(r.id).set(r.toFirestore());}
 Future<AttendanceRecord?> get(String studentId,String courseId,String dateKey) async {final s=await _records.doc('${studentId}_${courseId}_${dateKey}').get();return s.exists?AttendanceRecord.fromFirestore(s):null;}
 Future<List<AttendanceRecord>> classDate(String courseId,String className,String section,String dateKey) async {final s=await _records.where('courseId',isEqualTo:courseId).where('class',isEqualTo:className).where('section',isEqualTo:section).where('dateKey',isEqualTo:dateKey).get();return s.docs.map(AttendanceRecord.fromFirestore).toList();}
 Future<List<AttendanceRecord>> classRange({required String className,required String section,required DateTime start,required DateTime end, String? courseId}) async {
  Query<Map<String,dynamic>> q=_records.where('class',isEqualTo:className).where('section',isEqualTo:section).where('dateKey',isGreaterThanOrEqualTo:AttendanceRecord.dateKeyFor(start)).where('dateKey',isLessThanOrEqualTo:AttendanceRecord.dateKeyFor(end));
  if(courseId!=null&&courseId.trim().isNotEmpty)q=q.where('courseId',isEqualTo:courseId.trim());
  final s=await q.orderBy('dateKey').get();return s.docs.map(AttendanceRecord.fromFirestore).toList();
 }
 Future<List<AttendanceRecord>> studentHistory(String studentId,{String? courseId}) async {Query<Map<String,dynamic>> q=_records.where('studentId',isEqualTo:studentId);if(courseId!=null)q=q.where('courseId',isEqualTo:courseId);final s=await q.orderBy('dateKey',descending:true).get();return s.docs.map(AttendanceRecord.fromFirestore).toList();}
}
