// lib/presentation/screens/Teacher/Announcements/add_announcement_screen.dart
import 'package:flutter/material.dart';
import 'package:school_system/presentation/screens/Teacher/Announcements/Widget/add_announcement_header.dart';
import 'package:school_system/presentation/screens/Teacher/Announcements/Widget/announcement_form.dart';


class AddAnnouncementScreen extends StatefulWidget {
  final Map<String, dynamic>? editingAnnouncement;

  const AddAnnouncementScreen({
    super.key,
    this.editingAnnouncement,
  });

  @override
  State<AddAnnouncementScreen> createState() => _AddAnnouncementScreenState();
}

class _AddAnnouncementScreenState extends State<AddAnnouncementScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _dateController = TextEditingController();
  final _timeController = TextEditingController();

  List<String> _selectedClasses = [];
  bool _isAllStudents = false;
  List<String> _attachedFiles = [];
  bool _isSaving = false;

  final List<String> _availableClasses = [
    'Class 10 - Section A',
    'Class 11 - Section B',
    'Class 9 - Section C',
    'Class 12 - Section A',
  ];

  @override
  void initState() {
    super.initState();
    if (widget.editingAnnouncement != null) {
      _populateEditingData();
    }
  }

  void _populateEditingData() {
    final announcement = widget.editingAnnouncement!;
    _titleController.text = announcement['title'] ?? '';
    _descriptionController.text = announcement['description'] ?? '';
    _dateController.text = announcement['date'] ?? '';
    _timeController.text = announcement['time'] ?? '';
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _dateController.dispose();
    _timeController.dispose();
    super.dispose();
  }

  void _onClassSelectionChanged(String className, bool isSelected) {
    setState(() {
      if (isSelected) {
        _selectedClasses.add(className);
      } else {
        _selectedClasses.remove(className);
      }
      _isAllStudents = false;
    });
  }

  void _onAllStudentsChanged(bool isSelected) {
    setState(() {
      _isAllStudents = isSelected;
      if (isSelected) {
        _selectedClasses.clear();
      }
    });
  }

  void _onFileAttached(String fileName) {
    setState(() {
      _attachedFiles.add(fileName);
    });
  }

  void _onFileRemoved(String fileName) {
    setState(() {
      _attachedFiles.remove(fileName);
    });
  }

  Future<void> _selectDate() async {
    final selectedDate = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );

    if (selectedDate != null) {
      setState(() {
        _dateController.text =
        '${selectedDate.day}/${selectedDate.month}/${selectedDate.year}';
      });
    }
  }

  Future<void> _selectTime() async {
    final selectedTime = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.now(),
    );

    if (selectedTime != null) {
      setState(() {
        _timeController.text = selectedTime.format(context);
      });
    }
  }

  Future<void> _saveDraft() async {
    if (_titleController.text
        .trim()
        .isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter a title to save draft'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    setState(() => _isSaving = true);

    // Simulate saving
    await Future.delayed(const Duration(seconds: 1));

    setState(() => _isSaving = false);

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Draft saved successfully'),
          backgroundColor: Colors.green,
        ),
      );
    }
  }

  Future<void> _publishAnnouncement() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    if (_selectedClasses.isEmpty && !_isAllStudents) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select target audience'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    setState(() => _isSaving = true);

    // Simulate publishing
    await Future.delayed(const Duration(seconds: 2));

    setState(() => _isSaving = false);

    if (mounted) {
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Announcement published successfully'),
          backgroundColor: Colors.green,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isEditing = widget.editingAnnouncement != null;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      body: Column(
        children: [
          // Custom Header
          AddAnnouncementHeader(
            title: isEditing ? 'Edit Announcement' : 'New Event/Announcement',
            onBackPressed: () => Navigator.pop(context),
          ),

          // Form Content
          Expanded(
            child: AnnouncementForm(
              formKey: _formKey,
              titleController: _titleController,
              descriptionController: _descriptionController,
              dateController: _dateController,
              timeController: _timeController,
              selectedClasses: _selectedClasses,
              availableClasses: _availableClasses,
              isAllStudents: _isAllStudents,
              attachedFiles: _attachedFiles,
              onClassSelectionChanged: _onClassSelectionChanged,
              onAllStudentsChanged: _onAllStudentsChanged,
              onFileAttached: _onFileAttached,
              onFileRemoved: _onFileRemoved,
              onSelectDate: _selectDate,
              onSelectTime: _selectTime,
              onSaveDraft: _saveDraft,
              onPublish: _publishAnnouncement,
              isSaving: _isSaving,
              isEditing: isEditing,
            ),
          ),
        ],
      ),
    );
  }
}