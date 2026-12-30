import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../shared/widgets/weekly_schedule_table.dart';
import '../../data/models/student_catalog.dart';
import 'course_progression_section.dart';

/// Student Timetable tab displaying the weekly schedule and course progression.
class StudentScheduleTab extends StatelessWidget {
  final StudentCatalog catalog;
  final int semester;
  final VoidCallback onRegisterPressed;

  const StudentScheduleTab({
    super.key,
    required this.catalog,
    required this.semester,
    required this.onRegisterPressed,
  });

  @override
  Widget build(BuildContext context) {
    final registrations = catalog.registrations;

    return ListView(
      padding: EdgeInsets.all(
        MediaQuery.of(context).size.width < 600 ? 16 : 24,
      ),
      children: [
        Row(
          children: [
            const Text(
              'Current Semester',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
            const SizedBox(width: 12),
            Text(
              'Semester $semester',
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            const Spacer(),
            Text(
              '${catalog.registeredHours}/${catalog.maxCreditHours} hrs • CGPA ${catalog.cgpa.toStringAsFixed(2)}',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: Theme.of(context).brightness == Brightness.dark
                    ? AppColors.darkTextMuted
                    : AppColors.textMuted,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        LayoutBuilder(
          builder: (context, constraints) {
            final compact = constraints.maxWidth < 600;
            return Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Weekly Timetable',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style:
                            (compact
                                    ? Theme.of(context).textTheme.titleLarge
                                    : Theme.of(
                                        context,
                                      ).textTheme.headlineMedium)
                                ?.copyWith(fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        compact
                            ? 'Swipe horizontally to see all four periods'
                            : '8:30 AM — 4:30 PM',
                        style: TextStyle(
                          color: Theme.of(context).brightness == Brightness.dark
                              ? AppColors.darkTextMuted
                              : Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.68),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  constraints: const BoxConstraints(maxWidth: 150),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 9,
                  ),
                  decoration: BoxDecoration(
                    color: Theme.of(context).brightness == Brightness.dark
                        ? AppColors.darkSurfaceElevated
                        : AppColors.softRedBackground,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    '${registrations.length} registered courses',
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: Theme.of(context).brightness == Brightness.dark
                          ? AppColors.accentCoral
                          : AppColors.primary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            );
          },
        ),
        const SizedBox(height: 20),
        if (registrations.isEmpty)
          Card(
            child: Container(
              height: 220,
              alignment: Alignment.center,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.calendar_month_outlined,
                    size: 52,
                    color: AppColors.primaryIcon,
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    'Your timetable is empty',
                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Register for courses to add sessions.',
                    style: TextStyle(
                      color: Theme.of(context).brightness == Brightness.dark
                          ? AppColors.darkTextMuted
                          : Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.68),
                    ),
                  ),
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    onPressed: onRegisterPressed,
                    icon: const Icon(Icons.menu_book),
                    label: const Text('Register courses'),
                  ),
                ],
              ),
            ),
          )
        else
          WeeklyScheduleTable(registrations: registrations),
        if (registrations.isNotEmpty) ...[
          const SizedBox(height: 24),
          CourseProgressionSection(courses: catalog.courses),
        ],
      ],
    );
  }
}
