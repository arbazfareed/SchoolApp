import 'package:flutter/material.dart';

class SplashScreen extends StatelessWidget {
  final Function(ThemeMode) onThemeChanged;

  const SplashScreen({super.key, required this.onThemeChanged});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      body: SafeArea(
        child: Stack(
          children: [
            // Center logo & title
            Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    height: 96,
                    width: 96,
                    decoration: BoxDecoration(
                      color: isDark
                          ? Colors.grey[800]
                          : const Color(0xFFE2E8F0), // slate-200
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.school,
                      size: 48,
                      color: Color(0xFF1173d4),
                    ),
                  ),
                  const SizedBox(height: 24),
                  Text(
                    "School App",
                    style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                      color: isDark
                          ? Colors.white
                          : const Color(0xFF1E293B), // slate-800
                    ),
                  ),
                ],
              ),
            ),

            // Bottom loading bar
            Positioned(
              bottom: 100,
              left: 32,
              right: 32,
              child: Column(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: LinearProgressIndicator(
                      minHeight: 8,
                      backgroundColor: isDark
                          ? Colors.grey[700]
                          : const Color(0xFFE2E8F0),
                      valueColor: const AlwaysStoppedAnimation(Color(0xFF1173d4)),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    "Loading...",
                    style: TextStyle(
                      fontSize: 14,
                      color: isDark
                          ? Colors.grey[400]
                          : const Color(0xFF64748B), // slate-500
                    ),
                  ),
                ],
              ),
            ),

            // Theme toggle buttons
            Positioned(
              top: 16,
              right: 16,
              child: PopupMenuButton<ThemeMode>(
                icon: const Icon(Icons.more_vert),
                onSelected: onThemeChanged,
                itemBuilder: (context) => [
                  const PopupMenuItem(
                    value: ThemeMode.light,
                    child: Text("Light Mode"),
                  ),
                  const PopupMenuItem(
                    value: ThemeMode.dark,
                    child: Text("Dark Mode"),
                  ),
                  const PopupMenuItem(
                    value: ThemeMode.system,
                    child: Text("System Default"),
                  ),
                ],
              ),
            ),

            // Version text
            const Positioned(
              bottom: 20,
              left: 0,
              right: 0,
              child: Text(
                "Version 1.0.0",
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12, color: Colors.grey),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
