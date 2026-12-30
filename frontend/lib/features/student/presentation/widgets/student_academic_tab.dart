import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';
import '../../data/repositories/student_repository.dart';

/// Student Academic Hub for Grades & GPA, Attendance, Exams, Office Hours, and Requests.
class StudentAcademicTab extends StatefulWidget {
  final String token;
  final List<dynamic> courses;
  final StudentRepository repository;

  const StudentAcademicTab({
    super.key,
    required this.token,
    required this.courses,
    this.repository = const StudentRepository(),
  });

  @override
  State<StudentAcademicTab> createState() => _StudentAcademicTabState();
}

class _StudentAcademicTabState extends State<StudentAcademicTab> {
  int _section = 0;
  bool _loading = true;
  String? _error;

  Map<String, dynamic> _grades = const {};
  Map<String, dynamic> _attendance = const {};
  Map<String, dynamic> _officeHours = const {};
  Map<String, dynamic> _requests = const {};
  Map<String, dynamic> _exams = const {};

  @override
  void initState() {
    super.initState();
    _loadAll();
  }

  Future<void> _loadAll() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final results = await Future.wait([
        widget.repository.fetchGrades(widget.token),
        widget.repository.fetchAttendance(widget.token),
        widget.repository.fetchOfficeHours(widget.token),
        widget.repository.fetchRequests(widget.token),
        widget.repository.fetchExams(widget.token),
      ]);
      if (!mounted) return;
      setState(() {
        _grades = results[0];
        _attendance = results[1];
        _officeHours = results[2];
        _requests = results[3];
        _exams = results[4];
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString().replaceFirst('Exception: ', '');
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final compact = MediaQuery.of(context).size.width < 600;
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_error != null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(_error!, style: const TextStyle(color: AppColors.primary)),
            const SizedBox(height: 8),
            FilledButton(onPressed: _loadAll, child: const Text('Retry')),
          ],
        ),
      );
    }

    const sections = ['Grades & GPA', 'Attendance', 'Exams', 'Office Hours', 'Requests'];

    return ListView(
      padding: EdgeInsets.all(compact ? 16 : 24),
      children: [
        Text(
          'Academic Services',
          style: (compact
                  ? Theme.of(context).textTheme.titleLarge
                  : Theme.of(context).textTheme.headlineMedium)
              ?.copyWith(fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 12),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: List.generate(sections.length, (i) {
              return Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                  label: Text(sections[i]),
                  selected: _section == i,
                  onSelected: (_) => setState(() => _section = i),
                ),
              );
            }),
          ),
        ),
        const SizedBox(height: 16),
        if (_section == 0) _buildGradesSection(),
        if (_section == 1) _buildAttendanceSection(),
        if (_section == 2) _buildExamsSection(),
        if (_section == 3) _buildOfficeHoursSection(),
        if (_section == 4) _buildRequestsSection(),
      ],
    );
  }

  Widget _buildGradesSection() {
    final cgpa = (_grades['cgpa'] as num?)?.toDouble() ?? 0.0;
    final earned = (_grades['earnedHours'] as num?)?.toInt() ?? 0;
    final maxCredits = (_grades['maxCreditHours'] as num?)?.toInt() ?? 18;
    final terms = (_grades['terms'] as List?)?.cast<Map>() ?? const [];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            _StatBadge(label: 'CGPA', value: cgpa.toStringAsFixed(2)),
            _StatBadge(label: 'Earned Hours', value: '$earned'),
            _StatBadge(label: 'Credit Limit', value: '$maxCredits hrs'),
          ],
        ),
        const SizedBox(height: 16),
        if (terms.isEmpty)
          const Card(child: ListTile(title: Text('No graded courses recorded yet')))
        else
          ...terms.map((term) {
            final courses = (term['courses'] as List).cast<Map>();
            return Card(
              margin: const EdgeInsets.only(bottom: 12),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Semester ${term['semester']}', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                        Text('Term GPA: ${(term['termGpa'] as num).toStringAsFixed(2)}', style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.primary)),
                      ],
                    ),
                    const Divider(),
                    ...courses.map((c) => ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      title: Text('${c['code']} • ${c['name']}', style: const TextStyle(fontWeight: FontWeight.w600)),
                      subtitle: Text('CW: ${c['coursework']} | Lab: ${c['practical']} | Final: ${c['final_exam']} | Total: ${c['total']}'),
                      trailing: Chip(
                        label: Text('${c['letter_grade']}', style: const TextStyle(fontWeight: FontWeight.w800)),
                      ),
                    )),
                  ],
                ),
              ),
            );
          }),
      ],
    );
  }

  Widget _buildAttendanceSection() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final summary = (_attendance['summary'] as List?)?.cast<Map>() ?? const [];
    if (summary.isEmpty) {
      return const Card(child: ListTile(title: Text('No attendance records yet')));
    }
    return Column(
      children: summary.map((item) {
        final atRisk = item['atRisk'] == true;
        return Card(
          margin: const EdgeInsets.only(bottom: 10),
          child: ListTile(
            leading: Icon(
              atRisk ? Icons.warning_amber_rounded : Icons.fact_check_outlined,
              color: atRisk
                  ? (isDark ? AppColors.accentCoral : AppColors.primary)
                  : (isDark ? const Color(0xFF81C784) : Colors.green),
            ),
            title: Text('${item['code']} • ${item['name']}', style: const TextStyle(fontWeight: FontWeight.w700)),
            subtitle: Text('Present: ${item['present']} | Absent: ${item['absent']} | Excused: ${item['excused']}'),
            trailing: Text(
              '${item['absenceRate']}% absent',
              style: TextStyle(
                fontWeight: FontWeight.w700,
                color: atRisk
                    ? (isDark ? AppColors.accentCoral : AppColors.primary)
                    : (isDark ? AppColors.darkTextMuted : AppColors.textMuted),
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildExamsSection() {
    final exams = (_exams['exams'] as List?)?.cast<Map>() ?? const [];
    if (exams.isEmpty) {
      return const Card(child: ListTile(title: Text('No exams scheduled for your registered courses')));
    }
    return Column(
      children: exams.map((ex) => Card(
        margin: const EdgeInsets.only(bottom: 10),
        child: ListTile(
          leading: const CircleAvatar(child: Icon(Icons.assignment_outlined)),
          title: Text('${ex['code']} • ${ex['course_name']} (${ex['exam_type']})', style: const TextStyle(fontWeight: FontWeight.w700)),
          subtitle: Text('${ex['exam_date']} • ${ex['start_time']}–${ex['end_time']} • ${ex['room']}'),
          trailing: Chip(label: Text('Seat ${ex['seatNumber']}')),
        ),
      )).toList(),
    );
  }

  Widget _buildOfficeHoursSection() {
    final slots = (_officeHours['slots'] as List?)?.cast<Map>() ?? const [];
    final bookings = (_officeHours['bookings'] as List?)?.cast<Map>() ?? const [];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Available Office Hours', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
        const SizedBox(height: 8),
        ...slots.map((s) => Card(
          margin: const EdgeInsets.only(bottom: 8),
          child: ListTile(
            title: Text('${s['instructor_name']} • ${s['day']}', style: const TextStyle(fontWeight: FontWeight.w700)),
            subtitle: Text('${s['start_time']}–${s['end_time']} • Room ${s['room']}'),
            trailing: FilledButton(
              onPressed: () => _bookOfficeHour(s['id'] as int),
              child: const Text('Book'),
            ),
          ),
        )),
        const SizedBox(height: 16),
        const Text('My Bookings', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
        const SizedBox(height: 8),
        if (bookings.isEmpty)
          const Card(child: ListTile(title: Text('No office hour bookings yet')))
        else
          ...bookings.map((b) => Card(
            margin: const EdgeInsets.only(bottom: 8),
            child: ListTile(
              title: Text('${b['instructor_name']} • ${b['booking_date']}'),
              subtitle: Text(b['topic'].toString()),
              trailing: Chip(label: Text(b['status'].toString())),
            ),
          )),
      ],
    );
  }

  Future<void> _bookOfficeHour(int slotId) async {
    final dateCtrl = TextEditingController(text: '2026-11-15');
    final topicCtrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Book Office Hour'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: dateCtrl, decoration: const InputDecoration(labelText: 'Date (YYYY-MM-DD)')),
            const SizedBox(height: 8),
            TextField(controller: topicCtrl, decoration: const InputDecoration(labelText: 'Topic')),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Confirm')),
        ],
      ),
    );
    if (ok == true && topicCtrl.text.trim().isNotEmpty) {
      try {
        await widget.repository.bookOfficeHour(
          token: widget.token,
          officeHourId: slotId,
          bookingDate: dateCtrl.text.trim(),
          topic: topicCtrl.text.trim(),
        );
        await _loadAll();
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))));
        }
      }
    }
    dateCtrl.dispose();
    topicCtrl.dispose();
  }

  Widget _buildRequestsSection() {
    final requests = (_requests['requests'] as List?)?.cast<Map>() ?? const [];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FilledButton.icon(
          onPressed: widget.courses.isEmpty ? null : _submitRequestDialog,
          icon: const Icon(Icons.add),
          label: const Text('New Withdrawal / Excuse Request'),
        ),
        const SizedBox(height: 12),
        if (requests.isEmpty)
          const Card(child: ListTile(title: Text('No requests submitted yet')))
        else
          ...requests.map((r) => Card(
            margin: const EdgeInsets.only(bottom: 8),
            child: ListTile(
              title: Text('${r['code']} • ${r['request_type'].toString().toUpperCase()}'),
              subtitle: Text('${r['reason']}${r['session_date'] != null ? ' (${r['session_date']})' : ''}'),
              trailing: Chip(label: Text(r['status'].toString())),
            ),
          )),
      ],
    );
  }

  Future<void> _submitRequestDialog() async {
    int selectedCourseId = widget.courses.first['id'] as int;
    String requestType = 'excuse';
    final dateCtrl = TextEditingController();
    final reasonCtrl = TextEditingController();

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlgState) => AlertDialog(
          title: const Text('Submit Academic Request'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<int>(
                initialValue: selectedCourseId,
                items: widget.courses.cast<Map>().map((c) => DropdownMenuItem<int>(
                  value: c['id'] as int,
                  child: Text('${c['code']} • ${c['name']}', overflow: TextOverflow.ellipsis),
                )).toList(),
                onChanged: (v) => setDlgState(() => selectedCourseId = v ?? selectedCourseId),
                decoration: const InputDecoration(labelText: 'Course'),
              ),
              const SizedBox(height: 8),
              DropdownButtonFormField<String>(
                initialValue: requestType,
                items: const [
                  DropdownMenuItem(value: 'excuse', child: Text('Absence Excuse')),
                  DropdownMenuItem(value: 'withdraw', child: Text('Course Withdrawal')),
                ],
                onChanged: (v) => setDlgState(() => requestType = v ?? 'excuse'),
                decoration: const InputDecoration(labelText: 'Type'),
              ),
              if (requestType == 'excuse') ...[
                const SizedBox(height: 8),
                TextField(controller: dateCtrl, decoration: const InputDecoration(labelText: 'Session Date (YYYY-MM-DD)')),
              ],
              const SizedBox(height: 8),
              TextField(controller: reasonCtrl, maxLines: 2, decoration: const InputDecoration(labelText: 'Reason')),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
            FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Submit')),
          ],
        ),
      ),
    );
    if (ok == true && reasonCtrl.text.trim().isNotEmpty) {
      try {
        await widget.repository.submitRequest(
          token: widget.token,
          courseId: selectedCourseId,
          requestType: requestType,
          sessionDate: dateCtrl.text.trim(),
          reason: reasonCtrl.text.trim(),
        );
        await _loadAll();
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))));
        }
      }
    }
    dateCtrl.dispose();
    reasonCtrl.dispose();
  }
}

class _StatBadge extends StatelessWidget {
  final String label;
  final String value;

  const _StatBadge({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurface : Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isDark ? AppColors.darkCardBorder : AppColors.cardBorder,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              color: isDark ? AppColors.darkTextMuted : AppColors.textMuted,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: isDark ? AppColors.darkText : null,
            ),
          ),
        ],
      ),
    );
  }
}
