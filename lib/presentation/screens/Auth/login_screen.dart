import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:school_system/presentation/widgets/common/custom_text_field.dart';
import 'package:school_system/routes/app_routes.dart';
import '../../viewmodels/auth_viewmodel.dart';
import '../../widgets/common/error_display.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final emailController = TextEditingController();
  final passwordController = TextEditingController();

  @override
  void dispose() {
    emailController.dispose();
    passwordController.dispose();
    super.dispose();
  }

  Future<void> _onLoginPressed() async {
    final authVM = context.read<AuthViewModel>();

    // Check if this is an admin login attempt
    final email = emailController.text.trim();
    final password = passwordController.text;

    print("=== Login Attempt ===");
    print("Email: '$email'");
    print("Is admin email: ${email.toLowerCase() == 'admin@schoolapp.com'}");
    print("===================");

    final success = await authVM.signIn(
      email: email,
      password: password,
    );

    if (success && mounted) {
      print("Login successful, navigating to AuthWrapper");

      // Show success message
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Welcome back, ${authVM.userData?.fullName ?? 'User'}!'),
          backgroundColor: Colors.green,
          duration: const Duration(seconds: 2),
        ),
      );

      // Navigate to AuthWrapper which will handle role-based routing
      Navigator.pushNamedAndRemoveUntil(
        context,
        AppRoutes.authWrapper,
            (route) => false, // Clear all previous routes
      );
    } else {
      print("Login failed: ${authVM.error}");

      // Show error message if not already shown by error display
      if (mounted && authVM.error != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(authVM.error!),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 3),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Consumer<AuthViewModel>(
            builder: (context, authVM, child) {
              return Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.school,
                    size: 80,
                    color: theme.primaryColor,
                  ),

                  const SizedBox(height: 16),
                  Text(
                    "Welcome Back",
                    style: theme.textTheme.headlineMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: isDark ? Colors.white : Colors.black87,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    "Sign in to access your dashboard.",
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: isDark ? Colors.grey[400] : Colors.grey[600],
                    ),
                  ),
                  const SizedBox(height: 32),

                  // Show error if any
                  if (authVM.error != null)
                    ErrorDisplay(
                      error: authVM.error!,
                      onDismiss: authVM.clearError,
                    ),

                  // Email
                  CustomTextField(
                    controller: emailController,
                    hintText: "Email",
                    icon: Icons.mail,
                  ),
                  const SizedBox(height: 16),

                  // Password
                  CustomTextField(
                    controller: passwordController,
                    hintText: "Password",
                    icon: Icons.lock,
                    isPassword: true,
                  ),
                  const SizedBox(height: 32),

                  // Login button
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: authVM.isLoading ? null : _onLoginPressed,
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        backgroundColor: theme.primaryColor,
                        foregroundColor: Colors.white,
                        disabledBackgroundColor:
                        isDark ? Colors.grey[700] : Colors.grey[300],
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        elevation: 2,
                      ),
                      child: authVM.isLoading
                          ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                          : const Text(
                        "Login",
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Sign up
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton(
                      onPressed: authVM.isLoading
                          ? null
                          : () => Navigator.pushReplacementNamed(
                        context,
                        AppRoutes.signup,
                      ),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        side: BorderSide(color: theme.primaryColor),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: Text(
                        "Create New Account",
                        style: TextStyle(
                          color: theme.primaryColor,
                          fontWeight: FontWeight.w600,
                          fontSize: 16,
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 24),
                  const SizedBox(height: 20),
                  Text(
                    "By continuing, you agree to our Terms of Service & Privacy Policy.",
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: isDark ? Colors.grey[500] : Colors.grey[600],
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}