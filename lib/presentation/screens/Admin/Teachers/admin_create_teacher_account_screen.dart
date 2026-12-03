import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter/material.dart';
import 'package:school_system/presentation/widgets/Admin/Common/admin_bottom_nav.dart';
import 'package:school_system/routes/app_routes.dart';

/// Creates teacher accounts through an admin-authorized callable function.
/// Firebase Authentication credentials are never created by the client.
class AdminCreateTeacherAccountScreen extends StatefulWidget {
  const AdminCreateTeacherAccountScreen({super.key});

  @override
  State<AdminCreateTeacherAccountScreen> createState() =>
      _AdminCreateTeacherAccountScreenState();
}

class _AdminCreateTeacherAccountScreenState
    extends State<AdminCreateTeacherAccountScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _temporaryPassword = TextEditingController();
  final _phone = TextEditingController();
  final _subject = TextEditingController();
  final _department = TextEditingController();
  final _qualification = TextEditingController();
  final _experience = TextEditingController();
  final _address = TextEditingController();
  bool _submitting = false;
  bool _obscurePassword = true;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _temporaryPassword.dispose();
    _phone.dispose();
    _subject.dispose();
    _department.dispose();
    _qualification.dispose();
    _experience.dispose();
    _address.dispose();
    super.dispose();
  }

  Future<void> _createTeacher() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _submitting = true);
    try {
      final callable = FirebaseFunctions.instanceFor(region: 'us-central1')
          .httpsCallable('createTeacherAccount');
      await callable.call({
        'fullName': _name.text.trim(),
        'email': _email.text.trim(),
        'temporaryPassword': _temporaryPassword.text,
        'phone': _phone.text.trim(),
        'subject': _subject.text.trim(),
        'department': _department.text.trim(),
        'qualification': _qualification.text.trim(),
        'experience': _experience.text.trim(),
        'address': _address.text.trim(),
      });
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Teacher account created successfully.')),
      );
      Navigator.pop(context);
    } on FirebaseFunctionsException catch (error) {
      if (!mounted) return;
      final message = error.message?.trim().isNotEmpty == true
          ? error.message!
          : 'Unable to create teacher account (${error.code}).';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message), backgroundColor: Theme.of(context).colorScheme.error),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Unable to create teacher account. Check your connection and try again.'),
          backgroundColor: Theme.of(context).colorScheme.error,
        ),
      );
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  String? _requiredText(String? value, String label, {int max = 50}) {
    final text = value?.trim() ?? '';
    if (text.length < 2) return 'Enter the teacher $label.';
    if (text.length > max) return '$label must be $max characters or fewer.';
    return null;
  }

  String? _optionalText(String? value, String label, int max) {
    if ((value?.trim().length ?? 0) > max) return '$label must be $max characters or fewer.';
    return null;
  }

  Widget _field(
    TextEditingController controller,
    String label, {
    TextInputType keyboardType = TextInputType.text,
    String? Function(String?)? validator,
    int maxLines = 1,
    Widget? suffixIcon,
    bool obscureText = false,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: TextFormField(
        controller: controller,
        keyboardType: keyboardType,
        maxLines: obscureText ? 1 : maxLines,
        obscureText: obscureText,
        validator: validator,
        enabled: !_submitting,
        decoration: InputDecoration(
          labelText: label,
          border: const OutlineInputBorder(),
          suffixIcon: suffixIcon,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Create Teacher Account'), centerTitle: true),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(
              'Account information',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 14),
            _field(_name, 'Full name', validator: (value) => _requiredText(value, 'name')),
            _field(
              _email,
              'Email address',
              keyboardType: TextInputType.emailAddress,
              validator: (value) {
                final email = value?.trim() ?? '';
                if (!RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(email)) {
                  return 'Enter a valid email address.';
                }
                if (email.length > 254) return 'Email address is too long.';
                return null;
              },
            ),
            _field(
              _temporaryPassword,
              'Temporary password (minimum 8 characters)',
              obscureText: _obscurePassword,
              validator: (value) {
                final length = value?.length ?? 0;
                if (length < 8 || length > 128) {
                  return 'Use a password between 8 and 128 characters.';
                }
                return null;
              },
              suffixIcon: IconButton(
                tooltip: _obscurePassword ? 'Show password' : 'Hide password',
                onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                icon: Icon(_obscurePassword ? Icons.visibility : Icons.visibility_off),
              ),
            ),
            const SizedBox(height: 8),
            Text('Professional and contact details (optional)',
                style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 14),
            _field(_phone, 'Phone', keyboardType: TextInputType.phone,
                validator: (value) => _optionalText(value, 'Phone', 40)),
            _field(_subject, 'Subject',
                validator: (value) => _optionalText(value, 'Subject', 100)),
            _field(_department, 'Department',
                validator: (value) => _optionalText(value, 'Department', 100)),
            _field(_qualification, 'Qualification',
                validator: (value) => _optionalText(value, 'Qualification', 150)),
            _field(_experience, 'Experience',
                validator: (value) => _optionalText(value, 'Experience', 100)),
            _field(_address, 'Address', maxLines: 2,
                validator: (value) => _optionalText(value, 'Address', 300)),
            const SizedBox(height: 8),
            Text(
              'The account is created with the Teacher role. Public sign-up cannot create teacher or admin accounts.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 18),
            SizedBox(
              height: 50,
              child: ElevatedButton.icon(
                onPressed: _submitting ? null : _createTeacher,
                icon: _submitting
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.person_add_alt_1),
                label: Text(_submitting ? 'Creating account...' : 'Create Teacher Account'),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: const AdminBottomNav(currentRoute: AppRoutes.manageTeachers),
    );
  }
}
