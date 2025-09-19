// lib/presentation/screens/Teacher/Announcements/Widget/announcement_form.dart
import 'package:flutter/material.dart';

class AnnouncementForm extends StatelessWidget {
  final GlobalKey<FormState> formKey;
  final TextEditingController titleController;
  final TextEditingController descriptionController;
  final TextEditingController dateController;
  final TextEditingController timeController;
  final List<String> selectedClasses;
  final List<String> availableClasses;
  final bool isAllStudents;
  final List<String> attachedFiles;
  final Function(String, bool) onClassSelectionChanged;
  final Function(bool) onAllStudentsChanged;
  final Function(String) onFileAttached;
  final Function(String) onFileRemoved;
  final VoidCallback onSelectDate;
  final VoidCallback onSelectTime;
  final VoidCallback onSaveDraft;
  final VoidCallback onPublish;
  final bool isSaving;
  final bool isEditing;

  const AnnouncementForm({
    super.key,
    required this.formKey,
    required this.titleController,
    required this.descriptionController,
    required this.dateController,
    required this.timeController,
    required this.selectedClasses,
    required this.availableClasses,
    required this.isAllStudents,
    required this.attachedFiles,
    required this.onClassSelectionChanged,
    required this.onAllStudentsChanged,
    required this.onFileAttached,
    required this.onFileRemoved,
    required this.onSelectDate,
    required this.onSelectTime,
    required this.onSaveDraft,
    required this.onPublish,
    required this.isSaving,
    required this.isEditing,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Form(
      key: formKey,
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Title Field
            _buildTextFormField(
              label: 'Title',
              controller: titleController,
              placeholder: 'Event/Announcement Title',
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Please enter a title';
                }
                return null;
              },
              theme: theme,
            ),

            const SizedBox(height: 24),

            // Description Field
            _buildTextFormField(
              label: 'Description',
              controller: descriptionController,
              placeholder: 'Describe the event or announcement in detail',
              maxLines: 4,
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Please enter a description';
                }
                return null;
              },
              theme: theme,
            ),

            const SizedBox(height: 24),

            // Date and Time Row
            Row(
              children: [
                Expanded(
                  child: _buildDateTimeField(
                    label: 'Date',
                    controller: dateController,
                    onTap: onSelectDate,
                    icon: Icons.calendar_today,
                    theme: theme,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: _buildDateTimeField(
                    label: 'Time',
                    controller: timeController,
                    onTap: onSelectTime,
                    icon: Icons.access_time,
                    theme: theme,
                    isRequired: false,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 24),

            // Target Audience Section
            _buildTargetAudienceSection(theme),

            const SizedBox(height: 24),

            // File Attachment Section
            _buildFileAttachmentSection(theme),

            const SizedBox(height: 32),

            // Action Buttons
            _buildActionButtons(theme),

            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _buildTextFormField({
    required String label,
    required TextEditingController controller,
    required String placeholder,
    required ThemeData theme,
    int maxLines = 1,
    String? Function(String?)? validator,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: theme.textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.w600,
            color: theme.textTheme.titleSmall?.color,
          ),
        ),
        const SizedBox(height: 8),
        TextFormField(
          controller: controller,
          maxLines: maxLines,
          validator: validator,
          style: TextStyle(
            color: theme.textTheme.bodyMedium?.color,
          ),
          decoration: InputDecoration(
            hintText: placeholder,
            hintStyle: TextStyle(
              color: theme.textTheme.bodyMedium?.color?.withOpacity(0.5),
            ),
            filled: true,
            fillColor: theme.cardColor,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: theme.dividerColor),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: theme.dividerColor),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: theme.primaryColor),
            ),
            errorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Colors.red),
            ),
            contentPadding: const EdgeInsets.all(16),
          ),
        ),
      ],
    );
  }

  Widget _buildDateTimeField({
    required String label,
    required TextEditingController controller,
    required VoidCallback onTap,
    required IconData icon,
    required ThemeData theme,
    bool isRequired = true,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: theme.textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.w600,
            color: theme.textTheme.titleSmall?.color,
          ),
        ),
        const SizedBox(height: 8),
        TextFormField(
          controller: controller,
          readOnly: true,
          onTap: onTap,
          validator: isRequired
              ? (value) {
            if (value == null || value.trim().isEmpty) {
              return 'Required';
            }
            return null;
          }
              : null,
          style: TextStyle(
            color: theme.textTheme.bodyMedium?.color,
          ),
          decoration: InputDecoration(
            suffixIcon: Icon(
              icon,
              color: theme.textTheme.bodyMedium?.color?.withOpacity(0.5),
            ),
            filled: true,
            fillColor: theme.cardColor,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: theme.dividerColor),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: theme.dividerColor),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: theme.primaryColor),
            ),
            errorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Colors.red),
            ),
            contentPadding: const EdgeInsets.all(16),
          ),
        ),
      ],
    );
  }

  Widget _buildTargetAudienceSection(ThemeData theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Target Audience',
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w600,
            color: theme.textTheme.titleMedium?.color,
          ),
        ),
        const SizedBox(height: 12),

        // All Students Option
        Container(
          decoration: BoxDecoration(
            color: theme.cardColor,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: theme.dividerColor),
          ),
          child: CheckboxListTile(
            title: Text(
              'All Students',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.textTheme.bodyMedium?.color,
              ),
            ),
            value: isAllStudents,
            onChanged: (value) => onAllStudentsChanged(value ?? false),
            activeColor: theme.primaryColor,
            controlAffinity: ListTileControlAffinity.trailing,
            contentPadding: const EdgeInsets.symmetric(horizontal: 16),
          ),
        ),

        const SizedBox(height: 12),

        // Individual Classes
        Text(
          'Or select specific classes:',
          style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.textTheme.bodyMedium?.color?.withOpacity(0.7),
          ),
        ),
        const SizedBox(height: 8),

        ...availableClasses.map((className) => Container(
          margin: const EdgeInsets.only(bottom: 8),
          decoration: BoxDecoration(
            color: theme.cardColor,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: theme.dividerColor),
          ),
          child: CheckboxListTile(
            title: Text(
              className,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.textTheme.bodyMedium?.color,
              ),
            ),
            value: selectedClasses.contains(className) && !isAllStudents,
            onChanged: isAllStudents
                ? null
                : (value) => onClassSelectionChanged(className, value ?? false),
            activeColor: theme.primaryColor,
            controlAffinity: ListTileControlAffinity.trailing,
            contentPadding: const EdgeInsets.symmetric(horizontal: 16),
          ),
        )).toList(),
      ],
    );
  }

  Widget _buildFileAttachmentSection(ThemeData theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: theme.cardColor,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: theme.dividerColor),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  'Attach Files',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: theme.textTheme.titleSmall?.color,
                  ),
                ),
              ),
              GestureDetector(
                onTap: () {
                  // Simulate file picker
                  onFileAttached('sample_document.pdf');
                },
                child: Icon(
                  Icons.attach_file,
                  color: theme.textTheme.bodyMedium?.color?.withOpacity(0.5),
                ),
              ),
            ],
          ),
        ),

        // Show attached files
        if (attachedFiles.isNotEmpty) ...[
          const SizedBox(height: 12),
          ...attachedFiles.map((file) => Container(
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: theme.primaryColor.withOpacity(0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.attachment,
                  size: 16,
                  color: theme.primaryColor,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    file,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.primaryColor,
                    ),
                  ),
                ),
                GestureDetector(
                  onTap: () => onFileRemoved(file),
                  child: Icon(
                    Icons.close,
                    size: 16,
                    color: theme.primaryColor,
                  ),
                ),
              ],
            ),
          )).toList(),
        ],
      ],
    );
  }

  Widget _buildActionButtons(ThemeData theme) {
    return Row(
      children: [
        Expanded(
          child: OutlinedButton(
            onPressed: isSaving ? null : onSaveDraft,
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 16),
              side: BorderSide(color: theme.primaryColor.withOpacity(0.3)),
              backgroundColor: theme.primaryColor.withOpacity(0.1),
            ),
            child: isSaving
                ? SizedBox(
              height: 20,
              width: 20,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                valueColor: AlwaysStoppedAnimation<Color>(theme.primaryColor),
              ),
            )
                : Text(
              'Save Draft',
              style: TextStyle(
                color: theme.primaryColor,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: ElevatedButton(
            onPressed: isSaving ? null : onPublish,
            style: ElevatedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 16),
              backgroundColor: theme.primaryColor,
              foregroundColor: Colors.white,
            ),
            child: isSaving
                ? const SizedBox(
              height: 20,
              width: 20,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
              ),
            )
                : Text(
              isEditing ? 'Update' : 'Publish',
              style: const TextStyle(
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ),
      ],
    );
  }
}