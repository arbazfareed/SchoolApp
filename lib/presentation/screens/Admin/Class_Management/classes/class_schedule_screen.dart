import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:school_system/data/models/class_schedule.dart';
import 'package:school_system/data/repositories/class_schedule_repository.dart';
import 'package:school_system/presentation/widgets/Admin/Common/admin_bottom_nav.dart';
import 'package:school_system/routes/app_routes.dart';

class ClassScheduleScreen extends StatefulWidget {
  const ClassScheduleScreen({super.key});

  @override
  State<ClassScheduleScreen> createState() => _ClassScheduleScreenState();
}

class _ClassScheduleScreenState extends State<ClassScheduleScreen> {
  final _db = FirebaseFirestore.instance;
  late final ClassScheduleRepository _repository = ClassScheduleRepository(firestore: _db);
  bool _saving = false;

  static const _days = <int, String>{
    DateTime.monday: 'Monday',
    DateTime.tuesday: 'Tuesday',
    DateTime.wednesday: 'Wednesday',
    DateTime.thursday: 'Thursday',
    DateTime.friday: 'Friday',
    DateTime.saturday: 'Saturday',
    DateTime.sunday: 'Sunday',
  };

  void _message(String value) {
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(value)));
  }

  Future<void> _createPeriod({
    required List<QueryDocumentSnapshot<Map<String, dynamic>>> classes,
    required List<QueryDocumentSnapshot<Map<String, dynamic>>> courses,
    required List<QueryDocumentSnapshot<Map<String, dynamic>>> teachers,
    ClassSchedule? existing,
  }) async {
    if (classes.isEmpty || courses.isEmpty || teachers.isEmpty) {
      _message('Add an active class, course and teacher before creating a period.');
      return;
    }
    var day = existing?.dayOfWeek ?? DateTime.monday;
    String? className = existing?.className ?? classes.first.id;
    String? section = existing?.section;
    String? courseId = existing?.courseId ?? courses.first.id;
    String? teacherId = existing?.teacherId ?? teachers.first.id;
    var start = existing == null
        ? const TimeOfDay(hour: 8, minute: 0)
        : TimeOfDay(hour: existing.startMinute ~/ 60, minute: existing.startMinute % 60);
    var end = existing == null
        ? const TimeOfDay(hour: 8, minute: 40)
        : TimeOfDay(hour: existing.endMinute ~/ 60, minute: existing.endMinute % 60);
    final roomController = TextEditingController(text: existing?.room ?? '');

    List<String> sectionsFor(String? name) {
      final doc = classes.where((item) => item.id == name).firstOrNull;
      final raw = doc?.data()['sections'];
      if (raw is! List) return <String>[];
      final values = raw
          .whereType<String>()
          .map((s) => s.trim())
          .where((s) => s.isNotEmpty)
          .toSet()
          .toList();
      values.sort();
      return values;
    }

    section ??= sectionsFor(className).firstOrNull;
    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) {
          final sections = sectionsFor(className);
          if (existing != null && className == existing.className &&
              !sections.contains(existing.section)) {
            sections.add(existing.section);
          }
          if (!sections.contains(section)) section = sections.firstOrNull;
          Future<void> chooseTime(bool isStart) async {
            final picked = await showTimePicker(context: context, initialTime: isStart ? start : end);
            if (picked != null) setDialogState(() { if (isStart) { start = picked; } else { end = picked; } });
          }
          return AlertDialog(
            title: Text(existing == null ? 'Add class period' : 'Edit class period'),
            content: SizedBox(
              width: 460,
              child: SingleChildScrollView(
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  DropdownButtonFormField<int>(
                    value: day,
                    decoration: const InputDecoration(labelText: 'Day'),
                    items: _days.entries.map((e) => DropdownMenuItem(value: e.key, child: Text(e.value))).toList(),
                    onChanged: (v) => setDialogState(() => day = v ?? day),
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    value: className,
                    decoration: const InputDecoration(labelText: 'Class'),
                    items: [
                      ...classes.map((d) => DropdownMenuItem(value: d.id, child: Text((d.data()['className'] ?? d.id).toString()))),
                      if (existing != null && !classes.any((d) => d.id == existing.className))
                        DropdownMenuItem(value: existing.className, child: Text('${existing.className} (current)')),
                    ],
                    onChanged: (v) => setDialogState(() { className = v; section = sectionsFor(v).firstOrNull; }),
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    value: section,
                    decoration: const InputDecoration(labelText: 'Section'),
                    items: sections.map((s) => DropdownMenuItem(value: s, child: Text('Section $s'))).toList(),
                    onChanged: (v) => setDialogState(() => section = v),
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    value: courseId,
                    decoration: const InputDecoration(labelText: 'Course'),
                    items: [
                      ...courses.map((d) => DropdownMenuItem(value: d.id, child: Text((d.data()['name'] ?? d.id).toString()))),
                      if (existing != null && !courses.any((d) => d.id == existing.courseId))
                        DropdownMenuItem(value: existing.courseId, child: Text('${existing.courseName} (current)')),
                    ],
                    onChanged: (v) => setDialogState(() => courseId = v),
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    value: teacherId,
                    decoration: const InputDecoration(labelText: 'Teacher'),
                    items: [
                      ...teachers.map((d) => DropdownMenuItem(value: d.id, child: Text((d.data()['fullName'] ?? d.data()['name'] ?? d.data()['email'] ?? d.id).toString()))),
                      if (existing != null && !teachers.any((d) => d.id == existing.teacherId))
                        DropdownMenuItem(value: existing.teacherId, child: Text('${existing.teacherId} (current assignment)')),
                    ],
                    onChanged: (v) => setDialogState(() => teacherId = v),
                  ),
                  const SizedBox(height: 10),
                  Row(children: [
                    Expanded(child: OutlinedButton.icon(onPressed: () => chooseTime(true), icon: const Icon(Icons.access_time), label: Text('Start: ${start.format(context)}'))),
                    const SizedBox(width: 8),
                    Expanded(child: OutlinedButton.icon(onPressed: () => chooseTime(false), icon: const Icon(Icons.access_time), label: Text('End: ${end.format(context)}'))),
                  ]),
                  const SizedBox(height: 10),
                  TextField(controller: roomController, maxLength: 40, decoration: const InputDecoration(labelText: 'Room (optional)', counterText: '')),
                ]),
              ),
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Cancel')),
              FilledButton(onPressed: () => Navigator.pop(dialogContext, true), child: Text(existing == null ? 'Save period' : 'Save changes')),
            ],
          );
        },
      ),
    );
    if (result != true) { roomController.dispose(); return; }
    final startMinute = start.hour * 60 + start.minute;
    final endMinute = end.hour * 60 + end.minute;
    setState(() => _saving = true);
    try {
      await _repository.save(ClassSchedule(
        id: existing?.id ?? '',
        dayOfWeek: day,
        className: className ?? '',
        section: section ?? '',
        courseId: courseId ?? '',
        courseName: courses.where((doc) => doc.id == courseId).map((doc) => (doc.data()['name'] ?? doc.id).toString()).firstOrNull ?? courseId ?? '',
        teacherId: teacherId ?? '',
        startMinute: startMinute,
        endMinute: endMinute,
        room: roomController.text,
      ));
      _message(existing == null
          ? 'Period saved. No class, teacher or room conflict found.'
          : 'Period updated. No class, teacher or room conflict found.');
    } catch (error) {
      final message = error.toString().replaceFirst('Bad state: ', '').replaceFirst('Invalid argument(s): ', '');
      _message(message);
    } finally {
      roomController.dispose();
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Class Schedule')),
      bottomNavigationBar: const AdminBottomNav(currentRoute: AppRoutes.manageClasses),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: _db.collection('school_classes').where('active', isEqualTo: true).snapshots(),
        builder: (context, classSnapshot) {
          if (classSnapshot.hasError) return _error('Unable to load classes: ${classSnapshot.error}');
          if (!classSnapshot.hasData) return const Center(child: CircularProgressIndicator());
          return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: _db.collection('courses').where('active', isEqualTo: true).snapshots(),
            builder: (context, courseSnapshot) {
              if (courseSnapshot.hasError) return _error('Unable to load courses: ${courseSnapshot.error}');
              if (!courseSnapshot.hasData) return const Center(child: CircularProgressIndicator());
              return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                stream: _db.collection('users').where('role', isEqualTo: 'teacher').snapshots(),
                builder: (context, teacherSnapshot) {
                  if (teacherSnapshot.hasError) return _error('Unable to load teachers: ${teacherSnapshot.error}');
                  if (!teacherSnapshot.hasData) return const Center(child: CircularProgressIndicator());
                  final classes = classSnapshot.data!.docs;
                  final courses = courseSnapshot.data!.docs;
                  final teachers = teacherSnapshot.data!.docs.where((d) => d.data()['accountDisabled'] != true).toList();
                  return StreamBuilder<List<ClassSchedule>>(
                    stream: _repository.watchSchedules(),
                    builder: (context, scheduleSnapshot) {
                      if (scheduleSnapshot.hasError) return _error('Unable to load timetable: ${scheduleSnapshot.error}');
                      if (!scheduleSnapshot.hasData) return const Center(child: CircularProgressIndicator());
                      final periods = scheduleSnapshot.data!;
                      return Stack(children: [
                        if (periods.isEmpty)
                          const Center(child: Text('No periods scheduled yet. Add the first class period.'))
                        else
                          ListView.builder(
                            padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
                            itemCount: periods.length,
                            itemBuilder: (context, index) {
                              final period = periods[index];
                              final course = courses.where((d) => d.id == period.courseId).firstOrNull;
                              final teacher = teachers.where((d) => d.id == period.teacherId).firstOrNull;
                              return Card(
                                child: ListTile(
                                  leading: CircleAvatar(child: Text(period.dayOfWeek.toString())),
                                  title: Text('${period.className} • ${period.section}  |  ${period.timeLabel}'),
                                  subtitle: Text('${_days[period.dayOfWeek]} • ${course?.data()['name'] ?? period.courseId}\nTeacher: ${teacher?.data()['fullName'] ?? teacher?.data()['name'] ?? period.teacherId}${period.room.isEmpty ? '' : ' • Room: ${period.room}'}'),
                                  isThreeLine: true,
                                  trailing: Wrap(
                                    spacing: 0,
                                    children: [
                                      IconButton(
                                        tooltip: 'Edit period',
                                        icon: const Icon(Icons.edit_outlined),
                                        onPressed: _saving ? null : () => _createPeriod(
                                          classes: classes,
                                          courses: courses,
                                          teachers: teachers,
                                          existing: period,
                                        ),
                                      ),
                                      IconButton(
                                        tooltip: 'Remove period',
                                        icon: const Icon(Icons.delete_outline),
                                        onPressed: _saving ? null : () async {
                                          try { await _repository.deactivate(period.id); _message('Period removed.'); }
                                          catch (error) { _message('Could not remove period: $error'); }
                                        },
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                        Positioned(
                          right: 16,
                          bottom: 16,
                          child: FloatingActionButton.extended(
                            onPressed: _saving ? null : () => _createPeriod(classes: classes, courses: courses, teachers: teachers),
                            icon: const Icon(Icons.add),
                            label: Text(_saving ? 'Saving…' : 'Add period'),
                          ),
                        ),
                      ]);
                    },
                  );
                },
              );
            },
          );
        },
      ),
    );
  }

  Widget _error(String message) => Center(
        child: Padding(padding: const EdgeInsets.all(24), child: Text(message)),
      );
}
