import 'package:flutter_test/flutter_test.dart';
import 'package:school_system/data/repositories/class_registry_repository.dart';

void main() {
  group('ClassRegistryRepository.parseClassRegistry', () {
    test('returns active classes with sorted unique non-empty sections', () {
      final result = ClassRegistryRepository.parseClassRegistry([
        MapEntry('Grade 2', {
          'className': 'Grade 2',
          'active': true,
          'sections': ['B', 'A', 'A', '', '  C  ', 12],
        }),
        MapEntry('Grade 1', {
          'className': ' Grade 1 ',
          'active': true,
          'sections': ['Blue'],
        }),
        MapEntry('Archived', {
          'className': 'Archived',
          'active': false,
          'sections': ['A'],
        }),
      ]);

      expect(result.keys.toList(), ['Grade 2', 'Grade 1']);
      expect(result['Grade 2'], ['A', 'B', 'C']);
      expect(result.containsKey('Archived'), isFalse);
    });

    test('uses document ID when className is absent and rejects blank names', () {
      final result = ClassRegistryRepository.parseClassRegistry([
        MapEntry('Legacy Grade', {
          'active': true,
          'sections': ['A'],
        }),
        MapEntry('   ', {
          'className': ' ',
          'active': true,
          'sections': ['A'],
        }),
      ]);

      expect(result, {'Legacy Grade': ['A']});
    });

    test('ignores duplicate class names and malformed section values', () {
      final result = ClassRegistryRepository.parseClassRegistry([
        MapEntry('grade-1', {
          'className': 'Grade 1',
          'active': true,
          'sections': 'A',
        }),
        MapEntry('grade-1-duplicate', {
          'className': 'Grade 1',
          'active': true,
          'sections': ['B'],
        }),
      ]);

      expect(result, {'Grade 1': []});
    });

    test('includes archived classes only when historical reporting is requested', () {
      final records = [
        MapEntry('Current', {
          'className': 'Current',
          'active': true,
          'sections': ['A'],
        }),
        MapEntry('Archived', {
          'className': 'Archived',
          'active': false,
          'sections': ['B', 'A', 'A'],
        }),
      ];

      expect(
        ClassRegistryRepository.parseClassRegistry(records).keys,
        ['Current'],
      );
      expect(
        ClassRegistryRepository.parseClassRegistry(
          records,
          includeInactive: true,
        ),
        {'Current': ['A'], 'Archived': ['A', 'B']},
      );
    });

    test('treats legacy records without active flag as archived in history mode', () {
      final result = ClassRegistryRepository.parseClassRegistry([
        MapEntry('Legacy Class', {
          'sections': ['A'],
        }),
      ], includeInactive: true);

      expect(result, {'Legacy Class': ['A']});
    });
  });
}
