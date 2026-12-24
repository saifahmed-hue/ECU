import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';

/// Displays prerequisite unlock paths for courses in the current semester.
class CourseProgressionSection extends StatelessWidget {
  final List<dynamic> courses;

  const CourseProgressionSection({super.key, required this.courses});

  @override
  Widget build(BuildContext context) {
    final typedCourses = courses.cast<Map>();
    final paths = <Map<String, Map>>[];
    for (final course in typedCourses) {
      final unlocks = (course['unlocks'] as List? ?? []).cast<Map>();
      if (unlocks.isEmpty) {
        paths.add({
          'from': course,
          'to': {'code': '—', 'name': 'No next course in demo data'},
        });
      } else {
        for (final unlockedCourse in unlocks) {
          paths.add({'from': course, 'to': unlockedCourse});
        }
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Course progression',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 4),
        Text(
          'Each row shows what a course opens after it is passed. Demo prerequisites only.',
          style: TextStyle(
            color: Theme.of(context).brightness == Brightness.dark
                ? AppColors.darkTextMuted
                : Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.68),
          ),
        ),
        const SizedBox(height: 10),
        if (paths.isEmpty)
          const Text('No linked next courses in this semester’s demo data.')
        else
          ...paths.map((path) {
            final source = path['from']!;
            final target = path['to']!;
            return Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: Padding(
                padding: const EdgeInsets.all(10),
                child: Row(
                  children: [
                    Expanded(child: _CoursePathNode(course: source)),
                    const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 10),
                      child: Icon(
                        Icons.arrow_forward_rounded,
                        color: AppColors.primaryAccent,
                      ),
                    ),
                    Expanded(
                      child: _CoursePathNode(course: target, isUnlocked: true),
                    ),
                  ],
                ),
              ),
            );
          }),
      ],
    );
  }
}

class _CoursePathNode extends StatelessWidget {
  final Map course;
  final bool isUnlocked;

  const _CoursePathNode({required this.course, this.isUnlocked = false});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: isUnlocked
            ? AppColors.softGreenBackground
            : AppColors.softRedBackground,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isUnlocked ? AppColors.softGreenBorder : AppColors.softRedBorder,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            course['code'].toString(),
            style: TextStyle(
              fontWeight: FontWeight.w800,
              color: isDark ? const Color(0xFF4A090D) : null,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            course['name'].toString(),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 12,
              color: isDark ? const Color(0xFF5A151A) : null,
            ),
          ),
        ],
      ),
    );
  }
}
