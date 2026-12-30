import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../shared/widgets/weekly_schedule_table.dart';
import '../controllers/student_controller.dart';

/// Student "My Group" tab for selecting semester, previewing cohorts, and requesting changes.
class StudentCohortsTab extends StatelessWidget {
  final StudentController controller;
  final Future<void> Function(String cohort) onSelectCohort;
  final Future<void> Function(String cohort) onRequestCohortChange;

  const StudentCohortsTab({
    super.key,
    required this.controller,
    required this.onSelectCohort,
    required this.onRequestCohortChange,
  });

  static final List<String> _letters = 'ABCDEFGHIJKLMNO'.split('');

  @override
  Widget build(BuildContext context) {
    final catalog = controller.catalog!;
    final selectedCohort = catalog.cohort;
    final canSelectSemester = catalog.canSelectSemester;
    final semesterSelectedThisTerm = catalog.semesterSelectedThisTerm;
    final hasPendingCohortRequest = catalog.cohortRequests.cast<Map>().any(
      (req) =>
          req['status'] == 'pending' &&
          (req['semester'] as num?)?.toInt() == controller.semester,
    );
    final compact = MediaQuery.of(context).size.width < 600;

    final displayedCohort =
        controller.previewCohort ??
        (controller.changeCohortMode || canSelectSemester
            ? null
            : selectedCohort);

    final scheduleRows = _buildScheduleRows(
      courses: catalog.courses,
      displayedCohort: displayedCohort,
    );

    return ListView(
      padding: EdgeInsets.all(compact ? 16 : 24),
      children: [
        Text(
          canSelectSemester
              ? 'Choose Semester and Group'
              : controller.changeCohortMode
              ? 'Choose Another Group'
              : 'Your Group',
          style:
              (compact
                      ? Theme.of(context).textTheme.titleLarge
                      : Theme.of(context).textTheme.headlineMedium)
                  ?.copyWith(fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 4),
        Text(
          canSelectSemester
              ? 'Select your semester for this term, then choose a group.'
              : controller.changeCohortMode
              ? 'Choose a group to view its weekly schedule, then confirm below.'
              : 'Choose a letter and group number to preview or register for a group.',
          style: TextStyle(
            color: Theme.of(context).brightness == Brightness.dark
                ? AppColors.darkTextMuted
                : Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.68),
          ),
        ),
        const SizedBox(height: 16),
        _SemesterStatusCard(
          canSelectSemester: canSelectSemester,
          semesterSelectedThisTerm: semesterSelectedThisTerm,
          semester: controller.semester,
          registrationOpen: controller.registrationOpen,
          termStarted: controller.termStarted,
          onSemesterChanged: (value) => controller.load(previewSemester: value),
        ),
        const SizedBox(height: 8),
        _RegistrationBanner(
          registrationOpen: controller.registrationOpen,
          termStarted: controller.termStarted,
        ),
        const SizedBox(height: 16),
        if (selectedCohort != null &&
            !controller.changeCohortMode &&
            !canSelectSemester)
          Card(
            color: AppColors.primaryAccent,
            child: ListTile(
              leading: const CircleAvatar(
                backgroundColor: Colors.white,
                foregroundColor: AppColors.primaryAccent,
                child: Icon(Icons.groups),
              ),
              title: Text(
                selectedCohort.replaceFirst('Group ', ''),
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                ),
              ),
              subtitle: Text(
                'Semester ${controller.semester} • ${controller.registrationsCount} courses',
                style: const TextStyle(color: Colors.white70),
              ),
              trailing: IconButton(
                tooltip: controller.termStarted
                    ? 'Request group change'
                    : 'Change group',
                color: Colors.white,
                onPressed: () =>
                    controller.enterChangeCohortMode(selectedCohort),
                icon: const Icon(Icons.edit_outlined),
              ),
            ),
          ),
        if (controller.changeCohortMode && selectedCohort != null)
          TextButton.icon(
            onPressed: controller.exitChangeCohortMode,
            icon: const Icon(Icons.arrow_back),
            label: const Text('Back to my group'),
          ),
        if (canSelectSemester ||
            selectedCohort == null ||
            controller.changeCohortMode) ...[
          const SizedBox(height: 12),
          const Text(
            'Choose a letter',
            style: TextStyle(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _letters.map((letter) {
              return ChoiceChip(
                label: Text(letter),
                selected: controller.selectedGroupLetter == letter,
                onSelected: (_) => controller.selectGroupLetter(letter),
              );
            }).toList(),
          ),
          const SizedBox(height: 12),
          Text(
            'Choose group 1, 2, or 3 for ${controller.selectedGroupLetter}',
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: [1, 2, 3].map((number) {
              return ChoiceChip(
                label: Text('${controller.selectedGroupLetter}$number'),
                selected: controller.selectedGroupNumber == number,
                onSelected: (_) => controller.selectGroupNumber(number),
              );
            }).toList(),
          ),
        ],
        if ((canSelectSemester ||
                selectedCohort == null ||
                controller.changeCohortMode) &&
            displayedCohort != null) ...[
          const SizedBox(height: 12),
          Text(
            'Weekly schedule — ${displayedCohort.replaceFirst('Group ', '')}',
            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
          ),
          if (compact)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                'Swipe horizontally to see all four time periods.',
                style: TextStyle(
                  color: Theme.of(context).brightness == Brightness.dark
                      ? AppColors.darkTextMuted
                      : Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.68),
                ),
              ),
            ),
          const SizedBox(height: 8),
          WeeklyScheduleTable(registrations: scheduleRows),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed:
                  (displayedCohort == selectedCohort && !canSelectSemester) ||
                      (controller.termStarted &&
                          (selectedCohort == null || hasPendingCohortRequest))
                  ? null
                  : controller.registrationOpen && !controller.termStarted
                  ? () => onSelectCohort(displayedCohort)
                  : controller.termStarted
                  ? () => onRequestCohortChange(displayedCohort)
                  : null,
              icon: Icon(
                controller.termStarted ? Icons.send_outlined : Icons.check,
              ),
              label: Text(
                displayedCohort == selectedCohort && !canSelectSemester
                    ? 'Current group'
                    : controller.termStarted && hasPendingCohortRequest
                    ? 'Group change request pending'
                    : controller.termStarted && selectedCohort == null
                    ? 'No group assigned for this term'
                    : canSelectSemester
                    ? 'Confirm semester and register'
                    : controller.termStarted
                    ? 'Request this group'
                    : controller.registrationOpen
                    ? 'Register for this group'
                    : 'Registration is closed',
              ),
            ),
          ),
        ],
        if (catalog.courses.isNotEmpty) ...[
          const SizedBox(height: 20),
          _SemesterCoursesOverview(courses: catalog.courses),
        ],
      ],
    );
  }

  List<Map<String, dynamic>> _buildScheduleRows({
    required List<dynamic> courses,
    required String? displayedCohort,
  }) {
    if (displayedCohort == null) return const [];
    final rows = <Map<String, dynamic>>[];
    for (final course in courses) {
      final group = (course['groups'] as List).cast<Map?>().firstWhere(
        (item) => item?['name'] == displayedCohort,
        orElse: () => null,
      );
      if (group == null) continue;
      rows.add({
        'code': course['code'],
        'name': course['name'],
        'day': group['day'],
        'start_time': group['start_time'],
        'end_time': group['end_time'],
        'room': group['room'],
        'group_name': displayedCohort.replaceFirst('Group ', ''),
      });
    }
    return rows;
  }
}

