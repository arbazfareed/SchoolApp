import 'package:flutter_test/flutter_test.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:school_system/core/error_handler.dart';

void main() {
  group('ErrorHandler safe Firebase messages', () {
    test('maps common errors', () {
      expect(ErrorHandler.handleFirebaseError(FirebaseException(plugin: 'test', code: 'permission-denied')), contains('Access denied'));
      expect(ErrorHandler.handleFirebaseError(FirebaseException(plugin: 'test', code: 'unavailable')), contains('temporarily unavailable'));
      expect(ErrorHandler.handleFirebaseError(FirebaseException(plugin: 'test', code: 'deadline-exceeded')), contains('timed out'));
      expect(ErrorHandler.handleFirebaseError(FirebaseException(plugin: 'test', code: 'unauthenticated')), contains('session has expired'));
    });
    test('does not expose backend messages for unknown codes', () {
      final result = ErrorHandler.handleFirebaseError(FirebaseException(plugin: 'test', code: 'unknown', message: 'private server details'));
      expect(result, isNot(contains('private server details')));
      expect(result, contains('try again'));
    });
    test('handles format and type errors safely', () {
      expect(ErrorHandler.handleFirebaseError(const FormatException()), 'Invalid data format.');
      expect(ErrorHandler.handleFirebaseError(TypeError()), 'Data type error occurred.');
      expect(ErrorHandler.handleFirebaseError(Exception('secret')), 'Something went wrong. Please try again.');
    });
  });
  group('network error messaging', () {
    test('identifies connectivity, timeout and TLS failures', () {
      expect(ErrorHandler.handleNetworkError(Exception('SocketException')), contains('No internet'));
      expect(ErrorHandler.handleNetworkError(Exception('TimeoutException')), contains('timed out'));
      expect(ErrorHandler.handleNetworkError(Exception('HandshakeException')), contains('Secure connection'));
    });
    test('does not leak unknown network error detail', () {
      expect(ErrorHandler.handleNetworkError(Exception('secret host')), 'Network error occurred. Please try again.');
    });
  });
}