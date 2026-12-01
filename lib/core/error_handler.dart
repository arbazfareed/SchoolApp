import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';

/// Converts infrastructure errors to safe, actionable messages for the UI.
class ErrorHandler {
  static String handleFirebaseError(Object error) {
    if (error is FirebaseException) {
      switch (error.code) {
        case 'permission-denied': return 'Access denied. Please check your permissions.';
        case 'unavailable': return 'Service temporarily unavailable. Please try again.';
        case 'deadline-exceeded': return 'Request timed out. Please check your connection.';
        case 'not-found': return 'Requested data not found.';
        case 'already-exists': return 'Data already exists.';
        case 'resource-exhausted': return 'Too many requests. Please try again later.';
        case 'failed-precondition': return 'Invalid operation. Please refresh and try again.';
        case 'aborted': return 'Operation was aborted. Please try again.';
        case 'out-of-range': return 'Invalid input data.';
        case 'unimplemented': return 'Feature not available.';
        case 'internal': return 'Internal server error. Please try again later.';
        case 'cancelled': return 'Operation was cancelled.';
        case 'unauthenticated': return 'Your session has expired. Please sign in again.';
        default: return 'Unable to complete the request. Please try again.';
      }
    }
    if (error is FormatException) return 'Invalid data format.';
    if (error is TypeError) return 'Data type error occurred.';
    return 'Something went wrong. Please try again.';
  }

  static void showErrorSnackBar(BuildContext context, String message, {
    Duration duration = const Duration(seconds: 4), SnackBarAction? action,
  }) {
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)..hideCurrentSnackBar()..showSnackBar(SnackBar(
      content: Row(children: [const Icon(Icons.error_outline, color: Colors.white, size: 20), const SizedBox(width: 8), Expanded(child: Text(message, style: const TextStyle(color: Colors.white)))]),
      backgroundColor: Colors.red[600], duration: duration, action: action,
      behavior: SnackBarBehavior.floating, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
    ));
  }

  static void showSuccessSnackBar(BuildContext context, String message, {Duration duration = const Duration(seconds: 3)}) {
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)..hideCurrentSnackBar()..showSnackBar(SnackBar(
      content: Row(children: [const Icon(Icons.check_circle_outline, color: Colors.white, size: 20), const SizedBox(width: 8), Expanded(child: Text(message, style: const TextStyle(color: Colors.white)))]),
      backgroundColor: Colors.green[600], duration: duration, behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
    ));
  }

  static void showInfoSnackBar(BuildContext context, String message, {Duration duration = const Duration(seconds: 3)}) {
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)..hideCurrentSnackBar()..showSnackBar(SnackBar(
      content: Row(children: [const Icon(Icons.info_outline, color: Colors.white, size: 20), const SizedBox(width: 8), Expanded(child: Text(message, style: const TextStyle(color: Colors.white)))]),
      backgroundColor: Colors.blue[600], duration: duration, behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
    ));
  }

  static void showErrorDialog(BuildContext context, {required String title, required String message, VoidCallback? onRetry, VoidCallback? onCancel}) {
    if (!context.mounted) return;
    showDialog<void>(context: context, barrierDismissible: false, builder: (context) => AlertDialog(
      title: Row(children: [const Icon(Icons.error_outline, color: Colors.red, size: 24), const SizedBox(width: 8), Expanded(child: Text(title))]),
      content: Text(message), actions: [
        if (onCancel != null) TextButton(onPressed: () { Navigator.of(context).pop(); onCancel(); }, child: const Text('Cancel')),
        if (onRetry != null) ElevatedButton(onPressed: () { Navigator.of(context).pop(); onRetry(); }, child: const Text('Retry')),
        if (onRetry == null && onCancel == null) TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('OK')),
      ],
    ));
  }

  static void logError(String context, Object error, [StackTrace? stackTrace]) {
    debugPrint('Error in $context: $error');
    if (stackTrace != null) debugPrintStack(stackTrace: stackTrace);
  }
  static void logInfo(String context, String message) => debugPrint('$context: $message');
  static void logSuccess(String context, String message) => debugPrint('$context: $message');

  static String handleNetworkError(Object error) {
    final text = error.toString();
    if (text.contains('SocketException') || text.contains('NetworkException')) return 'No internet connection. Please check your network.';
    if (text.contains('TimeoutException')) return 'Request timed out. Please try again.';
    if (text.contains('HandshakeException')) return 'Secure connection error. Please try again.';
    return 'Network error occurred. Please try again.';
  }

  static void showLoadingDialog(BuildContext context, {String? message}) {
    if (!context.mounted) return;
    showDialog<void>(context: context, barrierDismissible: false, builder: (context) => AlertDialog(content: Row(children: [const CircularProgressIndicator(), const SizedBox(width: 16), Expanded(child: Text(message ?? 'Loading...'))])));
  }
  static void hideLoadingDialog(BuildContext context) {
    if (context.mounted) Navigator.of(context, rootNavigator: true).pop();
  }
}