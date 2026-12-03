import 'package:cloud_firestore/cloud_firestore.dart';

/// Reads the admin-managed class/section registry used by student records.
class ClassRegistryRepository {
  ClassRegistryRepository({FirebaseFirestore? firestore})
      : _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  Stream<Map<String, List<String>>> watchActiveClasses() =>
      _db.collection('school_classes').orderBy('className').snapshots().map(
            (snapshot) => parseClassRegistry(snapshot.docs.map(
              (doc) => MapEntry(doc.id, doc.data()),
            )),
          );

  /// Pure parser shared by Firestore mapping and unit tests.
  static Map<String, List<String>> parseClassRegistry(
    Iterable<MapEntry<String, Map<String, dynamic>>> records,
  ) {
    final result = <String, List<String>>{};
    for (final record in records) {
      final data = record.value;
      if (data['active'] != true) continue;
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
