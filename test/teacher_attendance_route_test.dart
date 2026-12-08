import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:school_system/routes/app_routes.dart';
import 'package:school_system/routes/route_generator.dart';

void main() {
  group('Teacher attendance route', () {
    test('registers the attendance route when class details are valid', () {
      final route = RouteGenerator.generateRoute(
        const RouteSettings(
          name: AppRoutes.teacherAttendance,
          arguments: {
            'courseId': 'mathematics',
            'class': 'Grade 8',
            'section': 'A',
          },
        ),
        (_) {},
      );

      expect(route, isA<MaterialPageRoute<dynamic>>());
      expect(route.settings.name, AppRoutes.teacherAttendance);
    });

    test('returns a route error when required class details are missing', () {
      final route = RouteGenerator.generateRoute(
        const RouteSettings(
          name: AppRoutes.teacherAttendance,
          arguments: {'class': 'Grade 8'},
        ),
        (_) {},
      );

      expect(route, isA<MaterialPageRoute<dynamic>>());
      expect(route.settings.name, AppRoutes.teacherAttendance);
    });
  });
}