class _SemesterStatusCard extends StatelessWidget {
  final bool canSelectSemester;
  final bool semesterSelectedThisTerm;
  final int semester;
  final bool registrationOpen;
  final bool termStarted;
  final ValueChanged<int> onSemesterChanged;

  const _SemesterStatusCard({
    required this.canSelectSemester,
    required this.semesterSelectedThisTerm,
    required this.semester,
    required this.registrationOpen,
    required this.termStarted,
    required this.onSemesterChanged,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardTextColor = isDark ? AppColors.darkText : null;
    final secondaryTextColor = isDark ? AppColors.darkTextMuted : null;

    if (canSelectSemester) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  'Semester for this term',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: cardTextColor,
                  ),
                ),
              ),
              DropdownButton<int>(
                value: semester,
                items: List.generate(
                  8,
                  (index) => DropdownMenuItem(
                    value: index + 1,
                    child: Text(
                      'Semester ${index + 1}',
                      style: TextStyle(color: cardTextColor),
                    ),
                  ),
                ),
                onChanged: registrationOpen && !termStarted
                    ? (value) {
                        if (value != null && value != semester) {
                          onSemesterChanged(value);
                        }
                      }
                    : null,
              ),
            ],
          ),
        ),
      );
    }

    if (semesterSelectedThisTerm) {
      return Card(
        child: ListTile(
          leading: const Icon(Icons.lock_outline),
          title: Text(
            'Semester $semester is selected for this term',
            style: TextStyle(color: cardTextColor),
          ),
          subtitle: Text(
            'Only the TA can change this selection.',
            style: TextStyle(color: secondaryTextColor),
          ),
        ),
      );
    }

    return Card(
      child: ListTile(
        leading: const Icon(Icons.event_busy_outlined),
        title: Text(
          'Semester $semester is the current default',
          style: TextStyle(color: cardTextColor),
        ),
        subtitle: Text(
          'You can choose once registration opens.',
          style: TextStyle(color: secondaryTextColor),
        ),
      ),
    );
  }
}

