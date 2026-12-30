import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../app/theme/app_colors.dart';
import '../../data/models/instructor_overview.dart';
import '../../data/repositories/instructor_repository.dart';

/// TA & Instructor Operations workspace for Grades, Attendance, Teaching Schedule,
/// Office Hours, Rosters, Student Requests, Exams & Proctoring, and Advising.
class InstructorOperationsTab extends StatefulWidget {
  final String token;
  final InstructorOverview overview;
  final InstructorRepository repository;

  const InstructorOperationsTab({
    super.key,
    required this.token,
    required this.overview,
    this.repository = const InstructorRepository(),
  });

  @override
  State<InstructorOperationsTab> createState() => _InstructorOperationsTabState();
}

class _InstructorOperationsTabState extends State<InstructorOperationsTab> {
  int _section = 0;
  bool _loading = false;
  String? _error;

  int? _selectedCourseId;
  int? _selectedGroupId;
  List<Map> _gradeRows = const [];
  List<Map> _rosterStudents = const [];
  final Map<int, String> _attendanceDraft = {};
  List<Map> _taAssignments = const [];
  int _weeklyHours = 0;
  List<Map> _officeHourSlots = const [];
  List<Map> _officeHourBookings = const [];
  List<Map> _studentRequests = const [];
  List<Map> _exams = const [];
  List<Map> _proctoring = const [];
  List<Map> _advisingStudents = const [];

  @override
  void initState() {
    super.initState();
    final courses = widget.overview.courses.cast<Map>();
    if (courses.isNotEmpty) {
      _selectedCourseId = courses.first['id'] as int;
      _selectedGroupId = courses.first['group_id'] as int;
    }
    _loadSection();
  }

