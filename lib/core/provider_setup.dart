// lib/core/provider_setup.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:school_system/presentation/viewmodels/auth_viewmodel.dart';
import 'package:school_system/presentation/viewmodels/student_viewmodel.dart';

/// Provider setup for dependency injection
/// Centralizes all ViewModels for better organization and performance
class ProviderSetup {

  /// Get all providers for the app
  static List<ChangeNotifierProvider> getProviders() {
    print("🔧 ProviderSetup: Setting up providers");

    return [
      // Authentication ViewModel
      ChangeNotifierProvider<AuthViewModel>(
        create: (context) {
          print("📱 ProviderSetup: Creating AuthViewModel");
          return AuthViewModel();
        },
      ),

      // Student ViewModel
      ChangeNotifierProvider<StudentViewModel>(
        create: (context) {
          print("👥 ProviderSetup: Creating StudentViewModel");
          return StudentViewModel();
        },
      ),
    ];
  }

  /// Get all providers with lazy loading (for better performance)
  static List<ChangeNotifierProvider> getLazyProviders() {
    print("🔧 ProviderSetup: Setting up lazy providers");

    return [
      // Authentication ViewModel (lazy loading)
      ChangeNotifierProvider<AuthViewModel>(
        lazy: true,
        create: (context) {
          print("📱 ProviderSetup: Lazy creating AuthViewModel");
          return AuthViewModel();
        },
      ),

      // Student ViewModel (lazy loading)
      ChangeNotifierProvider<StudentViewModel>(
        lazy: true,
        create: (context) {
          print("👥 ProviderSetup: Lazy creating StudentViewModel");
          return StudentViewModel();
        },
      ),
    ];
  }

  /// Setup providers in main.dart
  static Widget setupProviders(Widget child) {
    print("🚀 ProviderSetup: Wrapping app with providers");

    return MultiProvider(
      providers: getProviders(),
      child: child,
    );
  }
}