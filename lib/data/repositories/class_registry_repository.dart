import 'package:cloud_firestore/cloud_firestore.dart';

/// Reads the admin-managed class/section registry used by student records.
class ClassRegistryRepository {
  ClassRegistryRepository({FirebaseFirestore? firestore})
      : _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  /// Active classes for workflows that must not assign new students to archived
  /// classes.
  Stream<Map<String, List<String>>> watchActiveClasses() =>
      _watchClasses(includeInactive: false);

  /// All registered classes, including archived classes, for historical reports.
  /// Archiving a class must not make its existing attendance impossible to view.
  Stream<Map<String, List<String>>> watchAllClasses() =>
      _watchClasses(includeInactive: true);

  Stream<Map<String, List<String>>> _watchClasses({
    required bool includeInactive,
  }) =>
      _db.collection('school_classes').snapshots().map(
            (snapshot) => parseClassRegistry(
              snapshot.docs.map((doc) => MapEntry(doc.id, doc.data())),
              includeInactive: includeInactive,
            ),
          );

  /// Pure parser shared by Firestore mapping and unit tests.
  /// By default only active classes are returned to preserve existing callers.
  static Map<String, List<String>> parseClassRegistry(
    Iterable<MapEntry<String, Map<String, dynamic>>> records, {
    bool includeInactive = false,
  }) {
    final result = <String, List<String>>{};
    for (final record in records) {
      final data = record.value;
      if (!includeInactive && data['active'] != true) continue;
      final rawName = data['className'];
      final className = rawName is String && rawName.trim().isNotEmpty
          ? rawName.trim()
          : record.key.trim();
      if (className.isEmpty || result.containsKey(className)) continue;
      final rawSections = data['sections'];
      final sections = rawSections is List
          ? rawSections
              .whereType<String>()
              .map((section) => section.trim())
              .where((section) => section.isNotEmpty)
              .toSet()
              .toList()
          : <String>[];
      sections.sort();
      result[className] = sections;
    }
    return result;
  }
}
