import 'package:flutter/material.dart';
import 'package:school_system/presentation/widgets/Admin/Common/admin_bottom_nav.dart';
import 'package:school_system/routes/app_routes.dart';

class AdminStudentRecordScreen extends StatelessWidget {
  const AdminStudentRecordScreen({super.key});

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
          onPressed: () => Navigator.pop(context), // ✅ go back properly
        ),
        title: Text(
          'Student Record',
          style: TextStyle(
            color: theme.colorScheme.onBackground,
            fontWeight: FontWeight.bold,
          ),
        ),
        centerTitle: true,
        actions: [const SizedBox(width: 48)], // placeholder
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            _buildTextField(
                label: "Student Name",
                hint: "Enter student's full name",
                theme: theme),
            const SizedBox(height: 12),
            _buildTextField(
                label: "Father's Name",
                hint: "Enter father's full name",
                theme: theme),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                    child: _buildTextField(
                        label: "Roll No.", hint: "e.g. 101", theme: theme)),
                const SizedBox(width: 12),
                Expanded(
                    child: _buildTextField(
                        label: "Date of Birth",
                        hint: "dd/mm/yyyy",
                        theme: theme,
                        type: TextInputType.datetime,
                        isDate: true)),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _buildDropdown(
                    label: "Class",
                    options: ["Grade 1", "Grade 2", "Grade 3", "Add New Class..."],
                    theme: theme,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildDropdown(
                    label: "Section",
                    options: ["A", "B", "C", "Add New Section..."],
                    theme: theme,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            _buildTextArea(
                label: "Address",
                hint: "Enter permanent address",
                theme: theme),
            const SizedBox(height: 12),
            _buildTextField(
                label: "Phone",
                hint: "Enter contact number",
                theme: theme,
                type: TextInputType.phone),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () {},
                    style: OutlinedButton.styleFrom(
                        backgroundColor: theme.colorScheme.surface,
                        side: BorderSide(color: theme.dividerColor)),
                    child: const Padding(
                      padding: EdgeInsets.symmetric(vertical: 14),
                      child: Text(
                        "Edit",
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () {},
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.blue[700],
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    child: const Text(
                      "Save",
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            OutlinedButton(
              onPressed: () {},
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
          ],
        ),
      ),

      // ✅ Use common bottom nav
      bottomNavigationBar: const AdminBottomNav(
        currentRoute: AppRoutes.manageStudents,
      ),
    );
  }

  Widget _buildTextField({
    required String label,
    required String hint,
    required ThemeData theme,
    TextInputType type = TextInputType.text,
    bool isDate = false,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: TextStyle(
                fontWeight: FontWeight.w500, color: theme.colorScheme.onBackground)),
        const SizedBox(height: 4),
        TextField(
          keyboardType: type,
          readOnly: isDate,
          decoration: InputDecoration(
            hintText: hint,
            filled: true,
            fillColor: theme.colorScheme.surface,
            border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: BorderSide.none),
          ),
        ),
      ],
    );
  }

  Widget _buildTextArea({
    required String label,
    required String hint,
    required ThemeData theme,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: TextStyle(
                fontWeight: FontWeight.w500, color: theme.colorScheme.onBackground)),
        const SizedBox(height: 4),
        TextField(
          maxLines: 4,
          decoration: InputDecoration(
            hintText: hint,
            filled: true,
            fillColor: theme.colorScheme.surface,
            border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: BorderSide.none),
          ),
        ),
      ],
    );
  }

  Widget _buildDropdown({
    required String label,
    required List<String> options,
    required ThemeData theme,
  }) {
    String? selected;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: TextStyle(
                fontWeight: FontWeight.w500, color: theme.colorScheme.onBackground)),
        const SizedBox(height: 4),
        DropdownButtonFormField<String>(
          decoration: InputDecoration(
            filled: true,
            fillColor: theme.colorScheme.surface,
            border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: BorderSide.none),
          ),
          value: selected,
          hint: Text('Select $label'),
          items: options
              .map((e) => DropdownMenuItem(
            value: e,
            child: Text(e),
          ))
              .toList(),
          onChanged: (val) {},
        ),
      ],
    );
  }
}
