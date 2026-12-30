import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';
import '../../data/models/student_catalog.dart';

/// Student History tab displaying finished courses and results grouped by semester.
class StudentHistoryTab extends StatelessWidget {
  final StudentCatalog catalog;

  const StudentHistoryTab({super.key, required this.catalog});

  @override
  Widget build(BuildContext context) {
    final compact = MediaQuery.of(context).size.width < 600;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final subtleText = isDark ? AppColors.darkTextMuted : AppColors.textSubtle;
    final passedBg = isDark
        ? const Color(0xFF16301B)
        : AppColors.softGreenBackground;
    final passedBorder = isDark
        ? const Color(0xFF2E5C36)
        : AppColors.softGreenBorder;
    final passedFg = isDark ? const Color(0xFF81C784) : const Color(0xFF1B5E20);
    final retakeBg = isDark
        ? const Color(0xFF3A161A)
        : AppColors.softRedBackground;
    final retakeBorder = isDark
        ? const Color(0xFF6B2830)
        : AppColors.softRedBorder;
    final retakeFg = isDark ? const Color(0xFFFF8A8A) : AppColors.primaryAccent;
    final entries = _buildEntries();

    final passedCount = entries.where((e) => e.status == 'passed').length;
    final retakeCount = entries.where((e) => e.status == 'failed').length;
    final withdrawnCount = entries.where((e) => e.status == 'withdrawn').length;

    final grouped = <int, List<_HistoryEntry>>{};
    for (final entry in entries) {
      grouped.putIfAbsent(entry.globalSemester, () => []).add(entry);
    }

    return ListView(
      padding: EdgeInsets.all(compact ? 16 : 24),
      children: [
        Text(
          'Completed Courses',
          style:
              (compact
                      ? Theme.of(context).textTheme.titleLarge
                      : Theme.of(context).textTheme.headlineMedium)
                  ?.copyWith(fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 4),
        Text(
          'A clear overview of the courses you have finished and their status.',
          style: TextStyle(
            color: Theme.of(
              context,
            ).colorScheme.onSurface.withValues(alpha: 0.68),
          ),
        ),
        const SizedBox(height: 16),
        if (entries.isEmpty)
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: Theme.of(context).colorScheme.outlineVariant,
              ),
            ),
            child: Column(
              children: [
                const Icon(
                  Icons.school_outlined,
                  size: 40,
                  color: AppColors.textSubtle,
                ),
                const SizedBox(height: 12),
                const Text(
                  'No completed courses yet',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 4),
                Text(
                  'Your finished courses and results from previous semesters will appear here.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Theme.of(
                      context,
                    ).colorScheme.onSurface.withValues(alpha: 0.68),
                  ),
                ),
              ],
            ),
          )
        else ...[
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              _SummaryChip(
                icon: Icons.menu_book_rounded,
                label: 'Total',
                value: '${entries.length}',
                backgroundColor: Theme.of(context).colorScheme.surface,
                borderColor: Theme.of(context).colorScheme.outlineVariant,
                foregroundColor: Theme.of(context).colorScheme.onSurface,
              ),
              _SummaryChip(
                icon: Icons.check_circle_rounded,
                label: 'Passed',
                value: '$passedCount',
                backgroundColor: passedBg,
                borderColor: passedBorder,
                foregroundColor: passedFg,
              ),
              if (retakeCount > 0)
                _SummaryChip(
                  icon: Icons.refresh_rounded,
                  label: 'Needs Retake',
                  value: '$retakeCount',
                  backgroundColor: retakeBg,
                  borderColor: retakeBorder,
                  foregroundColor: retakeFg,
                ),
              if (withdrawnCount > 0)
                _SummaryChip(
                  icon: Icons.remove_circle_outline_rounded,
                  label: 'Withdrawn',
                  value: '$withdrawnCount',
                  backgroundColor: Theme.of(
                    context,
                  ).colorScheme.surfaceContainerHighest,
                  borderColor: Theme.of(context).colorScheme.outlineVariant,
                  foregroundColor: Theme.of(context).colorScheme.onSurface,
                ),
            ],
          ),
          const SizedBox(height: 20),
          ...grouped.entries.map((group) {
            final semester = group.key;
            final items = group.value;
            final year = ((semester - 1) ~/ 2) + 1;
            final term = ((semester - 1) % 2) + 1;

            return Padding(
              padding: const EdgeInsets.only(bottom: 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        'Semester $semester',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'Year $year • Term $term',
                        style: TextStyle(fontSize: 13, color: subtleText),
                      ),
                      const Spacer(),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: Theme.of(context).brightness == Brightness.dark
                              ? AppColors.darkInputFill
                              : AppColors.inputFill,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color:
                                Theme.of(context).brightness == Brightness.dark
                                ? AppColors.darkCardBorder
                                : AppColors.cardBorder,
                          ),
                        ),
                        child: Text(
                          '${items.length} ${items.length == 1 ? 'course' : 'courses'}',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color:
                                Theme.of(context).brightness == Brightness.dark
                                ? AppColors.darkTextMuted
                                : AppColors.textMuted,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  ...items.map((item) => _CourseHistoryTile(entry: item)),
                ],
              ),
            );
          }),
        ],
      ],
    );
  }

  List<_HistoryEntry> _buildEntries() {
    final entries = <_HistoryEntry>[];
    final seenCodes = <String>{};

    for (final raw in catalog.courseResults.cast<Map>()) {
      final code = (raw['code'] ?? '').toString();
      if (code.isEmpty) continue;
      seenCodes.add(code);
      final level = (raw['level'] as num?)?.toInt() ?? 1;
      final semester = (raw['semester'] as num?)?.toInt() ?? 1;
      entries.add(
        _HistoryEntry(
          code: code,
          name: (raw['name'] ?? '').toString(),
          globalSemester: ((level - 1) * 2) + semester,
          status: (raw['status'] ?? 'passed').toString(),
        ),
      );
    }

    for (final raw in catalog.history.cast<Map>()) {
      final code = (raw['code'] ?? '').toString();
      if (code.isEmpty || seenCodes.contains(code)) continue;
      seenCodes.add(code);
      final level = (raw['level'] as num?)?.toInt() ?? 1;
      final semester = (raw['semester'] as num?)?.toInt() ?? 1;
      entries.add(
        _HistoryEntry(
          code: code,
          name: (raw['name'] ?? '').toString(),
          globalSemester: ((level - 1) * 2) + semester,
          status: 'registered',
        ),
      );
    }

    entries.sort((a, b) {
      final semCompare = a.globalSemester.compareTo(b.globalSemester);
      return semCompare != 0 ? semCompare : a.code.compareTo(b.code);
    });
    return entries;
  }
}

