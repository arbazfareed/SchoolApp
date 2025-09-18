import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:school_system/presentation/widgets/auth/input_validator.dart';
import 'package:school_system/presentation/widgets/auth/validation_text_field.dart';
import 'package:school_system/presentation/widgets/dashboard/role_selector.dart';
import 'package:school_system/routes/app_routes.dart';

import '../../viewmodels/auth_viewmodel.dart';
import '../../widgets/common/error_display.dart';

class SignupScreen extends StatefulWidget {
  const SignupScreen({super.key});

  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen> {
  final fullNameController = TextEditingController();
  final emailController = TextEditingController();
  final passwordController = TextEditingController();
  final ValueNotifier<String> selectedRole = ValueNotifier("student");

  // Validation states
  ValidationResult emailValidation = ValidationResult.empty();
  ValidationResult passwordValidation = ValidationResult.empty();
  ValidationResult nameValidation = ValidationResult.empty();

  bool get isFormValid =>
      emailValidation.isValid &&
          passwordValidation.isValid &&
          nameValidation.isValid;

  @override
  void dispose() {
    fullNameController.dispose();
    emailController.dispose();
    passwordController.dispose();
    selectedRole.dispose();
    super.dispose();
  }

  Future<void> _onSignUpPressed() async {
    final authVM = context.read<AuthViewModel>();

    final success = await authVM.signUp(
      email: emailController.text,
      password: passwordController.text,
      fullName: fullNameController.text,
      role: selectedRole.value,
    );

    if (success && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Account created successfully! Welcome ${fullNameController.text}',
          ),
          backgroundColor: Colors.green,
        ),
      );

      // Navigate to AuthWrapper to handle role-based routing
      Navigator.pushReplacementNamed(context, AppRoutes.authWrapper);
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
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 32),
          child: Consumer<AuthViewModel>(
            builder: (context, authVM, child) {
              return Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  // Header
                  Icon(
                    Icons.school,
                    size: 80,
                    color: theme.primaryColor,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Create Account',
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: isDark ? Colors.white : Colors.black87,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Join our school community!',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: isDark ? Colors.grey[400] : Colors.grey[600],
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Show error if any
                  if (authVM.error != null)
                    ErrorDisplay(
                      error: authVM.error!,
                      onDismiss: authVM.clearError,
                    ),

                  // Full Name
                  ValidationTextField(
                    controller: fullNameController,
                    hintText: 'Full Name',
                    icon: Icons.person,
                    validationType: ValidationType.fullName,
                    onValidationChanged: (result) {
                      setState(() {
                        nameValidation = result;
                      });
                    },
                  ),
                  const SizedBox(height: 16),

                  // Email
                  ValidationTextField(
                    controller: emailController,
                    hintText: 'Email',
                    icon: Icons.mail,
                    validationType: ValidationType.email,
                    onValidationChanged: (result) {
                      setState(() {
                        emailValidation = result;
                      });
                    },
                  ),
                  const SizedBox(height: 16),

                  // Password
                  ValidationTextField(
                    controller: passwordController,
                    hintText: 'Password',
                    icon: Icons.lock,
                    isPassword: true,
                    validationType: ValidationType.password,
                    onValidationChanged: (result) {
                      setState(() {
                        passwordValidation = result;
                      });
                    },
                  ),
                  const SizedBox(height: 20),

                  // Role selector (Student and Teacher only)
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      'Select your role:',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: isDark ? Colors.white : Colors.black87,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),

                  // Updated RoleSelector with only Student and Teacher
                  RoleSelector(
                    selectedRole: selectedRole,
                    roles: const ["Student", "Teacher"], // Removed Admin
                  ),
                  const SizedBox(height: 24),

                  // Sign Up button
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: (authVM.isLoading || !isFormValid)
                          ? null
                          : _onSignUpPressed,
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        backgroundColor: theme.primaryColor,
                        foregroundColor: Colors.white,
                        disabledBackgroundColor:
                        isDark ? Colors.grey[700] : Colors.grey[300],
                        disabledForegroundColor:
                        isDark ? Colors.grey[500] : Colors.grey[600],
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        elevation: isFormValid ? 2 : 0,
                      ),
                      child: authVM.isLoading
                          ? const SizedBox(
                        height: 18,
                        width: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                          : const Text(
                        'Sign Up',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),

                  // Already have account?
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        'Already have an account?',
                        style: TextStyle(
                          color:
                          isDark ? Colors.grey[400] : Colors.grey[700],
                        ),
                      ),
                      TextButton(
                        onPressed: authVM.isLoading
                            ? null
                            : () => Navigator.pushReplacementNamed(
                          context,
                          AppRoutes.login,
                        ),
                        child: Text(
                          'Log In',
                          style: TextStyle(
                            color: theme.primaryColor,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),

                  // Admin access note
                  const SizedBox(height: 20),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.blue.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: Colors.blue.withOpacity(0.3),
                      ),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.info_outline,
                          color: Colors.blue,
                          size: 16,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Admin access? Please use the login screen with admin credentials.',
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.blue[700],
                            ),
                          ),
                        ),
                      ],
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