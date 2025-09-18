import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:provider/provider.dart';
import 'package:firebase_core/firebase_core.dart';

import 'config/theme.dart';
import 'core/theme_service.dart';
import 'presentation/viewmodels/auth_viewmodel.dart';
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

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // ✅ Single Firebase initialization for all platforms
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  // Load saved theme
  final themeService = ThemeService();
  final savedTheme = await themeService.loadThemeMode();

  runApp(
    MultiProvider(
      providers: [
        // Theme management
        BlocProvider(
          create: (_) => ThemeBloc(
            initialTheme: savedTheme,
            themeService: themeService,
          ),
        ),
        // Authentication management
        ChangeNotifierProvider(
          create: (_) => AuthViewModel(),
        ),
      ],
      child: const SchoolApp(),
    ),
  );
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
