/// Shared guard for the teacher attendance save action.
/// Every roster member must have an explicit or previously saved status.
bool canSaveTeacherAttendance({
  required int rosterCount,
  required int unmarkedCount,
  required bool saving,
  required bool loadingExisting,
  required bool existingAttendanceLoadFailed,
}) {
  return rosterCount > 0 &&
      unmarkedCount == 0 &&
      !saving &&
      !loadingExisting &&
      !existingAttendanceLoadFailed;
}
