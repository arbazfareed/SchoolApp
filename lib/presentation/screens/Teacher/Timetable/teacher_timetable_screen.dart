import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:school_system/data/models/class_schedule.dart';
import 'package:school_system/data/repositories/class_schedule_repository.dart';

class TeacherTimetableScreen extends StatefulWidget {
  const TeacherTimetableScreen({super.key, this.teacherId, this.schedules});

  /// Optional seams keep the screen independently testable without Firebase.
  final String? teacherId;
  final Stream<List<ClassSchedule>>? schedules;

  @override
  State<TeacherTimetableScreen> createState() => _TeacherTimetableScreenState();
}

class _TeacherTimetableScreenState extends State<TeacherTimetableScreen> {
  static const _days = <int, String>{
    DateTime.monday: 'Monday',
    DateTime.tuesday: 'Tuesday',
    DateTime.wednesday: 'Wednesday',
    DateTime.thursday: 'Thursday',
    DateTime.friday: 'Friday',
    DateTime.saturday: 'Saturday',
    DateTime.sunday: 'Sunday',
  };

  late Stream<List<ClassSchedule>> _scheduleStream;
  int _streamRevision = 0;

  @override
  void initState() {
    super.initState();
    _bindScheduleStream();
  }

  void _bindScheduleStream() {
    _streamRevision++;
    if (widget.schedules != null) {
      _scheduleStream = widget.schedules!;
      return;
    }
    final uid = widget.teacherId ?? FirebaseAuth.instance.currentUser?.uid;
    if (uid == null || uid.trim().isEmpty) {
      _scheduleStream = Stream.error(StateError('A signed-in teacher account is required to view this timetable.'));
      return;
    }
    _scheduleStream = ClassScheduleRepository().watchTeacherSchedules(uid);
  }

  @override
  void didUpdateWidget(covariant TeacherTimetableScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.teacherId != widget.teacherId ||
        oldWidget.schedules != widget.schedules) {
      // A reused route can receive a different teacher or stream. Rebind and
      // reset StreamBuilder state so the previous teacher's periods are not
      // kept visible while the replacement stream is waiting.
      _bindScheduleStream();
    }
  }

  void _retry() => setState(_bindScheduleStream);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('My Weekly Timetable')),
      body: StreamBuilder<List<ClassSchedule>>(
        key: ValueKey(_streamRevision),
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
                    OutlinedButton.icon(onPressed: _retry, icon: const Icon(Icons.refresh), label: const Text('Retry')),
                  ],
                ),
              ),
            );
          }
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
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
                    Text('No timetable periods assigned yet.', textAlign: TextAlign.center),
                    SizedBox(height: 6),
                    Text('Your administrator can add periods in Class Management.', textAlign: TextAlign.center),
                  ],
                ),
              ),
            );
          }
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
            children: [
              Text('Only periods assigned to your teacher account are shown.', style: Theme.of(context).textTheme.bodySmall),
              const SizedBox(height: 12),
              for (final day in _days.entries)
                _buildDayCard(context, day.key, day.value, periods),
            ],
          );
        },
      ),
    );
  }

  Widget _buildDayCard(BuildContext context, int day, String label, List<ClassSchedule> allPeriods) {
    final periods = allPeriods.where((period) => period.dayOfWeek == day && period.active).toList()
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
                subtitle: Text('${period.className} • Section ${period.section}${period.room.trim().isEmpty ? '' : ' • ${period.room}'}'),
                trailing: Text(period.timeLabel, textAlign: TextAlign.end),
              )).toList(),
      ),
    );
  }
}
