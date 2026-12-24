import 'package:flutter/material.dart';

/// Displays pending course group change requests with approve/reject actions.
class GroupChangeRequestsSection extends StatelessWidget {
  final List<dynamic> changeRequests;
  final Future<void> Function(int requestId, bool approve) onDecide;

  const GroupChangeRequestsSection({
    super.key,
    required this.changeRequests,
    required this.onDecide,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Pending Group Change Requests',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        if (changeRequests.isEmpty)
          const Card(
            child: ListTile(
              leading: Icon(Icons.check_circle_outline),
              title: Text('No pending requests'),
            ),
          )
        else
          ...changeRequests.map(
            (request) => Card(
              child: ListTile(
                leading: const CircleAvatar(child: Icon(Icons.swap_horiz)),
                title: Text(
                  '${request['student_name']} • ${request['course_code']}',
                ),
                subtitle: Text(
                  'Student ID: ${request['national_id']}\n'
                  '${request['from_group']} → ${request['to_group']}\n'
                  'Reason: ${request['reason'] ?? 'Not provided'}',
                ),
                isThreeLine: true,
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      tooltip: 'Reject',
                      onPressed: () => onDecide(request['id'] as int, false),
                      icon: const Icon(Icons.close, color: Colors.red),
                    ),
                    IconButton(
                      tooltip: 'Approve',
                      onPressed: () => onDecide(request['id'] as int, true),
                      icon: const Icon(Icons.check, color: Colors.green),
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
