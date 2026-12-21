// lib/main.dart
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:provider/provider.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import 'config/theme.dart';
import 'core/theme_service.dart';
import 'presentation/viewmodels/auth_viewmodel.dart';
import 'presentation/viewmodels/student_viewmodel.dart';
import 'presentation/viewmodels/announcement_viewmodel.dart';
import 'routes/app_routes.dart';
import 'routes/route_generator.dart';
import 'firebase_options.dart';

abstract class ThemeEvent {}

class ToggleTheme extends ThemeEvent {
  final ThemeMode mode;
  ToggleTheme(this.mode);
}

class ThemeState {
  final ThemeMode themeMode;
  ThemeState(this.themeMode);
}

class ThemeBloc extends Bloc<ThemeEvent, ThemeState> {
  final ThemeService themeService;

  ThemeBloc({required ThemeMode initialTheme, required this.themeService})
      : super(ThemeState(initialTheme)) {
    on<ToggleTheme>((event, emit) async {
      // Apply immediately across the MaterialApp tree, then persist the choice.
      emit(ThemeState(event.mode));
      await themeService.saveThemeMode(event.mode);
    });
  }
}

Future<void> main() async {
  print("🚀 App: Starting initialization");

  WidgetsFlutterBinding.ensureInitialized();

  try {
    print("🔥 App: Initializing Firebase");
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    print("✅ App: Firebase initialized successfully");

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
      print('🧪 App: Firebase emulators enabled at $emulatorHost');
    }

    final themeService = ThemeService();
    final savedTheme = await themeService.loadThemeMode();
    print("🎨 App: Theme loaded - $savedTheme");

    runApp(
      MultiProvider(
        providers: [
          BlocProvider(
            create: (_) {
              print("🎨 App: Creating ThemeBloc");
              return ThemeBloc(
                initialTheme: savedTheme,
                themeService: themeService,
              );
            },
          ),
          ChangeNotifierProvider(
            create: (_) {
              print("🔐 App: Creating AuthViewModel");
              return AuthViewModel();
            },
          ),
          ChangeNotifierProvider(
            create: (_) => AnnouncementViewModel(),
          ),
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
    runApp(const SchoolSystemErrorApp());
  }
}

class SchoolApp extends StatelessWidget {
  const SchoolApp({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ThemeBloc, ThemeState>(
      builder: (context, state) {
        return MaterialApp(
          title: 'School App',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.lightTheme,
          darkTheme: AppTheme.darkTheme,
          themeMode: state.themeMode,
          initialRoute: AppRoutes.splash,
          onGenerateRoute: (settings) =>
              RouteGenerator.generateRoute(settings, (mode) {
            context.read<ThemeBloc>().add(ToggleTheme(mode));
          }),
        );
      },
    );
  }
}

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
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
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
