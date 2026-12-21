import 'dart:async';

import 'package:flutter/material.dart';
import 'package:school_system/data/models/class_schedule.dart';
import 'package:school_system/data/repositories/class_schedule_repository.dart';
import 'package:school_system/presentation/widgets/common/shimmer_loader.dart';

typedef TeacherTodayScheduleStreamFactory = Stream<List<ClassSchedule>> Function(String teacherId);
typedef TeacherDashboardClock = DateTime Function();

/// Shows the signed-in teacher's actual periods for the current weekday.
class TeacherTodayScheduleSection extends StatefulWidget {
  const TeacherTodayScheduleSection({
    super.key,
    required this.teacherId,
    this.streamFactory,
    this.now,
    this.refreshRevision = 0,
  });

  final String? teacherId;
  final TeacherTodayScheduleStreamFactory? streamFactory;
  final TeacherDashboardClock? now;
  final int refreshRevision;

  @override
  State<TeacherTodayScheduleSection> createState() => _TeacherTodayScheduleSectionState();
}

class _TeacherTodayScheduleSectionState extends State<TeacherTodayScheduleSection> {
  Stream<List<ClassSchedule>>? _stream;
  int _revision = 0;
  Timer? _clockTimer;

  @override
  void initState() {
    super.initState();
    _bind();
    _scheduleClockRefresh();
  }

  @override
  void didUpdateWidget(covariant TeacherTodayScheduleSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.teacherId != widget.teacherId ||
        oldWidget.streamFactory != widget.streamFactory ||
        oldWidget.refreshRevision != widget.refreshRevision) {
      _bind();
    }
    if (oldWidget.now != widget.now) {
      _scheduleClockRefresh();
    }
  }

  @override
  void dispose() {
    _clockTimer?.cancel();
    super.dispose();
  }

  void _scheduleClockRefresh() {
    _clockTimer?.cancel();
    final now = (widget.now ?? DateTime.now)();
    final untilNextMinute = Duration(minutes: 1) -
        Duration(seconds: now.second, milliseconds: now.millisecond, microseconds: now.microsecond);
    _clockTimer = Timer(untilNextMinute, () {
      if (!mounted) return;
      setState(() {});
      _clockTimer = Timer.periodic(const Duration(minutes: 1), (_) {
        if (mounted) setState(() {});
      });
    });
  }

  void _bind() {
    _revision++;
    final id = widget.teacherId?.trim();
    if (id == null || id.isEmpty) {
      _stream = null;
      return;
    }
    _stream = widget.streamFactory?.call(id) ??
        ClassScheduleRepository().watchTeacherSchedules(id);
  }

  void _retry() => setState(_bind);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final now = (widget.now ?? DateTime.now)();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text("Today's Classes", style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold)),
        const SizedBox(height: 12),
        if (_stream == null)
          _message(theme, 'Teacher account information is not available.')
        else
          StreamBuilder<List<ClassSchedule>>(
            key: ValueKey(_revision),
            stream: _stream,
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return Card(child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    const Text("Today's timetable could not be loaded."),
                    TextButton.icon(onPressed: _retry, icon: const Icon(Icons.refresh), label: const Text('Retry')),
                  ]),
                ));
              }
              if (!snapshot.hasData) {
                return const ShimmerLoader(width: double.infinity, height: 84, borderRadius: BorderRadius.all(Radius.circular(12)));
              }
              final periods = snapshot.data!
                  .where((p) => p.active && p.dayOfWeek == now.weekday)
                  .toList()
                ..sort((a, b) => a.startMinute.compareTo(b.startMinute));
              if (periods.isEmpty) return _message(theme, 'No classes are scheduled for today.');
              final minuteNow = now.hour * 60 + now.minute;
              final inProgressIndex = periods.indexWhere((p) => minuteNow >= p.startMinute && minuteNow < p.endMinute);
              final nextIndex = periods.indexWhere((p) => p.startMinute > minuteNow);
              return Card(
                child: Column(
                  children: [
                    for (var i = 0; i < periods.length; i++)
                      _periodTile(theme, periods[i], i == inProgressIndex,
                          i == nextIndex,
                          minuteNow >= periods[i].endMinute),
                  ],
                ),
              );
            },
          ),
      ],
    );
  }

  Widget _periodTile(ThemeData theme, ClassSchedule period, bool inProgress, bool upcoming, bool completed) {
    final status = inProgress ? 'In progress' : upcoming ? 'Next' : completed ? 'Completed' : 'Scheduled';
    final room = period.room.trim();
    final details = StringBuffer(
      '${period.className} • Section ${period.section} • ${period.timeLabel}',
    );
    if (room.isNotEmpty) {
      details.write(' • Room $room');
    }
    return ListTile(
      leading: CircleAvatar(child: Icon(inProgress ? Icons.play_arrow : Icons.schedule_outlined)),
      title: Text(period.courseName.isEmpty ? period.courseId : period.courseName),
      subtitle: Text(details.toString()),
      trailing: Text(status, style: theme.textTheme.labelSmall?.copyWith(
        color: inProgress || upcoming ? theme.colorScheme.primary : theme.colorScheme.onSurfaceVariant,
        fontWeight: inProgress || upcoming ? FontWeight.bold : FontWeight.normal,
      )),
    );
  }

  Widget _message(ThemeData theme, String value) => Card(
    child: Padding(padding: const EdgeInsets.all(16), child: Text(value, style: theme.textTheme.bodyMedium)),
  );
}
