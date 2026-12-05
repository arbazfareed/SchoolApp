import 'package:flutter_test/flutter_test.dart';
import 'package:school_system/data/models/class_schedule.dart';
import 'package:school_system/data/repositories/class_schedule_repository.dart';

ClassSchedule period({
  String id = 'candidate',
  int day = DateTime.monday,
  String className = 'Grade 5',
  String section = 'A',
  String course = 'math',
  String teacher = 'teacher-1',
  int start = 540,
  int end = 580,
  String room = '',
  bool active = true,
}) => ClassSchedule(
      id: id,
      dayOfWeek: day,
      className: className,
      section: section,
      courseId: course,
      teacherId: teacher,
      startMinute: start,
      endMinute: end,
      room: room,
      active: active,
    );

void main() {
  group('ClassScheduleRepository.findConflict', () {
    test('blocks overlapping periods for the same class and section', () {
      final conflict = ClassScheduleRepository.findConflict(
        period(course: 'science', start: 550, end: 590),
        [period()],
      );
      expect(conflict, contains('class and section'));
    });

    test('blocks a teacher assigned to another class at the same time', () {
      final conflict = ClassScheduleRepository.findConflict(
        period(className: 'Grade 6', section: 'B', start: 550, end: 590),
        [period()],
      );
      expect(conflict, contains('teacher'));
      expect(conflict, contains('Grade 5'));
    });

    test('blocks the same room from being double-booked', () {
      final conflict = ClassScheduleRepository.findConflict(
        period(className: 'Grade 6', section: 'B', teacher: 'teacher-2',
            room: 'Room 2', start: 550, end: 590),
        [period(room: 'room 2')],
      );
      expect(conflict, contains('Room 2'));
    });

    test('allows adjacent periods', () {
      expect(
        ClassScheduleRepository.findConflict(
          period(start: 580, end: 620),
          [period()],
        ),
        isNull,
      );
    });

    test('allows periods on different days', () {
      expect(
        ClassScheduleRepository.findConflict(
          period(day: DateTime.tuesday, start: 550, end: 590),
          [period()],
        ),
        isNull,
      );
    });

    test('ignores inactive saved periods', () {
      expect(
        ClassScheduleRepository.findConflict(
          period(start: 550, end: 590),
          [period(active: false)],
        ),
        isNull,
      );
    });

    test('validates required fields and time ranges', () {
      expect(
        () => ClassScheduleRepository.validate(period(start: 600, end: 600)),
        throwsArgumentError,
      );
      expect(
        () => ClassScheduleRepository.validate(period(teacher: ' ')),
        throwsArgumentError,
      );
    });
  });
}
