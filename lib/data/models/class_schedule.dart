/// A single weekly timetable period. Times are stored as minutes after midnight.
class ClassSchedule {
  const ClassSchedule({
    required this.id,
    required this.dayOfWeek,
    required this.className,
    required this.section,
    required this.courseId,
    required this.teacherId,
    required this.startMinute,
    required this.endMinute,
    this.room = '',
    this.courseName = '',
    this.active = true,
  });

  final String id;
  final int dayOfWeek; // DateTime.monday ... DateTime.sunday
  final String className;
  final String section;
  final String courseId;
  final String teacherId;
  final int startMinute;
  final int endMinute;
  final String room;
  final String courseName;
  final bool active;

  factory ClassSchedule.fromMap(String id, Map<String, dynamic> data) {
    return ClassSchedule(
      id: id,
      dayOfWeek: data['dayOfWeek'] as int,
      className: data['class'] as String,
      section: data['section'] as String,
      courseId: data['courseId'] as String,
      teacherId: data['teacherId'] as String,
      startMinute: data['startMinute'] as int,
      endMinute: data['endMinute'] as int,
      room: (data['room'] as String?) ?? '',
      courseName: (data['courseName'] as String?) ?? (data['courseId'] as String),
      active: data['active'] == true,
    );
  }

  Map<String, dynamic> toMap() => {
        'dayOfWeek': dayOfWeek,
        'class': className.trim(),
        'section': section.trim(),
        'courseId': courseId.trim(),
        'teacherId': teacherId.trim(),
        'startMinute': startMinute,
        'endMinute': endMinute,
        'room': room.trim(),
        'courseName': courseName.trim().isEmpty ? courseId.trim() : courseName.trim(),
        'active': active,
      };

  String get timeLabel => '${_time(startMinute)}–${_time(endMinute)}';

  static String _time(int minute) {
    final hour = minute ~/ 60;
    final mins = minute % 60;
    final suffix = hour < 12 ? 'AM' : 'PM';
    final displayHour = hour % 12 == 0 ? 12 : hour % 12;
    return '$displayHour:${mins.toString().padLeft(2, '0')} $suffix';
  }
}
