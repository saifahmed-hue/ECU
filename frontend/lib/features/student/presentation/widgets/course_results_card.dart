import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';

/// Expandable card showing demo previous course results in the student history tab.
class CourseResultsCard extends StatelessWidget {
  final List<dynamic> courseResults;

  const CourseResultsCard({super.key, required this.courseResults});

  @override
  Widget build(BuildContext context) {
    final results = courseResults.cast<Map>();

    return Card(
      child: ExpansionTile(
        title: const Text(
          'Previous course results — demo data',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        subtitle: Text('${results.length} sample results'),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: Text(
              'Sample Computer Science records for testing only; not official student results.',
              style: TextStyle(
                color: Theme.of(context).brightness == Brightness.dark
                    ? AppColors.darkTextMuted
                    : Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.68),
              ),
            ),
          ),
          if (results.isEmpty)
            const ListTile(
              dense: true,
              title: Text('No previous results are recorded.'),
            )
          else
            ...results.map((result) {
              final status = result['status'];
              final label = status == 'passed'
                  ? 'Passed'
                  : status == 'failed'
                  ? 'Needs retake'
                  : 'Withdrawn';
              final globalSemester =
                  ((result['level'] as int) - 1) * 2 +
                  (result['semester'] as int);
              return ListTile(
                dense: true,
                leading: Icon(
                  status == 'passed' ? Icons.check_circle : Icons.info_outline,
                  color: status == 'passed' ? Colors.green : Colors.orange,
                ),
                title: Text('${result['code']} • ${result['name']}'),
                subtitle: Text('Semester $globalSemester'),
                trailing: Text(label),
              );
            }),
        ],
      ),
    );
  }
}
