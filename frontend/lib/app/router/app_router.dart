import 'package:flutter/material.dart';

import '../../features/auth/presentation/pages/login_page.dart';
import '../../features/instructor/presentation/pages/instructor_page.dart';
import '../../features/student/presentation/pages/student_page.dart';

/// Centralized navigation helpers preserving existing MaterialPageRoute flows.
class AppRouter {
  AppRouter._();

  static void replaceWithLogin(BuildContext context, {bool isInstructor = false}) {
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => LoginPage(isInstructor: isInstructor)),
    );
  }

  static void replaceWithHomeForRole(
    BuildContext context, {
    required String token,
    required Map<String, dynamic> user,
  }) {
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => user['role'] == 'instructor'
            ? InstructorPage(token: token, name: user['name'] as String)
            : StudentPage(token: token, user: user),
      ),
    );
  }
}
