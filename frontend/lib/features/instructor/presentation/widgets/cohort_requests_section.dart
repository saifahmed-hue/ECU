import 'package:flutter/material.dart';

/// Displays pending cohort change requests with approve/reject actions.
class CohortRequestsSection extends StatelessWidget {
  final List<dynamic> cohortRequests;
  final Future<void> Function(int requestId, bool approve) onDecide;

  const CohortRequestsSection({
    super.key,
    required this.cohortRequests,
    required this.onDecide,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Pending Cohort Changes',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        if (cohortRequests.isEmpty)
          const Card(
            child: ListTile(
              leading: Icon(Icons.check_circle_outline),
              title: Text('No pending cohort changes'),
            ),
          )
        else
          ...cohortRequests.map(
            (request) => Card(
              child: ListTile(
                leading: const CircleAvatar(child: Icon(Icons.groups)),
                title: Text(
                  '${request['student_name']} • Semester ${request['semester']}',
                ),
                subtitle: Text(
                  '${request['from_cohort']} → ${request['to_cohort']}\n'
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
