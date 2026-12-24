import 'package:flutter/material.dart';

/// Card displaying the current registration/term status and toggle buttons.
class RegistrationPeriodCard extends StatelessWidget {
  final bool registrationOpen;
  final bool termStarted;
  final Future<void> Function({
    required bool registrationOpen,
    required bool termStarted,
  })
  onSetPeriod;

  const RegistrationPeriodCard({
    super.key,
    required this.registrationOpen,
    required this.termStarted,
    required this.onSetPeriod,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              termStarted
                  ? 'Term is active — student edits are read-only'
                  : registrationOpen
                  ? 'Registration period is open'
                  : 'Registration period is closed',
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                OutlinedButton(
                  onPressed: () => onSetPeriod(
                    registrationOpen: !registrationOpen,
                    termStarted: false,
                  ),
                  child: Text(
                    registrationOpen
                        ? 'Close Registration'
                        : 'Open Registration',
                  ),
                ),
                FilledButton(
                  onPressed: () => onSetPeriod(
                    registrationOpen: false,
                    termStarted: !termStarted,
                  ),
                  child: Text(termStarted ? 'End Term' : 'Start Term'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