  Future<void> _loadSection() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      switch (_section) {
        case 0: // Grades
          if (_selectedCourseId != null) {
            final res = await widget.repository.fetchGrades(widget.token, _selectedCourseId!);
            _gradeRows = (res['students'] as List).cast<Map>();
          }
          break;
        case 1: // Attendance & Roster
          if (_selectedGroupId != null) {
            final res = await widget.repository.fetchRoster(widget.token, _selectedGroupId!);
            _rosterStudents = (res['students'] as List).cast<Map>();
            _attendanceDraft.clear();
            for (final s in _rosterStudents) {
              _attendanceDraft[s['id'] as int] = 'present';
            }
          }
          break;
        case 2: // TA Schedule
          final res = await widget.repository.fetchTeachingSchedule(widget.token);
          _taAssignments = (res['assignments'] as List).cast<Map>();
          _weeklyHours = (res['weeklyHours'] as num?)?.toInt() ?? 0;
          break;
        case 3: // Office Hours
          final res = await widget.repository.fetchOfficeHours(widget.token);
          _officeHourSlots = (res['slots'] as List).cast<Map>();
          _officeHourBookings = (res['bookings'] as List).cast<Map>();
          break;
        case 4: // Requests
          final res = await widget.repository.fetchStudentRequests(widget.token);
          _studentRequests = (res['requests'] as List).cast<Map>();
          break;
        case 5: // Exams & Proctoring
          final res = await Future.wait([
            widget.repository.fetchExams(widget.token),
            widget.repository.fetchProctoring(widget.token),
          ]);
          _exams = (res[0]['exams'] as List).cast<Map>();
          _proctoring = (res[1]['assignments'] as List).cast<Map>();
          break;
        case 6: // Advising
          final res = await widget.repository.fetchAdvising(widget.token);
          _advisingStudents = (res['students'] as List).cast<Map>();
          break;
      }
      if (!mounted) return;
      setState(() => _loading = false);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString().replaceFirst('Exception: ', '');
        _loading = false;
      });
    }
  }

  void _snack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  @override
  Widget build(BuildContext context) {
    const sections = [
      'Grades',
      'Attendance & Roster',
      'TA Schedule',
      'Office Hours',
      'Requests',
      'Exams & Proctoring',
      'Advising',
    ];

    return ListView(
      padding: EdgeInsets.all(MediaQuery.of(context).size.width < 600 ? 16 : 20),
      children: [
        Text(
          'TA & Academic Operations',
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800),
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
                  onSelected: (_) {
                    setState(() => _section = i);
                    _loadSection();
                  },
                ),
              );
            }),
          ),
        ),
        const SizedBox(height: 16),
        if (_loading)
          const Center(child: Padding(padding: EdgeInsets.all(24), child: CircularProgressIndicator()))
        else if (_error != null)
          Card(
            child: ListTile(
              title: Text(_error!, style: const TextStyle(color: AppColors.primary)),
              trailing: FilledButton(onPressed: _loadSection, child: const Text('Retry')),
            ),
          )
        else ...[
          if (_section == 0) _buildGrades(),
          if (_section == 1) _buildAttendanceAndRoster(),
          if (_section == 2) _buildTaSchedule(),
          if (_section == 3) _buildOfficeHours(),
          if (_section == 4) _buildRequests(),
          if (_section == 5) _buildExamsAndProctoring(),
          if (_section == 6) _buildAdvising(),
        ],
      ],
    );
  }

  List<Map> _uniqueCourses() {
    final map = <int, Map>{};
    for (final row in widget.overview.courses.cast<Map>()) {
      map.putIfAbsent(row['id'] as int, () => row);
    }
    return map.values.toList();
  }

  Widget _buildGrades() {
    final courses = _uniqueCourses();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        DropdownButtonFormField<int>(
          initialValue: _selectedCourseId,
          items: courses.map((c) => DropdownMenuItem<int>(
            value: c['id'] as int,
            child: Text('${c['code']} • ${c['name']}', overflow: TextOverflow.ellipsis),
          )).toList(),
          onChanged: (v) {
            setState(() => _selectedCourseId = v);
            _loadSection();
          },
          decoration: const InputDecoration(labelText: 'Select Course'),
        ),
        const SizedBox(height: 12),
        ..._gradeRows.map((s) => Card(
          margin: const EdgeInsets.only(bottom: 8),
          child: ListTile(
            title: Text('${s['national_id']} • ${s['name']}', style: const TextStyle(fontWeight: FontWeight.w700)),
            subtitle: Text(
              s['total'] == null
                  ? 'Not graded yet'
                  : 'Total: ${s['total']} (${s['letter_grade']}) • ${s['status']}',
            ),
            trailing: FilledButton(
              onPressed: () => _editGradeDialog(s),
              child: const Text('Grade'),
            ),
          ),
        )),
      ],
    );
  }

  Future<void> _editGradeDialog(Map student) async {
    final cwCtrl = TextEditingController(text: '${student['coursework'] ?? 25}');
    final labCtrl = TextEditingController(text: '${student['practical'] ?? 17}');
    final fnCtrl = TextEditingController(text: '${student['final_exam'] ?? 40}');
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Grade ${student['name']}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: cwCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Coursework (0-30)')),
            TextField(controller: labCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Practical / Lab (0-20)')),
            TextField(controller: fnCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Final Exam (0-50)')),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Save')),
        ],
      ),
    );
    if (ok == true && _selectedCourseId != null) {
      await widget.repository.saveGrade(
        token: widget.token,
        studentId: student['student_id'] as int,
        courseId: _selectedCourseId!,
        coursework: double.tryParse(cwCtrl.text) ?? 0,
        practical: double.tryParse(labCtrl.text) ?? 0,
        finalExam: double.tryParse(fnCtrl.text) ?? 0,
      );
      _snack('Grade saved');
      await _loadSection();
    }
    cwCtrl.dispose();
    labCtrl.dispose();
    fnCtrl.dispose();
  }

  Widget _buildAttendanceAndRoster() {
    final groups = widget.overview.courses.cast<Map>();
    final dateCtrl = TextEditingController(text: '2026-10-15');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        DropdownButtonFormField<int>(
          initialValue: _selectedGroupId,
          items: groups.map((g) => DropdownMenuItem<int>(
            value: g['group_id'] as int,
            child: Text('${g['code']} • ${g['group_name']} (${g['day']} ${g['start_time']})', overflow: TextOverflow.ellipsis),
          )).toList(),
          onChanged: (v) {
            setState(() => _selectedGroupId = v);
            _loadSection();
          },
          decoration: const InputDecoration(labelText: 'Select Group / Section'),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(child: TextField(controller: dateCtrl, decoration: const InputDecoration(labelText: 'Session Date (YYYY-MM-DD)'))),
            const SizedBox(width: 8),
            OutlinedButton.icon(
              onPressed: _selectedGroupId == null ? null : () async {
                final csv = await widget.repository.fetchRosterCsv(widget.token, _selectedGroupId!);
                await Clipboard.setData(ClipboardData(text: csv));
                _snack('Roster CSV copied to clipboard (${_rosterStudents.length} students)');
              },
              icon: const Icon(Icons.download_outlined),
              label: const Text('Copy CSV'),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (_rosterStudents.isEmpty)
          const Card(child: ListTile(title: Text('No students enrolled in this group')))
        else ...[
          ..._rosterStudents.map((s) {
            final id = s['id'] as int;
            final current = _attendanceDraft[id] ?? 'present';
            return Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                title: Text('${s['national_id']} • ${s['name']}', style: const TextStyle(fontWeight: FontWeight.w600)),
                subtitle: Text('Paid: ${s['paid'] == 1 ? 'Yes' : 'No'}'),
                trailing: DropdownButton<String>(
                  value: current,
                  items: const [
                    DropdownMenuItem(value: 'present', child: Text('Present')),
                    DropdownMenuItem(value: 'absent', child: Text('Absent')),
                    DropdownMenuItem(value: 'excused', child: Text('Excused')),
                  ],
                  onChanged: (v) => setState(() => _attendanceDraft[id] = v ?? 'present'),
                ),
              ),
            );
          }),
          const SizedBox(height: 8),
          FilledButton.icon(
            onPressed: () async {
              await widget.repository.recordAttendance(
                token: widget.token,
                groupId: _selectedGroupId!,
                sessionDate: dateCtrl.text.trim(),
                entries: _attendanceDraft.entries.map((e) => {'studentId': e.key, 'status': e.value}).toList(),
              );
              _snack('Attendance saved');
            },
            icon: const Icon(Icons.save_outlined),
            label: const Text('Save Attendance'),
          ),
        ],
      ],
    );
  }

  Widget _buildTaSchedule() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Card(
          color: isDark ? AppColors.darkSurfaceElevated : AppColors.softRedBackground,
          child: ListTile(
            leading: Icon(
              Icons.schedule,
              color: isDark ? AppColors.accentCoral : AppColors.primary,
            ),
            title: Text(
              'Weekly Teaching Workload',
              style: TextStyle(
                fontWeight: FontWeight.w800,
                color: isDark ? AppColors.darkText : null,
              ),
            ),
            trailing: Text(
              '$_weeklyHours hrs / week',
              style: TextStyle(
                fontWeight: FontWeight.w800,
                color: isDark ? AppColors.accentCoral : AppColors.primary,
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        if (_taAssignments.isEmpty)
          const Card(child: ListTile(title: Text('No sections assigned yet')))
        else
          ..._taAssignments.map((a) => Card(
            margin: const EdgeInsets.only(bottom: 8),
            child: ListTile(
              title: Text('${a['code']} • ${a['course_name']} (${a['group_name']})', style: const TextStyle(fontWeight: FontWeight.w700)),
              subtitle: Text('${a['day']} ${a['start_time']}–${a['end_time']} • Room ${a['room']}'),
              trailing: Chip(label: Text('${a['student_count']} students')),
            ),
          )),
      ],
    );
  }

  Widget _buildOfficeHours() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FilledButton.icon(
          onPressed: _addOfficeHourDialog,
          icon: const Icon(Icons.add),
          label: const Text('Add Office Hour Slot'),
        ),
        const SizedBox(height: 12),
        ..._officeHourSlots.map((s) => Card(
          margin: const EdgeInsets.only(bottom: 8),
          child: ListTile(
            title: Text('${s['day']} ${s['start_time']}–${s['end_time']}', style: const TextStyle(fontWeight: FontWeight.w700)),
            subtitle: Text('Room ${s['room']} • Capacity ${s['capacity']}'),
          ),
        )),
        const SizedBox(height: 16),
        const Text('Student Bookings', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
        const SizedBox(height: 8),
        if (_officeHourBookings.isEmpty)
          const Card(child: ListTile(title: Text('No bookings yet')))
        else
          ..._officeHourBookings.map((b) => Card(
            margin: const EdgeInsets.only(bottom: 8),
            child: ListTile(
              title: Text('${b['student_name']} • ${b['booking_date']}'),
              subtitle: Text('${b['topic']} (${b['status']})'),
              trailing: b['status'] == 'pending'
                  ? Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          icon: const Icon(Icons.check, color: Colors.green),
                          onPressed: () async {
                            await widget.repository.decideOfficeHourBooking(token: widget.token, bookingId: b['id'] as int, approve: true);
                            await _loadSection();
                          },
                        ),
                        IconButton(
                          icon: const Icon(Icons.close, color: AppColors.primary),
                          onPressed: () async {
                            await widget.repository.decideOfficeHourBooking(token: widget.token, bookingId: b['id'] as int, approve: false);
                            await _loadSection();
                          },
                        ),
                      ],
                    )
                  : Chip(label: Text(b['status'].toString())),
            ),
          )),
      ],
    );
  }

  Future<void> _addOfficeHourDialog() async {
    final dayCtrl = TextEditingController(text: 'Tuesday');
    final startCtrl = TextEditingController(text: '12:30');
    final endCtrl = TextEditingController(text: '14:30');
    final roomCtrl = TextEditingController(text: 'B-204');
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('New Office Hour Slot'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: dayCtrl, decoration: const InputDecoration(labelText: 'Day')),
            TextField(controller: startCtrl, decoration: const InputDecoration(labelText: 'Start Time')),
            TextField(controller: endCtrl, decoration: const InputDecoration(labelText: 'End Time')),
            TextField(controller: roomCtrl, decoration: const InputDecoration(labelText: 'Room')),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Add')),
        ],
      ),
    );
    if (ok == true) {
      await widget.repository.createOfficeHour(
        token: widget.token,
        day: dayCtrl.text.trim(),
        startTime: startCtrl.text.trim(),
        endTime: endCtrl.text.trim(),
        room: roomCtrl.text.trim(),
      );
      await _loadSection();
    }
    dayCtrl.dispose();
    startCtrl.dispose();
    endCtrl.dispose();
    roomCtrl.dispose();
  }

  Widget _buildRequests() {
    if (_studentRequests.isEmpty) {
      return const Card(child: ListTile(title: Text('No pending withdrawal or excuse requests')));
    }
    return Column(
      children: _studentRequests.map((r) => Card(
        margin: const EdgeInsets.only(bottom: 8),
        child: ListTile(
          title: Text('${r['student_name']} • ${r['course_code']} (${r['request_type']})', style: const TextStyle(fontWeight: FontWeight.w700)),
          subtitle: Text('${r['reason']}${r['session_date'] != null ? ' • ${r['session_date']}' : ''}'),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                icon: const Icon(Icons.check, color: Colors.green),
                onPressed: () async {
                  await widget.repository.decideStudentRequest(token: widget.token, requestId: r['id'] as int, approve: true);
                  await _loadSection();
                },
              ),
              IconButton(
                icon: const Icon(Icons.close, color: AppColors.primary),
                onPressed: () async {
                  await widget.repository.decideStudentRequest(token: widget.token, requestId: r['id'] as int, approve: false);
                  await _loadSection();
                },
              ),
            ],
          ),
        ),
      )).toList(),
    );
  }

  Widget _buildExamsAndProctoring() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('My Proctoring Assignments', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
        const SizedBox(height: 8),
        if (_proctoring.isEmpty)
          const Card(child: ListTile(title: Text('No proctoring assignments')))
        else
          ..._proctoring.map((p) => Card(
            margin: const EdgeInsets.only(bottom: 8),
            child: ListTile(
              title: Text('${p['code']} • ${p['course_name']} (${p['exam_type']})', style: const TextStyle(fontWeight: FontWeight.w700)),
              subtitle: Text('${p['exam_date']} ${p['start_time']}–${p['end_time']} • ${p['room']}'),
              trailing: p['status'] == 'assigned'
                  ? FilledButton(
                      onPressed: () async {
                        await widget.repository.updateProctoringStatus(token: widget.token, assignmentId: p['id'] as int, status: 'confirmed');
                        await _loadSection();
                      },
                      child: const Text('Confirm'),
                    )
                  : Chip(label: Text(p['status'].toString())),
            ),
          )),
        const SizedBox(height: 16),
        const Text('Exam Schedules', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
        const SizedBox(height: 8),
        ..._exams.map((ex) => Card(
          margin: const EdgeInsets.only(bottom: 8),
          child: ListTile(
            title: Text('${ex['code']} • ${ex['course_name']} (${ex['exam_type']})'),
            subtitle: Text('${ex['exam_date']} ${ex['start_time']}–${ex['end_time']} • ${ex['room']}'),
          ),
        )),
      ],
    );
  }

  Widget _buildAdvising() {
    return Column(
      children: _advisingStudents.map((s) {
        final atRisk = s['atRisk'] == true;
        final notes = (s['notes'] as List?)?.cast<Map>() ?? const [];
        return Card(
          margin: const EdgeInsets.only(bottom: 10),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(atRisk ? Icons.warning_amber_rounded : Icons.person_outline, color: atRisk ? AppColors.primary : Colors.green),
                    const SizedBox(width: 8),
                    Expanded(child: Text('${s['national_id']} • ${s['name']}', style: const TextStyle(fontWeight: FontWeight.w700))),
                    Text('CGPA: ${(s['cgpa'] as num).toStringAsFixed(2)} • Max ${s['maxCreditHours']}h'),
                  ],
                ),
                if (atRisk)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text('At-Risk: ${s['failedCount']} retake course(s)', style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.w600)),
                  ),
                if (notes.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(
                    'Latest note: ${notes.first['note']}',
                    style: TextStyle(
                      color: Theme.of(context).brightness == Brightness.dark
                          ? AppColors.darkTextMuted
                          : AppColors.textMuted,
                    ),
                  ),
                ],
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton.icon(
                    onPressed: () => _addAdvisingNoteDialog(s),
                    icon: const Icon(Icons.note_add_outlined),
                    label: const Text('Add Advising Note'),
                  ),
                ),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }

  Future<void> _addAdvisingNoteDialog(Map student) async {
    final noteCtrl = TextEditingController();
    final recCtrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Advising Note — ${student['name']}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: noteCtrl, maxLines: 2, decoration: const InputDecoration(labelText: 'Note')),
            TextField(controller: recCtrl, decoration: const InputDecoration(labelText: 'Recommended Courses (e.g. CS201, CS202)')),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Save')),
        ],
      ),
    );
    if (ok == true && noteCtrl.text.trim().isNotEmpty) {
      await widget.repository.addAdvisingNote(
        token: widget.token,
        studentId: student['id'] as int,
        note: noteCtrl.text.trim(),
        recommendedCourses: recCtrl.text.trim(),
      );
      await _loadSection();
    }
    noteCtrl.dispose();
    recCtrl.dispose();
  }
}
