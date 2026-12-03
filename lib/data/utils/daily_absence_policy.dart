/// Determines whether every attendance record for a student on a date is
/// marked absent. Mixed present/late/excused records must be reviewed before
/// an administrator calls the family about a full-day absence.
bool isConfirmedFullDayAbsence(Iterable<String> statuses) {
  final values = statuses.toList(growable: false);
  return values.isNotEmpty && values.every((status) => status == 'absent');
}
