import 'package:flutter/material.dart';

class AttendanceReportScreen extends StatefulWidget {
  const AttendanceReportScreen({super.key});

  @override
  State<AttendanceReportScreen> createState() => _AttendanceReportScreenState();
}

class _AttendanceReportScreenState extends State<AttendanceReportScreen> {
  String selectedClass = "Class 10";
  String selectedSection = "Section A";
  String reportType = "Daily";

  final List<String> classes = ["Class 10", "Class 9", "Class 8"];
  final List<String> sections = ["Section A", "Section B"];
  final List<String> timeFilters = ["Daily", "Weekly", "Monthly", "Custom"];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Attendance Report"),
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: Column(
        children: [
          // Dropdowns
          Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<String>(
                    value: selectedClass,
                    items: classes
                        .map((c) =>
                        DropdownMenuItem(value: c, child: Text(c)))
                        .toList(),
                    onChanged: (val) =>
                        setState(() => selectedClass = val ?? selectedClass),
                    decoration: const InputDecoration(
                      labelText: "Class",
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: DropdownButtonFormField<String>(
                    value: selectedSection,
                    items: sections
                        .map((s) =>
                        DropdownMenuItem(value: s, child: Text(s)))
                        .toList(),
                    onChanged: (val) =>
                        setState(() => selectedSection = val ?? selectedSection),
                    decoration: const InputDecoration(
                      labelText: "Section",
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Overall Attendance
          Container(
            padding: const EdgeInsets.symmetric(vertical: 20),
            child: Column(
              children: const [
                Text("Overall Attendance",
                    style: TextStyle(color: Colors.grey)),
                SizedBox(height: 6),
                Text("92%",
                    style: TextStyle(
                        fontSize: 40,
                        fontWeight: FontWeight.bold,
                        color: Colors.green)),
              ],
            ),
          ),

          // Time filters (Daily/Weekly/Monthly/Custom)
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.grey[200],
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: timeFilters.map((type) {
                return ChoiceChip(
                  label: Text(type),
                  selected: reportType == type,
                  onSelected: (_) => setState(() => reportType = type),
                );
              }).toList(),
            ),
          ),

          // Example Report Preview
          Expanded(
            child: ListView(
              children: [
                ListTile(
                  title: const Text("Absent Today"),
                  subtitle: const Text("5 Students"),
                  trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                  onTap: () {},
                ),
                const Divider(),
                ListTile(
                  title: const Text("Weekly Performance"),
                  subtitle: const Text("Oct 16 - Oct 20"),
                  trailing: const Text("95%"),
                  onTap: () {},
                ),
              ],
            ),
          )
        ],
      ),
    );
  }
}
