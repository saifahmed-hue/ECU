import 'package:flutter/material.dart';

import '../../../../app/router/app_router.dart';
import '../../../../app/theme/theme_scope.dart';
import '../../../../shared/widgets/error_view.dart';
import '../controllers/student_controller.dart';
import '../widgets/student_academic_tab.dart';
import '../widgets/student_cohorts_tab.dart';
import '../widgets/student_history_tab.dart';
import '../widgets/student_schedule_tab.dart';

/// Main student workspace with Timetable, My Group, and History tabs.
class StudentPage extends StatefulWidget {
  final String token;
  final Map<String, dynamic> user;

  const StudentPage({super.key, required this.token, required this.user});

  @override
  State<StudentPage> createState() => _StudentPageState();
}

class _StudentPageState extends State<StudentPage> {
  late final StudentController _controller;

  @override
  void initState() {
    super.initState();
    _controller = StudentController(token: widget.token);
    _controller.load();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _handleSelectCohort(String cohort) async {
    try {
      final message = await _controller.selectCohort(cohort);
      if (mounted && message != null) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(message)));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))),
        );
      }
    }
  }

  Future<void> _handleRequestCohortChange(String cohort) async {
    final reasonController = TextEditingController();
    final reason = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Request change to ${cohort.replaceFirst('Group ', '')}'),
        content: TextField(
          controller: reasonController,
          maxLines: 3,
          decoration: const InputDecoration(
            labelText: 'Reason',
            hintText: 'Explain why you need this group',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, reasonController.text),
            child: const Text('Send Request'),
          ),
        ],
      ),
    );
    reasonController.dispose();

    if (reason == null) return;
    try {
      final message = await _controller.requestCohortChange(cohort, reason);
      if (mounted && message != null) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(message)));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isWide = MediaQuery.of(context).size.width > 760;
    final themeScope = ECUThemeScope.of(context);

    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) {
        final canPop = !_controller.changeCohortMode && _controller.tab == 0;

        return PopScope(
          canPop: canPop,
          onPopInvokedWithResult: (didPop, _) {
            if (didPop) return;
            if (_controller.changeCohortMode) {
              _controller.exitChangeCohortMode();
            } else if (_controller.tab != 0) {
              _controller.setTab(0);
            }
          },
          child: Scaffold(
            appBar: AppBar(
              title: const Text('Course Registration'),
              actions: [
                IconButton(
                  tooltip: themeScope.isDark ? 'Light mode' : 'Dark mode',
                  onPressed: () =>
                      themeScope.setDarkMode(!themeScope.isDark),
                  icon: Icon(
                    themeScope.isDark
                        ? Icons.light_mode_outlined
                        : Icons.dark_mode_outlined,
                  ),
                ),
                IconButton(
                  onPressed: _controller.load,
                  icon: const Icon(Icons.refresh),
                ),
                IconButton(
                  onPressed: () => AppRouter.replaceWithLogin(context),
                  icon: const Icon(Icons.logout),
                ),
              ],
            ),
            body: SafeArea(
              top: false,
              bottom: isWide,
              child: _controller.loading
                  ? const Center(child: CircularProgressIndicator())
                  : _controller.error != null
                  ? ErrorView(message: _controller.error!)
                  : Row(
                      children: [
                        if (isWide)
                          NavigationRail(
                            selectedIndex: _controller.tab,
                            onDestinationSelected: _controller.setTab,
                            labelType: NavigationRailLabelType.all,
                            destinations: const [
                              NavigationRailDestination(
                                icon: Icon(Icons.calendar_month),
                                label: Text('Timetable'),
                              ),
                              NavigationRailDestination(
                                icon: Icon(Icons.menu_book),
                                label: Text('My Group'),
                              ),
                              NavigationRailDestination(
                                icon: Icon(Icons.history),
                                label: Text('History'),
                              ),
                              NavigationRailDestination(
                                icon: Icon(Icons.school_outlined),
                                label: Text('Academic'),
                              ),
                            ],
                          ),
                        Expanded(
                          child: _controller.tab == 0
                              ? StudentScheduleTab(
                                  catalog: _controller.catalog!,
                                  semester: _controller.semester,
                                  onRegisterPressed: () =>
                                      _controller.setTab(1),
                                )
                              : _controller.tab == 1
                              ? StudentCohortsTab(
                                  controller: _controller,
                                  onSelectCohort: _handleSelectCohort,
                                  onRequestCohortChange:
                                      _handleRequestCohortChange,
                                )
                              : _controller.tab == 2
                              ? StudentHistoryTab(
                                  catalog: _controller.catalog!,
                                )
                              : StudentAcademicTab(
                                  token: widget.token,
                                  courses: _controller.catalog!.courses,
                                ),
                        ),
                      ],
                    ),
            ),
            bottomNavigationBar: !isWide
                ? NavigationBar(
                    selectedIndex: _controller.tab,
                    onDestinationSelected: _controller.setTab,
                    destinations: const [
                      NavigationDestination(
                        icon: Icon(Icons.calendar_month),
                        label: 'Timetable',
                      ),
                      NavigationDestination(
                        icon: Icon(Icons.menu_book),
                        label: 'My Group',
                      ),
                      NavigationDestination(
                        icon: Icon(Icons.history),
                        label: 'History',
                      ),
                      NavigationDestination(
                        icon: Icon(Icons.school_outlined),
                        label: 'Academic',
                      ),
                    ],
                  )
                : null,
          ),
        );
      },
    );
  }
}
