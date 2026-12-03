/// Shared guard for the teacher attendance save action.
/// Existing records must load successfully before defaults can be saved.
bool canSaveTeacherAttendance({
  required int rosterCount,
  required bool saving,
  required bool loadingExisting,
  required bool existingAttendanceLoadFailed,
}) {
  return rosterCount > 0 &&
      !saving &&
      !loadingExisting &&
      !existingAttendanceLoadFailed;
}
