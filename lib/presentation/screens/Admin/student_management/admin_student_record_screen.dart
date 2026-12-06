// lib/presentation/screens/Admin/student_management/admin_student_record_screen.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:school_system/presentation/viewmodels/student_viewmodel.dart';
import 'package:school_system/presentation/widgets/Admin/Common/admin_bottom_nav.dart';
import 'package:school_system/presentation/widgets/common/error_display.dart';
import 'package:school_system/presentation/widgets/common/shimmer_loader.dart';
import 'package:school_system/routes/app_routes.dart';

class AdminStudentRecordScreen extends StatefulWidget {
  final String? studentId; // For editing existing student

  const AdminStudentRecordScreen({
    super.key,
    this.studentId,
  });

  @override
  State<AdminStudentRecordScreen> createState() => _AdminStudentRecordScreenState();
}

class _AdminStudentRecordScreenState extends State<AdminStudentRecordScreen> {
  late StudentViewModel _viewModel;
  bool _isInitialized = false;
  bool _initializationFailed = false;

  @override
  void initState() {
    super.initState();
    print("🏗️ AdminStudentRecordScreen: Initializing screen");
    _initializeViewModel();
  }

  Future<void> _initializeViewModel() async {
    _viewModel = Provider.of<StudentViewModel>(context, listen: false);

    final studentId = widget.studentId?.trim();
    if (studentId != null && studentId.isNotEmpty) {
      print("📝 AdminStudentRecordScreen: Loading student for editing: $studentId");
      await _viewModel.loadStudentForEditing(studentId);
      if (!mounted) return;
      setState(() {
        _initializationFailed = _viewModel.currentStudent?.uid != studentId;
        _isInitialized = true;
      });
      return;
    }

    print("➕ AdminStudentRecordScreen: Preparing for new student entry");
    _viewModel.clearForm();
    if (!mounted) return;
    setState(() {
      _initializationFailed = false;
      _isInitialized = true;
    });
  }

