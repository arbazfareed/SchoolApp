import 'package:flutter/material.dart';
import 'package:school_system/routes/app_routes.dart';
import 'google_docs_export_screen.dart';

class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key});

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  String reportType = "Attendance %";
  String? selectedClass;
  String? selectedSection;
  DateTimeRange? dateRange;

  final List<String> reportTypes = [
    "Attendance %",
    "Student Report", // ✅ Only keep these two
  ];

  final List<String> classes = ["Class 10A", "Class 10B"];
  final List<String> sections = ["Section A", "Section B"];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Reports"),
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Report Types
            const Text("Report Type",
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: reportTypes.map((type) {
                return ChoiceChip(
                  label: Text(type),
                  selected: reportType == type,
                  onSelected: (_) {
                    setState(() => reportType = type);

                    // ✅ Navigate only for these two
                    if (type == "Attendance %") {
                      Navigator.pushNamed(context, AppRoutes.attendanceReport);
                    } else if (type == "Student Report") {
                      Navigator.pushNamed(context, AppRoutes.studentReport);
                    }
                  },
                );
              }).toList(),
            ),
            const SizedBox(height: 24),

            // Parameters
            const Text("Parameters",
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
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
              onChanged: (val) => setState(() => selectedClass = val),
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
                if (picked != null) {
                  setState(() => dateRange = picked);
                }
              },
            ),
            const SizedBox(height: 24),

            // Report Preview
            const Text("Report Preview",
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            Card(
              child: Column(
                children: [
                  Container(
                    height: 180,
                    decoration: const BoxDecoration(
                      image: DecorationImage(
                        image: NetworkImage(
                          "https://lh3.googleusercontent.com/aida-public/AB6AXuA6YSJC-ZINMxGjSxGNMMUctIvqyaAmIrpKXqXSUIFjGVZqCiG8i4MybMvWWgvsPuRhMdcKhpre9iwxRY1bOiLK9u_t6j5-OOoxhLQxIPx1R1SrKACGO8nyuY8jZlq-Gx8e_X5BXMrY1BTJmTHX2H57B9p4BYLTYY8Yh7GEROGjzHM3nlDxEpFTGBeQGMqQXJJkNwQb_184cSTHaB8TUv80uP5jotxMwljYcMlb6Oi0A5904pnMuGfHSAzs4S40Zi1YvY4HOpjFNYP4",
                        ),
                        fit: BoxFit.cover,
                      ),
                    ),
                  ),
                  ListTile(
                    title: Text("$reportType Report"),
                    subtitle: Text(selectedClass ?? "No class selected"),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Card(
              child: ListTile(
                leading: const Icon(Icons.description_outlined),
                title: const Text('Export to Google Docs'),
                subtitle: const Text('Connect your own Google account and create a document'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const GoogleDocsExportScreen()),
                ),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text("$reportType Generated")),
                  );
                },
                child: const Text("Generate"),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: ElevatedButton(
                onPressed: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text("$reportType Downloaded")),
                  );
                },
                child: const Text("Download"),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
