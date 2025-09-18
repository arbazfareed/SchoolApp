import 'package:flutter/material.dart';
import 'package:school_system/presentation/widgets/Admin/Common/admin_bottom_nav.dart';
import 'package:school_system/routes/app_routes.dart';

class ManageSectionsScreen extends StatelessWidget {
  const ManageSectionsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Manage Sections'),
        backgroundColor: theme.colorScheme.background,
        elevation: 1,
        leading: IconButton(
          onPressed: () => Navigator.pop(context),
          icon: Icon(Icons.arrow_back_ios_new, color: theme.colorScheme.onBackground),
        ),
      ),
      body: const Center(child: Text('Manage Sections - implement UI here')),
      bottomNavigationBar: const AdminBottomNav(currentRoute: AppRoutes.manageClasses),
    );
  }
}
