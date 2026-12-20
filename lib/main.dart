// lib/main.dart
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:provider/provider.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';

import 'config/theme.dart';
import 'core/theme_service.dart';
import 'presentation/viewmodels/auth_viewmodel.dart';
import 'presentation/viewmodels/student_viewmodel.dart'; // Add Student ViewModel
import 'presentation/viewmodels/announcement_viewmodel.dart';
import 'routes/app_routes.dart';
import 'routes/route_generator.dart';
import 'firebase_options.dart';

// Theme Event
abstract class ThemeEvent {}
class ToggleTheme extends ThemeEvent {
  final ThemeMode mode;
  ToggleTheme(this.mode);
}

// Theme State
class ThemeState {
  final ThemeMode themeMode;
  ThemeState(this.themeMode);
}

// Theme BLoC
class ThemeBloc extends Bloc<ThemeEvent, ThemeState> {
  final ThemeService themeService;
  ThemeBloc({required ThemeMode initialTheme, required this.themeService})
      : super(ThemeState(initialTheme)) {
    on<ToggleTheme>((event, emit) {
      emit(ThemeState(event.mode));
      themeService.saveThemeMode(event.mode);
    });
  }
}

Future<void> main() async {
  print("🚀 App: Starting initialization");

  WidgetsFlutterBinding.ensureInitialized();

  try {
    // Initialize Firebase
    print("🔥 App: Initializing Firebase");
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    print("✅ App: Firebase initialized successfully");

    // Emulator routing is opt-in; production launches retain normal endpoints.
    const useFirebaseEmulators = bool.fromEnvironment(
      'USE_FIREBASE_EMULATORS',
      defaultValue: false,
    );
    if (useFirebaseEmulators) {
      const emulatorHost = String.fromEnvironment(
        'FIREBASE_EMULATOR_HOST',
        defaultValue: '127.0.0.1',
      );
      FirebaseAuth.instance.useAuthEmulator(emulatorHost, 9099);
      FirebaseFirestore.instance.useFirestoreEmulator(emulatorHost, 8080);
      FirebaseFunctions.instance.useFunctionsEmulator(emulatorHost, 5001);
      print('🧪 App: Firebase emulators enabled at $emulatorHost');
    }

    // Load saved theme
    final themeService = ThemeService();
    final savedTheme = await themeService.loadThemeMode();
    print("🎨 App: Theme loaded - $savedTheme");

    runApp(
      MultiProvider(
        providers: [
          // Theme management
          BlocProvider(
            create: (_) {
              print("🎨 App: Creating ThemeBloc");
              return ThemeBloc(
                initialTheme: savedTheme,
                themeService: themeService,
              );
            },
          ),

          // Authentication management
          ChangeNotifierProvider(
            create: (_) {
              print("🔐 App: Creating AuthViewModel");
              return AuthViewModel();
            },
          ),

          // Announcement management
          ChangeNotifierProvider(
            create: (_) => AnnouncementViewModel(),
          ),

          // Student management - NEW
          ChangeNotifierProvider(
            create: (_) {
              print("👥 App: Creating StudentViewModel");
              return StudentViewModel();
            },
          ),
        ],
        child: const SchoolApp(),
      ),
    );
  } catch (e) {
    print("❌ App: Error during initialization: $e");

    // Run app with error handling
    runApp(const SchoolSystemErrorApp());
  }
}

class SchoolApp extends StatelessWidget {
  const SchoolApp({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ThemeBloc, ThemeState>(
      builder: (context, state) {
        print("📱 SchoolApp: Building with theme mode: ${state.themeMode}");

        return MaterialApp(
          title: 'School App',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.lightTheme,
          darkTheme: AppTheme.darkTheme,
          themeMode: state.themeMode,
          initialRoute: AppRoutes.splash,
          onGenerateRoute: (settings) =>
              RouteGenerator.generateRoute(settings, (mode) {
                print("🎨 SchoolApp: Theme toggle requested: $mode");
                context.read<ThemeBloc>().add(ToggleTheme(mode));
              }),
        );
      },
    );
  }
}

/// Error App Widget for initialization failures
class SchoolSystemErrorApp extends StatelessWidget {
  const SchoolSystemErrorApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'School App - Error',
      home: Scaffold(
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.error_outline,
                size: 64,
                color: Colors.red,
              ),
              const SizedBox(height: 16),
              const Text(
                'Failed to Initialize App',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Please check your Firebase configuration',
                style: TextStyle(color: Colors.grey),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: () {
                  // Restart the app
                  main();
                },
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}