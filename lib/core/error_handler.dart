// lib/core/error_handler.dart
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

/// Centralized error handling utility
/// Provides consistent error messages and debugging information
class ErrorHandler {

  /// Handle Firebase errors and return user-friendly messages
  static String handleFirebaseError(dynamic error) {
    String errorMessage = 'An unexpected error occurred';

    print("❌ ErrorHandler: Handling Firebase error: $error");

    if (error is FirebaseException) {
      switch (error.code) {
        case 'permission-denied':
          errorMessage = 'Access denied. Please check your permissions.';
          break;
        case 'unavailable':
          errorMessage = 'Service temporarily unavailable. Please try again.';
          break;
        case 'deadline-exceeded':
          errorMessage = 'Request timed out. Please check your connection.';
          break;
        case 'not-found':
          errorMessage = 'Requested data not found.';
          break;
        case 'already-exists':
          errorMessage = 'Data already exists.';
          break;
        case 'resource-exhausted':
          errorMessage = 'Too many requests. Please try again later.';
          break;
        case 'failed-precondition':
          errorMessage = 'Invalid operation. Please refresh and try again.';
          break;
        case 'aborted':
          errorMessage = 'Operation was aborted. Please try again.';
          break;
        case 'out-of-range':
          errorMessage = 'Invalid input data.';
          break;
        case 'unimplemented':
          errorMessage = 'Feature not available.';
          break;
        case 'internal':
          errorMessage = 'Internal server error. Please try again later.';
          break;
        case 'cancelled':
          errorMessage = 'Operation was cancelled.';
          break;
        default:
          errorMessage = error.message ?? 'Firebase error occurred';
      }
    } else if (error is FormatException) {
      errorMessage = 'Invalid data format.';
    } else if (error is TypeError) {
      errorMessage = 'Data type error occurred.';
    } else {
      errorMessage = error.toString();
    }

    print("📝 ErrorHandler: Converted to user message: $errorMessage");
    return errorMessage;
  }

  /// Show error snackbar with consistent styling
  static void showErrorSnackBar(BuildContext context, String message, {
    Duration duration = const Duration(seconds: 4),
    SnackBarAction? action,
  }) {
    if (!context.mounted) return;

    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.error_outline, color: Colors.white, size: 20),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                message,
                style: const TextStyle(color: Colors.white),
              ),
            ),
          ],
        ),
        backgroundColor: Colors.red[600],
        duration: duration,
        action: action,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
    );
  }

  /// Show success snackbar with consistent styling
  static void showSuccessSnackBar(BuildContext context, String message, {
    Duration duration = const Duration(seconds: 3),
    SnackBarAction? action,
  }) {
    if (!context.mounted) return;

    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.check_circle_outline, color: Colors.white, size: 20),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                message,
                style: const TextStyle(color: Colors.white),
              ),
            ),
          ],
        ),
        backgroundColor: Colors.green[600],
        duration: duration,
        action: action,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
    );
  }

  /// Show info snackbar with consistent styling
  static void showInfoSnackBar(BuildContext context, String message, {
    Duration duration = const Duration(seconds: 3),
    SnackBarAction? action,
  }) {
    if (!context.mounted) return;

    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.info_outline, color: Colors.white, size: 20),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                message,
                style: const TextStyle(color: Colors.white),
              ),
            ),
          ],
        ),
        backgroundColor: Colors.blue[600],
        duration: duration,
        action: action,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
    );
  }

  /// Show error dialog with retry option
  static void showErrorDialog(
      BuildContext context, {
        required String title,
        required String message,
        VoidCallback? onRetry,
        VoidCallback? onCancel,
      }) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Row(
            children: [
              const Icon(Icons.error_outline, color: Colors.red, size: 24),
              const SizedBox(width: 8),
              Expanded(child: Text(title)),
            ],
          ),
          content: Text(message),
          actions: [
            if (onCancel != null)
              TextButton(
                onPressed: () {
                  Navigator.of(context).pop();
                  onCancel();
                },
                child: const Text('Cancel'),
              ),
            if (onRetry != null)
              ElevatedButton(
                onPressed: () {
                  Navigator.of(context).pop();
                  onRetry();
                },
                child: const Text('Retry'),
              )
            else
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('OK'),
              ),
          ],
        );
      },
    );
  }

  /// Log error with consistent format
  static void logError(String context, dynamic error, [StackTrace? stackTrace]) {
    print("❌ $context: $error");
    if (stackTrace != null) {
      print("📍 Stack trace: $stackTrace");
    }
  }

  /// Log info with consistent format
  static void logInfo(String context, String message) {
    print("ℹ️ $context: $message");
  }

  /// Log success with consistent format
  static void logSuccess(String context, String message) {
    print("✅ $context: $message");
  }

  /// Handle network connectivity errors
  static String handleNetworkError(dynamic error) {
    String errorMessage = 'Network error occurred';

    if (error.toString().contains('SocketException') ||
        error.toString().contains('NetworkException')) {
      errorMessage = 'No internet connection. Please check your network.';
    } else if (error.toString().contains('TimeoutException')) {
      errorMessage = 'Request timed out. Please try again.';
    } else if (error.toString().contains('HandshakeException')) {
      errorMessage = 'SSL connection error. Please try again.';
    }

    logError('NetworkError', errorMessage);
    return errorMessage;
  }

  /// Show loading dialog
  static void showLoadingDialog(BuildContext context, {String? message}) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return AlertDialog(
          content: Row(
            children: [
              const CircularProgressIndicator(),
              const SizedBox(width: 16),
              Expanded(
                child: Text(message ?? 'Loading...'),
              ),
            ],
          ),
        );
      },
    );
  }

  /// Hide loading dialog
  static void hideLoadingDialog(BuildContext context) {
    if (context.mounted) {
      Navigator.of(context, rootNavigator: true).pop();
    }
  }
}