class _RegistrationBanner extends StatelessWidget {
  final bool registrationOpen;
  final bool termStarted;

  const _RegistrationBanner({
    required this.registrationOpen,
    required this.termStarted,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: isDark
            ? (registrationOpen
                ? const Color(0xFF234D36)
                : const Color(0xFF5A2428))
            : (registrationOpen
                ? AppColors.softGreenBackground
                : AppColors.softRedBackground),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(
            registrationOpen ? Icons.edit_calendar : Icons.lock_clock,
            color: isDark
                ? (registrationOpen
                    ? const Color(0xFF8FE0A8)
                    : const Color(0xFFFFA4A8))
                : (registrationOpen ? Colors.green : AppColors.primaryAccent),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              termStarted
                  ? 'Term has started — timetable is read-only'
                  : registrationOpen
                  ? 'Registration period is open — group changes are immediate'
                  : 'Registration period is closed',
              style: TextStyle(
                color: isDark ? AppColors.darkText : null,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SemesterCoursesOverview extends StatelessWidget {
  final List<dynamic> courses;

  const _SemesterCoursesOverview({required this.courses});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final muted = isDark ? AppColors.darkTextMuted : AppColors.textMuted;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Semester Courses & Schedules',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 4),
        Text(
          'All ${courses.length} courses with their lecture and section times.',
          style: TextStyle(color: muted, fontSize: 13),
        ),
        const SizedBox(height: 10),
        ...courses.cast<Map>().map((course) {
          final groups = (course['groups'] as List?)?.cast<Map>() ?? const [];
          return Card(
            margin: const EdgeInsets.only(bottom: 8),
            child: ExpansionTile(
              title: Text(
                '${course['code']} • ${course['name']}',
                style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
              ),
              subtitle: Text(
                '${groups.length} groups available',
                style: TextStyle(color: muted, fontSize: 12),
              ),
              childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
              children: groups
                  .map(
                    (g) => Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Row(
                        children: [
                          SizedBox(
                            width: 78,
                            child: Text(
                              g['name'].toString().replaceFirst('Group ', ''),
                              style: const TextStyle(fontWeight: FontWeight.w700),
                            ),
                          ),
                          Expanded(
                            child: Text(
                              '${g['day']} • ${g['start_time']}–${g['end_time']} • ${g['room']}',
                              style: TextStyle(color: muted, fontSize: 13),
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                  .toList(),
            ),
          );
        }),
      ],
    );
  }
}
