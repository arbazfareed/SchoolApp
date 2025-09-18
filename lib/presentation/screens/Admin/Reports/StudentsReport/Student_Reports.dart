import 'package:flutter/material.dart';

class StudentReportScreen extends StatefulWidget {
  const StudentReportScreen({super.key});

  @override
  State<StudentReportScreen> createState() => _StudentReportScreenState();
}

class _StudentReportScreenState extends State<StudentReportScreen> {
  String? selectedClass;
  String? selectedSection;
  DateTimeRange? dateRange;

  // Roll number / student selection
  String? selectedStudent;
  String? rollNumber;

  // Sample data
  final List<String> classes = ["Class 10A", "Class 10B"];
  final List<String> sections = ["Section A", "Section B"];
  final List<Map<String, String>> students = [
    {"name": "Aarav Sharma", "roll": "101", "class": "Class 10A"},
    {"name": "Diya Patel", "roll": "102", "class": "Class 10A"},
    {"name": "Rohan Mehta", "roll": "201", "class": "Class 10B"},
    {"name": "Priya Singh", "roll": "202", "class": "Class 10B"},
  ];

  // Filter students by selected class
  List<Map<String, String>> get filteredStudents {
    if (selectedClass == null) return [];
    return students.where((s) => s["class"] == selectedClass).toList();
  }

  // Sync student by roll number
  void syncStudentByRoll(String roll) {
    final student = filteredStudents.firstWhere(
          (s) => s["roll"] == roll,
      orElse: () => {},
    );
    setState(() {
      selectedStudent = student.isNotEmpty ? student["name"] : null;
    });
  }

  // Sync roll number by student
  void syncRollByStudent(String name) {
    final student = filteredStudents.firstWhere(
          (s) => s["name"] == name,
      orElse: () => {},
    );
    setState(() {
      rollNumber = student.isNotEmpty ? student["roll"] : null;
    });
  }

  // Generate PDF filename
  String generatePDFName({String? studentName}) {
    if (studentName != null) {
      return "${selectedClass!.replaceAll(' ', '_')}_${studentName.replaceAll(' ', '_')}.pdf";
    } else {
      return "${selectedClass!.replaceAll(' ', '_')}_All_Reports.pdf";
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Student Report"),
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Class & Section
              const Text(
                "Select Class & Section",
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                decoration: const InputDecoration(
                  labelText: "Select Class",
                  border: OutlineInputBorder(),
                ),
                value: selectedClass,
                items: classes
                    .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                    .toList(),
                onChanged: (val) {
                  setState(() {
                    selectedClass = val;
                    selectedStudent = null;
                    rollNumber = null;
                  });
                },
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                decoration: const InputDecoration(
                  labelText: "Select Section",
                  border: OutlineInputBorder(),
                ),
                value: selectedSection,
                items: sections
                    .map((s) => DropdownMenuItem(value: s, child: Text(s)))
                    .toList(),
                onChanged: (val) => setState(() => selectedSection = val),
              ),
              const SizedBox(height: 16),

              // Date Range
              OutlinedButton.icon(
                icon: const Icon(Icons.calendar_today),
                label: Text(
                  dateRange == null
                      ? "Select Date Range"
                      : "${dateRange!.start.toString().split(' ')[0]} - ${dateRange!.end.toString().split(' ')[0]}",
                ),
                onPressed: () async {
                  final picked = await showDateRangePicker(
                    context: context,
                    firstDate: DateTime(2020),
                    lastDate: DateTime(2030),
                  );
                  if (picked != null) setState(() => dateRange = picked);
                },
              ),
              const SizedBox(height: 16),

              // Roll Number Input
              TextFormField(
                decoration: const InputDecoration(
                    labelText: "Roll Number",
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.numbers)),
                keyboardType: TextInputType.number,
                controller: TextEditingController(text: rollNumber),
                onChanged: (val) {
                  rollNumber = val;
                  syncStudentByRoll(val);
                },
              ),
              const SizedBox(height: 16),

              // Student Dropdown
              DropdownButtonFormField<String>(
                decoration: const InputDecoration(
                  labelText: "Select Student",
                  border: OutlineInputBorder(),
                ),
                value: selectedStudent != null && rollNumber != null
                    ? "$selectedStudent ($rollNumber)"
                    : null,
                items: filteredStudents
                    .map((s) => DropdownMenuItem(
                  value: "${s['name']} (${s['roll']})",
                  child: Text("${s['name']} (${s['roll']})"),
                ))
                    .toList(),
                onChanged: (val) {
                  if (val != null) {
                    final split = val.split(' (');
                    final name = split[0];
                    final roll = split[1].replaceAll(')', '');
                    setState(() {
                      selectedStudent = name;
                      rollNumber = roll;
                    });
                  }
                },
              ),
              const SizedBox(height: 24),

              // Buttons
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () {
                        if (selectedStudent != null) {
                          final pdfName =
                          generatePDFName(studentName: selectedStudent);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                                content: Text(
                                    "Generated report for $selectedStudent: $pdfName")),
                          );
                        } else {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                                content: Text("Select a student first")),
                          );
                        }
                      },
                      child: const Text("Generate Report"),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () {
                        if (selectedStudent != null) {
                          final pdfName =
                          generatePDFName(studentName: selectedStudent);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                                content: Text("Downloaded PDF: $pdfName")),
                          );
                        } else {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                                content: Text("Select a student first")),
                          );
                        }
                      },
                      child: const Text("Download PDF"),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // Bulk generate for class
              ElevatedButton.icon(
                onPressed: () {
                  if (selectedClass != null) {
                    final pdfName = generatePDFName();
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                          content: Text(
                              "Downloaded all reports for $selectedClass as $pdfName")),
                    );
                  } else {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text("Select a class first")),
                    );
                  }
                },
                icon: const Icon(Icons.picture_as_pdf),
                label: const Text("Download All Reports (PDF)"),
                style: ElevatedButton.styleFrom(
                    minimumSize: const Size.fromHeight(50)),
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }
}
