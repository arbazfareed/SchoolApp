import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../models/attendance_record.dart';
import '../models/attendance_report_summary.dart';
import '../models/student_data_model.dart';
import '../repositories/absence_followup_repository.dart';

/// Builds printable attendance reports from records and profiles already loaded
/// by the admin report screen. It performs no Firestore access.
class AttendancePdfExporter {
  static Future<Uint8List> buildStudentReport({
    required Iterable<AttendanceRecord> records,
    required StudentDataModel? student,
    required String studentId,
    required String studentName,
    required Iterable<AbsenceFollowup> followups,
    required String reportScope,
  }) async {
    final sorted = _sorted(records);
    final summary = AttendanceReportSummary(sorted);
    final profile = student?.additionalData ?? const <String, dynamic>{};
    final pdf = pw.Document();
    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        build: (_) => [
          pw.Header(level: 0, child: pw.Text('Student Attendance Report')),
          pw.Text(reportScope),
          pw.SizedBox(height: 12),
          _identityTable(
            studentName: studentName,
            studentId: studentId,
            rollNumber: student?.rollNumber,
            className: sorted.isEmpty ? student?.studentClass : sorted.first.className,
            section: sorted.isEmpty ? student?.section : sorted.first.section,
            fatherName: _profileValue(profile, 'fatherName'),
            contactNumber: _profileValue(profile, 'phone'),
          ),
          pw.SizedBox(height: 16),
          _summaryTable(summary),
          pw.SizedBox(height: 16),
          pw.Header(level: 1, child: pw.Text('Attendance history')),
          _attendanceTable(sorted),
          pw.SizedBox(height: 16),
          pw.Header(level: 1, child: pw.Text('Saved absence call follow-ups')),
          _followupTable(followups),
          pw.SizedBox(height: 12),
          pw.Text(
            'Parent/guardian name is shown from the saved Father\'s Name profile field. '
            'Contact number is shown from the saved Phone profile field; the app does not '
            'currently distinguish whether that number belongs to a parent or the student.',
            style: const pw.TextStyle(fontSize: 8),
          ),
        ],
      ),
    );
    return pdf.save();
  }

  static Future<Uint8List> buildOverallReport({
    required Iterable<AttendanceRecord> records,
    required Map<String, StudentDataModel> studentProfiles,
    required Map<String, String> studentNames,
    required Iterable<AbsenceFollowup> followups,
    required String reportScope,
  }) async {
    final sorted = _sorted(records);
    final summary = AttendanceReportSummary(sorted);
    final byStudent = <String, List<AttendanceRecord>>{};
    for (final record in sorted) {
      byStudent.putIfAbsent(record.studentId, () => []).add(record);
    }
    final followupsByStudent = <String, List<AbsenceFollowup>>{};
    for (final item in followups) {
      followupsByStudent.putIfAbsent(item.studentId, () => []).add(item);
    }
    final ids = byStudent.keys.toList()..sort((a, b) {
      final aName = studentNames[a] ?? a;
      final bName = studentNames[b] ?? b;
      final nameOrder = aName.toLowerCase().compareTo(bName.toLowerCase());
      return nameOrder != 0 ? nameOrder : a.compareTo(b);
    });

    final pdf = pw.Document();
    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(28),
        build: (_) => [
          pw.Header(level: 0, child: pw.Text('Complete Attendance Report')),
          pw.Text(reportScope),
          pw.SizedBox(height: 12),
          _summaryTable(summary),
          pw.SizedBox(height: 16),
          pw.Header(level: 1, child: pw.Text('Student-wise attendance details')),
          for (final id in ids) ...[
            pw.Header(
              level: 2,
              child: pw.Text(studentNames[id]?.trim().isNotEmpty == true
                  ? studentNames[id]!.trim()
                  : 'Student record unavailable'),
            ),
            _identityTable(
              studentName: studentNames[id] ?? 'Student record unavailable',
              studentId: id,
              rollNumber: studentProfiles[id]?.rollNumber,
              className: byStudent[id]!.first.className,
              section: byStudent[id]!.first.section,
              fatherName: _profileValue(
                studentProfiles[id]?.additionalData ?? const {},
                'fatherName',
              ),
              contactNumber: _profileValue(
                studentProfiles[id]?.additionalData ?? const {},
                'phone',
              ),
            ),
            _summaryTable(AttendanceReportSummary(byStudent[id]!)),
            _attendanceTable(byStudent[id]!),
            if ((followupsByStudent[id] ?? []).isNotEmpty) ...[
              pw.Text('Saved absence call follow-ups',
                  style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
              _followupTable(followupsByStudent[id]!),
            ],
            pw.SizedBox(height: 12),
          ],
          pw.SizedBox(height: 8),
          pw.Text(
            'Contact number is exported from the saved student profile Phone field. '
            'The current student form does not identify it specifically as a parent phone.',
            style: const pw.TextStyle(fontSize: 8),
          ),
        ],
      ),
    );
    return pdf.save();
  }

  static List<AttendanceRecord> _sorted(Iterable<AttendanceRecord> records) =>
      records.toList()..sort((a, b) {
        final dateOrder = a.dateKey.compareTo(b.dateKey);
        if (dateOrder != 0) return dateOrder;
        final studentOrder = a.studentId.compareTo(b.studentId);
        return studentOrder != 0 ? studentOrder : a.courseId.compareTo(b.courseId);
      });

  static String _profileValue(Map<String, dynamic> data, String key) {
    final value = data[key];
    return value is String && value.trim().isNotEmpty ? value.trim() : 'Not recorded';
  }

  static pw.Widget _identityTable({
    required String studentName,
    required String studentId,
    required String? rollNumber,
    required String? className,
    required String? section,
    required String fatherName,
    required String contactNumber,
  }) =>
      pw.Table(
        border: pw.TableBorder.all(color: PdfColors.grey400, width: .5),
        children: [
          _row('Student name', studentName),
          _row('Roll number', _nonEmpty(rollNumber)),
          _row('Student ID', studentId),
          _row('Class / Section', '${_nonEmpty(className)} / ${_nonEmpty(section)}'),
          _row('Father / guardian name', fatherName),
          _row('Saved contact number', contactNumber),
        ],
      );

  static pw.TableRow _row(String label, String value) => pw.TableRow(
        children: [
          pw.Padding(
            padding: const pw.EdgeInsets.all(5),
            child: pw.Text(label, style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
          ),
          pw.Padding(padding: const pw.EdgeInsets.all(5), child: pw.Text(value)),
        ],
      );

  static String _nonEmpty(String? value) =>
      value == null || value.trim().isEmpty ? 'Not recorded' : value.trim();

  static pw.Widget _summaryTable(AttendanceReportSummary summary) =>
      pw.Table(
        border: pw.TableBorder.all(color: PdfColors.grey400, width: .5),
        children: [
          _row('Attendance entries', '${summary.total}'),
          _row('Present', '${summary.present}'),
          _row('Late', '${summary.late}'),
          _row('Absent', '${summary.absent}'),
          _row('Excused', '${summary.excused}'),
          _row('Eligible records', '${summary.eligible}'),
          _row('Attended (present + late)', '${summary.attended}'),
          _row('Attendance rate', summary.percentage == null
              ? 'N/A'
              : '${summary.percentage!.toStringAsFixed(1)}%'),
        ],
      );

  static pw.Widget _attendanceTable(List<AttendanceRecord> records) {
    if (records.isEmpty) return pw.Text('No attendance records in this report period.');
    return pw.TableHelper.fromTextArray(
      headers: ['Date', 'Course', 'Class', 'Section', 'Status', 'Marked by', 'Note'],
      data: records.map((record) => [
        record.dateKey,
        record.courseId,
        record.className,
        record.section,
        record.status.name,
        record.markedBy,
        record.note?.trim().isNotEmpty == true ? record.note!.trim() : '—',
      ]).toList(),
      headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 8),
      cellStyle: const pw.TextStyle(fontSize: 7),
      cellPadding: const pw.EdgeInsets.all(4),
      border: pw.TableBorder.all(color: PdfColors.grey400, width: .4),
    );
  }

  static pw.Widget _followupTable(Iterable<AbsenceFollowup> followups) {
    final sorted = followups.toList()
      ..sort((a, b) => a.dateKey.compareTo(b.dateKey));
    if (sorted.isEmpty) return pw.Text('No saved call follow-ups for this student/report.');
    return pw.TableHelper.fromTextArray(
      headers: ['Absence date', 'Recorded at', 'Recorded by', 'Reason'],
      data: sorted.map((item) => [
        item.dateKey,
        item.calledAt.toIso8601String(),
        item.calledBy,
        item.reason,
      ]).toList(),
      headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 8),
      cellStyle: const pw.TextStyle(fontSize: 7),
      cellPadding: const pw.EdgeInsets.all(4),
      border: pw.TableBorder.all(color: PdfColors.grey400, width: .4),
    );
  }
}
