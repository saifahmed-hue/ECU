import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../core/utils/time_utils.dart';

/// Weekly timetable grid displaying registered or previewed course sessions.
class WeeklyScheduleTable extends StatelessWidget {
  final List registrations;

  const WeeklyScheduleTable({super.key, required this.registrations});

  static const _days = [
    'Sunday',
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
  ];

  static const _periods = [
    ('08:30', '10:30', '8:30 – 10:30'),
    ('10:30', '12:30', '10:30 – 12:30'),
    ('12:30', '14:30', '12:30 – 2:30'),
    ('14:30', '16:30', '2:30 – 4:30'),
  ];

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final borderColor =
        isDark ? AppColors.darkCardBorder : AppColors.cardBorder;
    final dayColor =
        isDark ? const Color(0xFFFFB6BA) : AppColors.primaryAccent;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final tableWidth = math.max(constraints.maxWidth, 720.0);
          return SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: SizedBox(
              width: tableWidth,
              child: Table(
                border: TableBorder.all(color: borderColor),
                columnWidths: const {0: FixedColumnWidth(104)},
                defaultVerticalAlignment: TableCellVerticalAlignment.middle,
                children: [
                  TableRow(
                    decoration: const BoxDecoration(
                      color: AppColors.primaryAccent,
                    ),
                    children: [
                      const _HeaderCell('DAY'),
                      ..._periods.map((period) => _HeaderCell(period.$3)),
                    ],
                  ),
                  ..._days.map((day) {
                    return TableRow(
                      children: [
                        Container(
                          height: 84,
                          alignment: Alignment.center,
                          padding: const EdgeInsets.all(6),
                          child: Text(
                            day,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: dayColor,
                            ),
                          ),
                        ),
                        ..._periods.map((period) {
                          final classes = registrations.where((registration) {
                            if (registration['day'] != day) return false;
                            final slotStart = TimeUtils.parseMinutes(period.$1);
                            final slotEnd = TimeUtils.parseMinutes(period.$2);
                            final start = TimeUtils.parseMinutes(
                              registration['start_time'],
                            );
                            final end = TimeUtils.parseMinutes(
                              registration['end_time'],
                            );
                            return start < slotEnd && end > slotStart;
                          }).toList();

                          return Container(
                            height: 84,
                            padding: const EdgeInsets.all(6),
                            child: classes.isEmpty
                                ? const SizedBox()
                                : _ScheduleCell(session: classes.first),
                          );
                        }),
                      ],
                    );
                  }),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _HeaderCell extends StatelessWidget {
  final String label;

  const _HeaderCell(this.label);

  @override
  Widget build(BuildContext context) {
    return Container(
      alignment: Alignment.center,
      padding: const EdgeInsets.all(8),
      child: Text(
        label,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 13,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _ScheduleCell extends StatelessWidget {
  final dynamic session;

  const _ScheduleCell({required this.session});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final courseColor =
        isDark ? const Color(0xFF4A090D) : const Color(0xFF79090D);
    final detailColor =
        isDark ? const Color(0xFF5A151A) : const Color(0xFF4B5563);
    final timeColor =
        isDark ? const Color(0xFF6A2025) : const Color(0xFF7C8799);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: isDark
            ? const Color(0xFFF1A0A5)
            : AppColors.scheduleCellBackground,
        borderRadius: BorderRadius.circular(8),
        border: Border(
          left: BorderSide(
            color: isDark
                ? const Color(0xFFB52C35)
                : AppColors.primary,
            width: 3,
          ),
        ),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${session['code']} · ${session['name']}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: courseColor,
              fontSize: 12,
              fontWeight: FontWeight.w800,
            ),
          ),
          Text(
            '${session['group_name']} • ${session['room']}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 10, color: detailColor),
          ),
          Text(
            '${session['start_time']}–${session['end_time']}',
            style: TextStyle(fontSize: 10, color: timeColor),
          ),
        ],
      ),
    );
  }
}
