import 'package:flutter/material.dart';

/// Inline error state with optional retry and dismissal actions.
class ErrorDisplay extends StatelessWidget {
  final String error;
  final VoidCallback? onDismiss;
  final VoidCallback? onRetry;

  const ErrorDisplay({super.key, required this.error, this.onDismiss, this.onRetry});

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity, margin: const EdgeInsets.only(bottom: 16), padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(color: Colors.red.withOpacity(0.1), borderRadius: BorderRadius.circular(8), border: Border.all(color: Colors.red.withOpacity(0.3))),
    child: Row(children: [
      const Icon(Icons.error_outline, color: Colors.red, size: 20), const SizedBox(width: 8),
      Expanded(child: Text(error, style: const TextStyle(color: Colors.red, fontSize: 14))),
      if (onRetry != null) IconButton(tooltip: 'Retry', onPressed: onRetry, icon: const Icon(Icons.refresh, color: Colors.red)),
      if (onDismiss != null) IconButton(tooltip: 'Dismiss', onPressed: onDismiss, icon: const Icon(Icons.close, color: Colors.red, size: 18)),
    ]),
  );
}