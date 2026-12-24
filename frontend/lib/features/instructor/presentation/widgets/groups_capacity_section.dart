import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';

/// Searchable list of courses and their group capacities.
class GroupsCapacitySection extends StatelessWidget {
  final Map<String, List<dynamic>> groupedCourses;
  final ValueChanged<String> onSearchChanged;

  const GroupsCapacitySection({
    super.key,
    required this.groupedCourses,
    required this.onSearchChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Groups and Capacity',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        TextField(
          onChanged: onSearchChanged,
          decoration: const InputDecoration(
            labelText: 'Find a course or group',
            prefixIcon: Icon(Icons.search),
          ),
        ),
        const SizedBox(height: 8),
        if (groupedCourses.isEmpty)
          const Card(
            child: ListTile(
              leading: Icon(Icons.search_off),
              title: Text('No matching groups'),
            ),
          )
        else
          ...groupedCourses.entries.map(
            (entry) => Card(
              child: ExpansionTile(
                title: Text(
                  entry.key,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                subtitle: Text('${entry.value.length} groups available'),
                children: entry.value.map<Widget>((group) {
                  final isFull = group['registered_count'] >= group['capacity'];
                  return ListTile(
                    dense: true,
                    visualDensity: VisualDensity.compact,
                    leading: const Icon(Icons.groups_outlined),
                    title: Text('${group['group_name']} • ${group['day']}'),
                    subtitle: Text(
                      '${group['start_time']}–${group['end_time']} • ${group['room']} • ${group['registered_count']}/${group['capacity']} students',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    trailing: isFull
                        ? const Chip(
                            label: Text('Full'),
                            backgroundColor: AppColors.chipRedBackground,
                          )
                        : null,
                  );
                }).toList(),
              ),
            ),
          ),
      ],
    );
  }
}
