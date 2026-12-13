import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:school_system/data/models/class_schedule.dart';
import 'package:school_system/data/repositories/class_schedule_repository.dart';

class StudentTimetableScreen extends StatefulWidget {
  const StudentTimetableScreen({
    super.key,
    this.authUid,
    this.schedules,
    this.watchSchedules,
  });
  final String? authUid;
  final Stream<List<ClassSchedule>>? schedules;
  final Stream<List<ClassSchedule>> Function()? watchSchedules;
  final Stream<List<ClassSchedule>> Function()? watchSchedules;

  @override
  State<StudentTimetableScreen> createState() => _StudentTimetableScreenState();
}

class _StudentTimetableScreenState extends State<StudentTimetableScreen> {
  static const _days = <int, String>{
    DateTime.monday: 'Monday', DateTime.tuesday: 'Tuesday',
    DateTime.wednesday: 'Wednesday', DateTime.thursday: 'Thursday',
    DateTime.friday: 'Friday', DateTime.saturday: 'Saturday',
    DateTime.sunday: 'Sunday',
  };
  late Stream<List<ClassSchedule>> _scheduleStream;

  @override
  void initState() {
    super.initState();
    _bindScheduleStream();
  }

  void _bindScheduleStream() {
    if (widget.watchSchedules != null) {
      _scheduleStream = widget.watchSchedules!();
      return;
    }
    if (widget.schedules != null) {
      _scheduleStream = widget.schedules!;
      return;
    }
    final uid = widget.authUid ?? FirebaseAuth.instance.currentUser?.uid;
    if (uid == null || uid.trim().isEmpty) {
      _scheduleStream = Stream.error(
        StateError('A signed-in student account is required to view this timetable.'),
      );
      return;
    }
    _scheduleStream = ClassScheduleRepository().watchStudentSchedules(uid);
  }

  void _retry() => setState(_bindScheduleStream);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('My Weekly Timetable'),
        actions: [
          IconButton(
            tooltip: 'Refresh timetable',
            onPressed: widget.schedules != null && widget.watchSchedules == null
                ? null
                : _retry,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: StreamBuilder<List<ClassSchedule>>(
        stream: _scheduleStream,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.error_outline, size: 40),
                    const SizedBox(height: 12),
                    const Text('Unable to load your timetable.'),
                    const SizedBox(height: 8),
                    Text(snapshot.error.toString(), textAlign: TextAlign.center),
                    const SizedBox(height: 16),
                    OutlinedButton.icon(
                      onPressed: _retry,
                      icon: const Icon(Icons.refresh),
                      label: const Text('Retry'),
                    ),
                  ],
                ),
              ),
            );
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final periods = snapshot.data!;
          if (periods.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.calendar_today_outlined, size: 48),
                    SizedBox(height: 12),
                    Text('No timetable periods found for your class yet.', textAlign: TextAlign.center),
                    SizedBox(height: 6),
                    Text('Please check again later or contact your school administrator.', textAlign: TextAlign.center),
                  ],
                ),
              ),
            );
          }
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
            children: [
              Text('Your class and section timetable',
                style: Theme.of(context).textTheme.bodySmall),
              const SizedBox(height: 12),
              for (final day in _days.entries)
                _buildDayCard(context, day.key, day.value, periods),
            ],
          );
        },
      ),
    );
  }

  Widget _buildDayCard(BuildContext context, int day, String label,
      List<ClassSchedule> allPeriods) {
    final periods = allPeriods
        .where((period) => period.dayOfWeek == day && period.active)
        .toList()
      ..sort((a, b) => a.startMinute.compareTo(b.startMinute));
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: ExpansionTile(
        initiallyExpanded: day == DateTime.now().weekday,
        title: Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
        subtitle: Text('${periods.length} ${periods.length == 1 ? 'period' : 'periods'}'),
        children: periods.isEmpty
            ? const [ListTile(title: Text('No periods scheduled'))]
            : periods.map((period) => ListTile(
                leading: const Icon(Icons.schedule_outlined),
                title: Text(period.courseName.isEmpty ? period.courseId : period.courseName),
                subtitle: Text(
                  '${period.className} • Section ${period.section}'
                  '${period.room.trim().isEmpty ? '' : ' • ${period.room}'}',
                ),
                trailing: Text(period.timeLabel, textAlign: TextAlign.end),
              )).toList(),
      ),
    );
  }
}
