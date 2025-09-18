// lib/presentation/screens/Student/Profile/Widget/resources_grid_widget.dart
import 'package:flutter/material.dart';
import 'resource_card_widget.dart';

class ResourcesGridWidget extends StatelessWidget {
  final String title;
  final List<Map<String, dynamic>>? customResources;

  const ResourcesGridWidget({
    super.key,
    this.title = 'My Resources',
    this.customResources,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    final resources = customResources ?? [
      {
        'title': 'My Notes',
        'count': '12 items',
        'icon': Icons.description_outlined,
        'color': Colors.blue,
      },
      {
        'title': 'Assigned Books',
        'count': '3 items',
        'icon': Icons.menu_book_outlined,
        'color': Colors.green,
      },
      {
        'title': 'Study Materials',
        'count': '5 items',
        'icon': Icons.picture_as_pdf_outlined,
        'color': Colors.red,
      },
      {
        'title': 'Syllabus',
        'count': '2 items',
        'icon': Icons.summarize_outlined,
        'color': Colors.purple,
      },
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: colorScheme.onBackground,
          ),
        ),
        const SizedBox(height: 16),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            childAspectRatio: 1,
          ),
          itemCount: resources.length,
          itemBuilder: (context, index) {
            final resource = resources[index];
            return ResourceCardWidget(
              title: resource['title'] as String,
              count: resource['count'] as String,
              icon: resource['icon'] as IconData,
              color: resource['color'] as Color,
              onTap: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Opening ${resource['title']}')),
                );
              },
            );
          },
        ),
      ],
    );
  }
}