  Future<void> _retryInitialization() async {
    setState(() {
      _isInitialized = false;
      _initializationFailed = false;
    });
    await _initializeViewModel();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.colorScheme.background,
      appBar: AppBar(
        backgroundColor: theme.colorScheme.surface,
        elevation: 1,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new),
          onPressed: () {
            _viewModel.clearMessages(); // Clear any messages when leaving
            Navigator.pop(context);
          },
        ),
        title: Consumer<StudentViewModel>(
          builder: (context, viewModel, child) {
            return Text(
              viewModel.isEditMode ? 'Edit Student' : 'Add Student',
              style: TextStyle(
                color: theme.colorScheme.onBackground,
                fontWeight: FontWeight.bold,
              ),
            );
          },
        ),
        centerTitle: true,
        actions: [
          Consumer<StudentViewModel>(
            builder: (context, viewModel, child) {
              if (viewModel.isEditMode) {
                return IconButton(
                  icon: const Icon(Icons.add),
                  onPressed: () {
                    _showNewStudentDialog(context);
                  },
                  tooltip: 'Add New Student',
                );
              }
              return const SizedBox(width: 48);
            },
          ),
        ],
      ),
      body: !_isInitialized
          ? _buildLoadingState(theme)
          : _initializationFailed
              ? _buildInitializationFailure(theme)
              : Consumer<StudentViewModel>(
                  builder: (context, viewModel, child) {
                    return _buildContent(context, viewModel, theme);
                  },
                ),
      bottomNavigationBar: const AdminBottomNav(
        currentRoute: AppRoutes.manageStudents,
      ),
    );
  }

  Widget _buildInitializationFailure(ThemeData theme) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.person_search_outlined,
                size: 48, color: theme.colorScheme.error),
            const SizedBox(height: 12),
            const Text(
              'Student record could not be loaded. This screen is still in edit mode; no new student record has been created.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: _retryInitialization,
              icon: const Icon(Icons.refresh),
              label: const Text('Retry loading student'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLoadingState(ThemeData theme) {
    return const Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          CircularProgressIndicator(),
          SizedBox(height: 16),
          Text('Loading student data...'),
        ],
      ),
    );
  }

  Widget _buildContent(BuildContext context, StudentViewModel viewModel,
      ThemeData theme) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          // Success/Error Messages
          if (viewModel.error != null)
            ErrorDisplay(
              error: viewModel.error!,
              onDismiss: () => viewModel.clearMessages(),
            ),

          if (viewModel.successMessage != null)
            Container(
              width: double.infinity,
              margin: const EdgeInsets.only(bottom: 16),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.green.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.green.withOpacity(0.3)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.check_circle, color: Colors.green, size: 20),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      viewModel.successMessage!,
                      style: const TextStyle(color: Colors.green, fontSize: 14),
                    ),
                  ),
                  GestureDetector(
                    onTap: () => viewModel.clearMessages(),
                    child: const Icon(
                        Icons.close, color: Colors.green, size: 18),
                  ),
                ],
              ),
            ),

          // Loading indicator during save
          if (viewModel.isSaving)
            Container(
              margin: const EdgeInsets.only(bottom: 16),
              child: const Row(
                children: [
                  SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                  SizedBox(width: 8),
                  Text('Saving...'),
                ],
              ),
            ),

          // Form Fields
          _buildTextField(
            controller: viewModel.studentNameController,
            label: "Student Name *",
            hint: "Enter student's full name",
            theme: theme,
          ),
          const SizedBox(height: 12),

          _buildTextField(
            controller: viewModel.fatherNameController,
            label: "Father's Name",
            hint: "Enter father's full name",
            theme: theme,
          ),
          const SizedBox(height: 12),

          Row(
            children: [
              Expanded(
                child: _buildTextField(
                  controller: viewModel.rollNumberController,
                  label: "Roll No. *",
                  hint: "e.g. 101",
                  theme: theme,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildTextField(
                  controller: viewModel.dateOfBirthController,
                  label: "Date of Birth",
                  hint: "dd/mm/yyyy",
                  theme: theme,
                  type: TextInputType.datetime,
                  isDate: true,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          if (viewModel.isLoadingClassRegistry)
            const LinearProgressIndicator(),
          if (viewModel.classRegistryError != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(
                viewModel.classRegistryError!,
                style: TextStyle(color: theme.colorScheme.error),
              ),
            ),
          if (!viewModel.isLoadingClassRegistry &&
              viewModel.classRegistryError == null &&
              viewModel.classOptions.isEmpty)
            const Padding(
              padding: EdgeInsets.only(bottom: 8),
              child: Text(
                'No active classes are registered. Add a class and sections in Class & Section Registry before saving a student.',
              ),
            ),
          Row(
            children: [
              Expanded(
                child: _buildDropdown(
                  label: "Class *",
                  value: viewModel.selectedClass,
                  options: viewModel.classOptions,
                  onChanged: viewModel.updateClassSelection,
                  enabled: !viewModel.isLoadingClassRegistry &&
                      viewModel.classRegistryError == null &&
                      viewModel.classOptions.isNotEmpty,
                  theme: theme,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildDropdown(
                  label: "Section *",
                  value: viewModel.selectedSection,
                  options: viewModel.sectionOptions,
                  onChanged: viewModel.updateSectionSelection,
                  enabled: viewModel.selectedClass != null &&
                      viewModel.sectionOptions.isNotEmpty,
                  theme: theme,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          _buildTextArea(
            controller: viewModel.addressController,
            label: "Address",
            hint: "Enter permanent address",
            theme: theme,
          ),
          const SizedBox(height: 12),

          _buildTextField(
            controller: viewModel.phoneController,
            label: "Phone",
            hint: "Enter contact number",
            theme: theme,
            type: TextInputType.phone,
          ),
          const SizedBox(height: 16),

          // Action Buttons
          _buildActionButtons(context, viewModel, theme),
        ],
      ),
    );
  }

  Widget _buildActionButtons(BuildContext context, StudentViewModel viewModel,
      ThemeData theme) {
    return Column(
      children: [
        // Save/Update and Clear buttons
        Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: viewModel.isSaving ? null : () {
                  _showClearConfirmationDialog(context, viewModel);
                },
                style: OutlinedButton.styleFrom(
                  backgroundColor: theme.colorScheme.surface,
                  side: BorderSide(color: theme.dividerColor),
                ),
                child: const Padding(
                  padding: EdgeInsets.symmetric(vertical: 14),
                  child: Text(
                    "Clear Form",
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: ElevatedButton(
                onPressed: (viewModel.isSaving || !viewModel.isFormValid)
                    ? null
                    : () {
                  _handleSaveStudent(context, viewModel);
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.blue[700],
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                child: Text(
                  viewModel.isEditMode ? "Update" : "Save",
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
            ),
          ],
        ),

        if (viewModel.isEditMode) ...[
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: viewModel.isSaving
                  ? null
                  : () => _showLinkStudentAccountDialog(context, viewModel),
              icon: const Icon(Icons.link),
              label: const Text('Link student login account'),
            ),
          ),
        ],

        // Delete button (only in edit mode)
        if (viewModel.isEditMode) ...[
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton(
              onPressed: viewModel.isSaving ? null : () {
                _showDeleteConfirmationDialog(context, viewModel);
              },
              style: OutlinedButton.styleFrom(
                side: BorderSide(color: Colors.red.shade600),
                foregroundColor: Colors.red.shade600,
                backgroundColor: Colors.transparent,
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
              child: const Text(
                "Delete Student Record",
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
          ),
        ],
      ],
    );
  }

  Future<void> _showLinkStudentAccountDialog(
    BuildContext context,
    StudentViewModel viewModel,
  ) async {
    try {
      final accounts = await viewModel.getAvailableStudentAuthAccounts();
      if (!mounted) return;
      if (accounts.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('No unlinked student login accounts were found.')),
        );
        return;
      }
      String? selectedUid;
      await showDialog<void>(
        context: context,
        builder: (dialogContext) => StatefulBuilder(
          builder: (dialogContext, setDialogState) => AlertDialog(
            title: const Text('Link student login'),
            content: DropdownButtonFormField<String>(
              isExpanded: true,
              value: selectedUid,
              decoration: const InputDecoration(labelText: 'Student login account'),
              items: accounts.map((account) {
                final name = account['fullName'] ?? 'Student';
                final email = account['email'] ?? '';
                return DropdownMenuItem<String>(
                  value: account['uid'],
                  child: Text(email.isEmpty ? name : '$name • $email', overflow: TextOverflow.ellipsis),
                );
              }).toList(),
              onChanged: (value) => setDialogState(() => selectedUid = value),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: selectedUid == null
                    ? null
                    : () async {
                        final uid = selectedUid!;
                        Navigator.pop(dialogContext);
                        final linked = await viewModel.linkStudentAuthAccount(uid);
                        if (!mounted || linked) return;
                        final error = viewModel.error;
                        if (error != null) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text(error)),
                          );
                        }
                      },
                child: const Text('Link account'),
              ),
            ],
          ),
        ),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not load student login accounts: $error')),
      );
    }
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required String hint,
    required ThemeData theme,
    TextInputType type = TextInputType.text,
    bool isDate = false,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontWeight: FontWeight.w500,
            color: theme.colorScheme.onBackground,
          ),
        ),
        const SizedBox(height: 4),
        TextField(
          controller: controller,
          keyboardType: type,
          readOnly: isDate,
          decoration: InputDecoration(
            hintText: hint,
            filled: true,
            fillColor: theme.colorScheme.surface,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide.none,
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide(
                  color: theme.dividerColor.withOpacity(0.5)),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide(
                  color: theme.colorScheme.primary, width: 2),
            ),
          ),
          onTap: isDate ? () => _selectDate(context, controller) : null,
        ),
      ],
    );
  }

  Widget _buildTextArea({
    required TextEditingController controller,
    required String label,
    required String hint,
    required ThemeData theme,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontWeight: FontWeight.w500,
            color: theme.colorScheme.onBackground,
          ),
        ),
        const SizedBox(height: 4),
        TextField(
          controller: controller,
          maxLines: 4,
          decoration: InputDecoration(
            hintText: hint,
            filled: true,
            fillColor: theme.colorScheme.surface,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide.none,
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide(
                  color: theme.dividerColor.withOpacity(0.5)),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide(
                  color: theme.colorScheme.primary, width: 2),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildDropdown({
    required String label,
    required String? value,
    required List<String> options,
    required Function(String?) onChanged,
    bool enabled = true,
    required ThemeData theme,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontWeight: FontWeight.w500,
            color: theme.colorScheme.onBackground,
          ),
        ),
        const SizedBox(height: 4),
        DropdownButtonFormField<String>(
          decoration: InputDecoration(
            filled: true,
            fillColor: theme.colorScheme.surface,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide.none,
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide(
                  color: theme.dividerColor.withOpacity(0.5)),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide(
                  color: theme.colorScheme.primary, width: 2),
            ),
          ),
          value: value,
          hint: Text('Select $label'),
          items: options
              .map((option) =>
              DropdownMenuItem(
                value: option,
                child: Text(option),
              ))
              .toList(),
          onChanged: enabled ? onChanged : null,
        ),
      ],
    );
  }

  // Event Handlers
  Future<void> _handleSaveStudent(BuildContext context,
      StudentViewModel viewModel) async {
    print("💾 AdminStudentRecordScreen: Attempting to save student");

    final success = await viewModel.saveStudent();

    if (success && mounted) {
      // Show success and optionally navigate back
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
              viewModel.successMessage ?? 'Student saved successfully'),
          backgroundColor: Colors.green,
        ),
      );

      // If this was a new student, optionally clear form for another entry
      if (!viewModel.isEditMode) {
        _showContinueAddingDialog(context, viewModel);
      }
    }
  }

  Future<void> _selectDate(BuildContext context,
      TextEditingController controller) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(1900),
      lastDate: DateTime.now(),
    );

    if (picked != null) {
      controller.text = "${picked.day.toString().padLeft(2, '0')}/"
          "${picked.month.toString().padLeft(2, '0')}/"
          "${picked.year}";
    }
  }

  void _showDeleteConfirmationDialog(BuildContext context,
      StudentViewModel viewModel) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Delete Student'),
          content: const Text(
            'Are you sure you want to delete this student record? This action cannot be undone.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                Navigator.of(context).pop();
                final success = await viewModel.deleteStudent(
                    widget.studentId!);
                if (success && mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Student deleted successfully'),
                      backgroundColor: Colors.green,
                    ),
                  );
                  Navigator.of(context).pop(); // Go back to previous screen
                }
              },
              style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
              child: const Text(
                  'Delete', style: TextStyle(color: Colors.white)),
            ),
          ],
        );
      },
    );
  }

  void _showClearConfirmationDialog(BuildContext context,
      StudentViewModel viewModel) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Clear Form'),
          content: const Text('Are you sure you want to clear all form data?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.of(context).pop();
                viewModel.clearForm();
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Form cleared')),
                );
              },
              child: const Text('Clear'),
            ),
          ],
        );
      },
    );
  }

  void _showContinueAddingDialog(BuildContext context,
      StudentViewModel viewModel) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Student Added Successfully'),
          content: const Text('Would you like to add another student?'),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
                Navigator.of(context).pop(); // Go back to previous screen
              },
              child: const Text('No, Go Back'),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.of(context).pop();
                viewModel.clearForm(); // Clear for new entry
              },
              child: const Text('Add Another'),
            ),
          ],
        );
      },
    );
  }

  void _showNewStudentDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Add New Student'),
          content: const Text('This will clear the current form. Continue?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.of(context).pop();
                _viewModel.clearForm();
              },
              child: const Text('Continue'),
            ),
          ],
        );
      },
    );
  }
}