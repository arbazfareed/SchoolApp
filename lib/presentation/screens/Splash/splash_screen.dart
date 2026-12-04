import 'dart:async';

import 'package:flutter/material.dart';

import '../../../routes/app_routes.dart';

class SplashScreen extends StatefulWidget {
  final Function(ThemeMode) onThemeChanged;

  const SplashScreen({super.key, required this.onThemeChanged});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  static const _brandBlue = Color(0xFF1769E0);
  static const _brandNavy = Color(0xFF102A56);

  @override
  void initState() {
    super.initState();
    _initializeApp();
  }

  Future<void> _initializeApp() async {
    // Keep the branded splash visible briefly while the app's first frame settles.
    // AuthWrapper remains the single authority for auth/profile routing.
    await Future.delayed(const Duration(seconds: 2));

    if (!mounted) return;
    Navigator.pushReplacementNamed(context, AppRoutes.authWrapper);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final background = isDark ? const Color(0xFF0B1220) : const Color(0xFFF7FAFF);
    final foreground = isDark ? const Color(0xFFF4F7FC) : _brandNavy;
    final secondary = isDark ? const Color(0xFFAAB8CC) : const Color(0xFF64748B);
    final surface = isDark ? const Color(0xFF17243A) : Colors.white;

    return Scaffold(
      backgroundColor: background,
      body: Stack(
        children: [
          // Quiet decorative shapes add depth without competing with the brand.
          Positioned(
            top: -110,
            left: -90,
            child: _GlowOrb(
              size: 290,
              color: _brandBlue.withValues(alpha: isDark ? 0.16 : 0.10),
            ),
          ),
          Positioned(
            right: -130,
            bottom: -150,
            child: _GlowOrb(
              size: 340,
              color: const Color(0xFF55A5FF)
                  .withValues(alpha: isDark ? 0.12 : 0.14),
            ),
          ),
          SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                return Padding(
                  padding: EdgeInsets.fromLTRB(
                    constraints.maxWidth < 400 ? 20 : 32,
                    8,
                    constraints.maxWidth < 400 ? 20 : 32,
                    18,
                  ),
                  child: Column(
                    children: [
                      Align(
                        alignment: Alignment.topRight,
                        child: PopupMenuButton<ThemeMode>(
                          tooltip: 'Choose appearance',
                          icon: Icon(
                            Icons.tune_rounded,
                            color: secondary,
                            size: 23,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                          onSelected: widget.onThemeChanged,
                          itemBuilder: (context) => const [
                            PopupMenuItem(
                              value: ThemeMode.light,
                              child: Text('Light appearance'),
                            ),
                            PopupMenuItem(
                              value: ThemeMode.dark,
                              child: Text('Dark appearance'),
                            ),
                            PopupMenuItem(
                              value: ThemeMode.system,
                              child: Text('Use device setting'),
                            ),
                          ],
                        ),
                      ),
                      Expanded(
                        child: Center(
                          child: SingleChildScrollView(
                            
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 360),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  TweenAnimationBuilder<double>(
                                    tween: Tween(begin: 0.88, end: 1),
                                    duration: const Duration(milliseconds: 750),
                                    curve: Curves.easeOutBack,
                                    builder: (context, scale, child) => Transform.scale(
                                      scale: scale,
                                      child: child,
                                    ),
                                    child: Semantics(
                                      label: 'EduTrack education logo',
                                      image: true,
                                      child: Container(
                                        width: 116,
                                        height: 116,
                                        decoration: BoxDecoration(
                                          shape: BoxShape.circle,
                                          color: surface,
                                          gradient: LinearGradient(
                                            begin: Alignment.topLeft,
                                            end: Alignment.bottomRight,
                                            colors: isDark
                                                ? const [
                                                    Color(0xFF243B5D),
                                                    Color(0xFF14243D),
                                                  ]
                                                : const [
                                                    Colors.white,
                                                    Color(0xFFEAF2FF),
                                                  ],
                                          ),
                                          border: Border.all(
                                            color: _brandBlue.withValues(
                                              alpha: isDark ? 0.35 : 0.12,
                                            ),
                                          ),
                                          boxShadow: [
                                            BoxShadow(
                                              color: _brandBlue.withValues(
                                                alpha: isDark ? 0.12 : 0.14,
                                              ),
                                              blurRadius: 34,
                                              offset: const Offset(0, 14),
                                            ),
                                          ],
                                        ),
                                        child: const Icon(
                                          Icons.school_rounded,
                                          size: 58,
                                          color: _brandBlue,
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 30),
                                  Text(
                                    'EduTrack',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      color: foreground,
                                      fontSize: 34,
                                      height: 1.1,
                                      letterSpacing: -1.1,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  Text(
                                    'Learn. Grow. Excel.',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      color: secondary,
                                      fontSize: 15,
                                      letterSpacing: 1.1,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                  const SizedBox(height: 22),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 14,
                                      vertical: 8,
                                    ),
                                    decoration: BoxDecoration(
                                      color: _brandBlue.withValues(
                                        alpha: isDark ? 0.15 : 0.07,
                                      ),
                                      borderRadius: BorderRadius.circular(30),
                                    ),
                                    child: Text(
                                      'A smarter way to manage education',
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        color: isDark
                                            ? const Color(0xFF9CC4FF)
                                            : _brandBlue,
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 360),
                        child: Column(
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(20),
                              child: const LinearProgressIndicator(
                                minHeight: 5,
                                backgroundColor: Color(0x332D75E8),
                                valueColor:
                                    AlwaysStoppedAnimation<Color>(_brandBlue),
                              ),
                            ),
                            const SizedBox(height: 13),
                            Text(
                              'Preparing your workspace…',
                              style: TextStyle(
                                color: secondary,
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                                letterSpacing: 0.2,
                              ),
                            ),
                            const SizedBox(height: 28),
                            Text(
                              'VERSION 1.0.0',
                              style: TextStyle(
                                color: secondary.withValues(alpha: 0.8),
                                fontSize: 10,
                                letterSpacing: 1.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _GlowOrb extends StatelessWidget {
  final double size;
  final Color color;

  const _GlowOrb({required this.size, required this.color});

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            colors: [color, color.withValues(alpha: 0)],
          ),
        ),
      ),
    );
  }
}