class _HistoryEntry {
  final String code;
  final String name;
  final int globalSemester;
  final String status;

  const _HistoryEntry({
    required this.code,
    required this.name,
    required this.globalSemester,
    required this.status,
  });
}

class _SummaryChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color backgroundColor;
  final Color borderColor;
  final Color foregroundColor;

  const _SummaryChip({
    required this.icon,
    required this.label,
    required this.value,
    required this.backgroundColor,
    required this.borderColor,
    required this.foregroundColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: borderColor),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 18, color: foregroundColor),
          const SizedBox(width: 8),
          Text(
            value,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: foregroundColor,
            ),
          ),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: foregroundColor,
            ),
          ),
        ],
      ),
    );
  }
}

class _CourseHistoryTile extends StatelessWidget {
  final _HistoryEntry entry;

  const _CourseHistoryTile({required this.entry});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final style = _statusStyle(context, entry.status);

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurfaceElevated : Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isDark ? AppColors.darkCardBorder : AppColors.cardBorder,
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: isDark ? AppColors.darkInputFill : AppColors.inputFill,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: isDark
                    ? AppColors.darkInputBorder
                    : AppColors.inputBorder,
              ),
            ),
            child: Text(
              entry.code,
              style: TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 12,
                letterSpacing: 0.3,
                color: isDark ? AppColors.darkText : null,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              entry.name,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: isDark ? AppColors.darkText : null,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: style.backgroundColor,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: style.borderColor),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(style.icon, size: 14, color: style.foregroundColor),
                const SizedBox(width: 5),
                Text(
                  style.label,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: style.foregroundColor,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  _StatusStyle _statusStyle(BuildContext context, String status) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    switch (status) {
      case 'passed':
        return _StatusStyle(
          label: 'Passed',
          icon: Icons.check_circle_rounded,
          backgroundColor: isDark
              ? const Color(0xFF16301B)
              : AppColors.softGreenBackground,
          borderColor: isDark
              ? const Color(0xFF2E5C36)
              : AppColors.softGreenBorder,
          foregroundColor: isDark
              ? const Color(0xFF81C784)
              : const Color(0xFF1B5E20),
        );
      case 'failed':
        return _StatusStyle(
          label: 'Needs Retake',
          icon: Icons.refresh_rounded,
          backgroundColor: isDark
              ? const Color(0xFF3A161A)
              : AppColors.softRedBackground,
          borderColor: isDark
              ? const Color(0xFF6B2830)
              : AppColors.softRedBorder,
          foregroundColor: isDark
              ? const Color(0xFFFF8A8A)
              : AppColors.primaryAccent,
        );
      case 'withdrawn':
        return _StatusStyle(
          label: 'Withdrawn',
          icon: Icons.remove_circle_outline_rounded,
          backgroundColor: isDark
              ? AppColors.darkSurfaceElevated
              : AppColors.inputFill,
          borderColor: isDark
              ? AppColors.darkCardBorder
              : AppColors.inputBorder,
          foregroundColor: isDark
              ? AppColors.darkTextMuted
              : AppColors.textMuted,
        );
      default:
        return _StatusStyle(
          label: 'Registered',
          icon: Icons.schedule_rounded,
          backgroundColor: isDark
              ? AppColors.darkSurfaceElevated
              : AppColors.inputFill,
          borderColor: isDark
              ? AppColors.darkCardBorder
              : AppColors.inputBorder,
          foregroundColor: isDark
              ? AppColors.darkTextMuted
              : AppColors.textMuted,
        );
    }
  }
}

class _StatusStyle {
  final String label;
  final IconData icon;
  final Color backgroundColor;
  final Color borderColor;
  final Color foregroundColor;

  const _StatusStyle({
    required this.label,
    required this.icon,
    required this.backgroundColor,
    required this.borderColor,
    required this.foregroundColor,
  });
}
