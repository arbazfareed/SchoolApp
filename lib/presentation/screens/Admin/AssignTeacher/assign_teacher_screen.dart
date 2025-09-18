import 'package:flutter/material.dart';
import 'package:school_system/routes/app_routes.dart';
import 'package:school_system/presentation/widgets/Admin/Common/admin_bottom_nav.dart';

class AssignTeacherScreen extends StatefulWidget {
  const AssignTeacherScreen({super.key});

  @override
  State<AssignTeacherScreen> createState() => _AssignTeacherScreenState();
}

class _AssignTeacherScreenState extends State<AssignTeacherScreen> {
  String? selectedTeacher;
  String? selectedClass;
  String selectedSection = 'C'; // default

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.colorScheme.background,
      appBar: AppBar(
        backgroundColor: theme.colorScheme.background,
        elevation: 1,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, color: Colors.black87),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Assign Teacher',
          style: TextStyle(fontWeight: FontWeight.bold, color: Colors.black87),
        ),
        centerTitle: true,
        actions: const [SizedBox(width: 48)],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            _buildDropdown(
              label: 'Teacher',
              hint: 'Select a teacher',
              options: ['Mr. John Doe', 'Mrs. Jane Smith', 'Ms. Emily White'],
              value: selectedTeacher,
              onChanged: (val) => setState(() => selectedTeacher = val),
            ),
            const SizedBox(height: 12),
            _buildDropdown(
              label: 'Class',
              hint: 'Select a class',
              options: ['Class 10', 'Class 9', 'Class 8'],
              value: selectedClass,
              onChanged: (val) => setState(() => selectedClass = val),
            ),
            const SizedBox(height: 12),
            _buildSections(),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF1172D4),
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8)),
                ),
                onPressed: () {
                  if (selectedTeacher != null && selectedClass != null) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          'Assigned $selectedTeacher to $selectedClass Section $selectedSection',
                        ),
                      ),
                    );
                  }
                },
                child: const Text(
                  'Save Assignment',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: const AdminBottomNav(
        currentRoute: AppRoutes.assignTeacher, // ✅ highlight correct tab
      ),
    );
  }

  Widget _buildDropdown({
    required String label,
    required String hint,
    required List<String> options,
    String? value,
    required ValueChanged<String?> onChanged,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 14)),
        const SizedBox(height: 4),
        DropdownButtonFormField<String>(
          value: value,
          decoration: InputDecoration(
            filled: true,
            fillColor: Colors.white,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
            contentPadding:
            const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
          ),
          hint: Text(hint),
          items: options
              .map((e) => DropdownMenuItem(
            value: e,
            child: Text(e),
          ))
              .toList(),
          onChanged: onChanged,
        ),
      ],
    );
  }

  Widget _buildSections() {
    final sections = ['A', 'B', 'C', 'D'];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Sections',
            style: TextStyle(fontWeight: FontWeight.w500, fontSize: 14)),
        const SizedBox(height: 6),
        Wrap(
          spacing: 8,
          children: sections.map((sec) {
            final isSelected = sec == selectedSection;
            return ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: isSelected ? Colors.blue[50] : Colors.white,
                foregroundColor: isSelected ? Colors.blue : Colors.black87,
                side: BorderSide(
                    color: isSelected ? Colors.blue : Colors.grey.shade400),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(24)),
                padding:
                const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                elevation: 0,
              ),
              onPressed: () => setState(() => selectedSection = sec),
              child: Text(
                'Section $sec',
                style: TextStyle(
                    fontWeight:
                    isSelected ? FontWeight.w600 : FontWeight.w500),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }
}
