import 'package:flutter/material.dart';

/// Displays enrolled students, their fee status, and semester override menu.
class StudentsFeeSection extends StatelessWidget {
  final List<dynamic> students;
  final Future<void> Function(int studentId, int semester) onChangeSemester;

  const StudentsFeeSection({
    super.key,
    required this.students,
    required this.onChangeSemester,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Students and Fee Status',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        ...students.map(
          (student) => Card(
            child: ListTile(
              leading: CircleAvatar(child: Text(student['name'][0])),
              title: Text(student['name']),
              subtitle: Text(
                'ID: ${student['national_id']} • Semester ${student['current_semester']} • Level ${student['level']}',
              ),
              trailing: Wrap(
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: student['paid'] == 1
                          ? const Color(0xFF2E7D32)
                          : const Color(0xFFC62828),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      student['paid'] == 1 ? 'Paid' : 'Unpaid',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  PopupMenuButton<int>(
                    tooltip: 'Change student semester',
                    icon: const Icon(Icons.edit_calendar_outlined),
                    onSelected: (semester) =>
                        onChangeSemester(student['id'] as int, semester),
                    itemBuilder: (context) => List.generate(
                      8,
                      (index) => PopupMenuItem(
                        value: index + 1,
                        child: Text('Set semester ${index + 1}'),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
