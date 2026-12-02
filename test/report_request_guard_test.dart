import 'package:flutter_test/flutter_test.dart';
import '../lib/data/utils/report_request_guard.dart';

void main() {
  group('ReportRequestGuard', () {
    test('latest request supersedes an earlier request', () {
      final guard = ReportRequestGuard();
      final first = guard.begin();
      final second = guard.begin();
      expect(guard.isCurrent(first), isFalse);
      expect(guard.isCurrent(second), isTrue);
    });

    test('filter invalidation makes an in-flight request stale', () {
      final guard = ReportRequestGuard();
      final request = guard.begin();
      guard.invalidate();
      expect(guard.isCurrent(request), isFalse);
    });

    test('a request started after invalidation becomes current', () {
      final guard = ReportRequestGuard();
      final oldRequest = guard.begin();
      guard.invalidate();
      final newRequest = guard.begin();
      expect(guard.isCurrent(oldRequest), isFalse);
      expect(guard.isCurrent(newRequest), isTrue);
    });
  });
}
