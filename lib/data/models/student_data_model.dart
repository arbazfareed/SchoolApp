// import 'package:cloud_firestore/cloud_firestore.dart';
//
// /// Student data model for managing student-specific information
// class StudentDataModel {
//   final String uid;
//   final String fullName;
//   final String email;
//   final String rollNumber;
//   final String studentClass;
//   final String section;
//   final double attendancePercent;
//   final Map<String, dynamic>? additionalData;
//   final DateTime createdAt;
//   final DateTime? lastUpdated;
//
//   StudentDataModel({
//     required this.uid,
//     required this.fullName,
//     required this.email,
//     required this.rollNumber,
//     required this.studentClass,
//     required this.section,
//     required this.attendancePercent,
//     this.additionalData,
//     required this.createdAt,
//     this.lastUpdated,
//   });
//
//   /// Create from Firestore document
//   factory StudentDataModel.fromFirestore(DocumentSnapshot doc) {
//     final data = doc.data() as Map<String, dynamic>;
//
//     return StudentDataModel(
//       uid: doc.id,
//       fullName: data['fullName'] ?? '',
//       email: data['email'] ?? '',
//       rollNumber: data['rollNumber'] ?? '',
//       studentClass: data['class'] ?? '',
//       section: data['section'] ?? '',
//       attendancePercent: (data['attendancePercent'] as num?)?.toDouble() ?? 0.0,
//       additionalData: data['additionalData'] as Map<String, dynamic>?,
//       createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
//       lastUpdated: (data['lastUpdated'] as Timestamp?)?.toDate(),
//     );
//   }
//
//   /// Convert to Firestore format
//   Map<String, dynamic> toFirestore() {
//     return {
//       'fullName': fullName,
//       'email': email,
//       'rollNumber': rollNumber,
//       'class': studentClass,
//       'section': section,
//       'attendancePercent': attendancePercent,
//       'additionalData': additionalData,
//       'createdAt': Timestamp.fromDate(createdAt),
//       'lastUpdated': lastUpdated != null ? Timestamp.fromDate(lastUpdated!) : null,
//     };
//   }
//
//   /// Copy with updated fields
//   StudentDataModel copyWith({
//     String? fullName,
//     String? email,
//     String? rollNumber,
//     String? studentClass,
//     String? section,
//     double? attendancePercent,
//     Map<String, dynamic>? additionalData,
//     DateTime? lastUpdated,
//   }) {
//     return StudentDataModel(
//       uid: uid,
//       fullName: fullName ?? this.fullName,
//       email: email ?? this.email,
//       rollNumber: rollNumber ?? this.rollNumber,
//       studentClass: studentClass ?? this.studentClass,
//       section: section ?? this.section,
//       attendancePercent: attendancePercent ?? this.attendancePercent,
//       additionalData: additionalData ?? this.additionalData,
//       createdAt: createdAt,
//       lastUpdated: lastUpdated ?? this.lastUpdated,
//     );
//   }
//
//   @override
//   String toString() {
//     return 'StudentDataModel{uid: $uid, fullName: $fullName, rollNumber: $rollNumber, class: $studentClass, section: $section, attendance: $attendancePercent}';
//   }
// }
