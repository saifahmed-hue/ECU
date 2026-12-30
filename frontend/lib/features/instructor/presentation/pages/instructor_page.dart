import 'package:flutter/material.dart';

import '../../../../app/router/app_router.dart';
import '../../../../app/theme/theme_scope.dart';
import '../controllers/instructor_controller.dart';
import '../widgets/cohort_requests_section.dart';
import '../widgets/group_change_requests_section.dart';
import '../widgets/groups_capacity_section.dart';
import '../widgets/instructor_operations_tab.dart';
import '../widgets/registration_period_card.dart';
import '../widgets/students_fee_section.dart';

/// Main instructor dashboard for managing registration periods, requests, and students.
class InstructorPage extends StatefulWidget {
  final String token;
  final String name;

  const InstructorPage({super.key, required this.token, required this.name});

  @override
  State<InstructorPage> createState() => _InstructorPageState();
}

class _InstructorPageState extends State<InstructorPage> {
  late final InstructorController _controller;
  int _tab = 0;

  @override
  void initState() {
    super.initState();
    _controller = InstructorController(token: widget.token);
    _controller.load();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _runWithFeedback(Future<String?> Function() action) async {
    try {
      final message = await action();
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
    final themeScope = ECUThemeScope.of(context);
    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) {
        final overview = _controller.overview;

        return Scaffold(
          appBar: AppBar(
            title: const Text('TA Dashboard'),
            actions: [
              IconButton(
                tooltip: themeScope.isDark ? 'Light mode' : 'Dark mode',
                onPressed: () => themeScope.setDarkMode(!themeScope.isDark),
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
            child: overview == null
                ? (_controller.error == null
                      ? const Center(child: CircularProgressIndicator())
                      : Center(child: Text(_controller.error!)))
                : _tab == 1
                ? InstructorOperationsTab(
                    token: widget.token,
                    overview: overview,
                  )
                : ListView(
                  padding: EdgeInsets.all(
                    MediaQuery.of(context).size.width < 600 ? 16 : 20,
                  ),
                  children: [
                    Text(
                      'Welcome, ${widget.name}',
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                    const SizedBox(height: 16),
                    RegistrationPeriodCard(
                      registrationOpen: overview.registrationOpen,
                      termStarted: overview.termStarted,
                      onSetPeriod: ({
                        required bool registrationOpen,
                        required bool termStarted,
                      }) => _runWithFeedback(() async {
                        await _controller.setPeriod(
                          registrationOpen: registrationOpen,
                          termStarted: termStarted,
                        );
                        return null;
                      }),
                    ),
                    const SizedBox(height: 16),
                    CohortRequestsSection(
                      cohortRequests: overview.cohortRequests,
                      onDecide: (requestId, approve) => _runWithFeedback(
                        () =>
                            _controller.decideCohortRequest(requestId, approve),
                      ),
                    ),
                    const SizedBox(height: 20),
                    GroupChangeRequestsSection(
                      changeRequests: overview.changeRequests,
                      onDecide: (requestId, approve) => _runWithFeedback(
                        () =>
                            _controller.decideChangeRequest(requestId, approve),
                      ),
                    ),
                    const SizedBox(height: 20),
                    GroupsCapacitySection(
                      groupedCourses: _controller.groupedCourses,
                      onSearchChanged: _controller.setGroupSearch,
                    ),
                    const SizedBox(height: 20),
                    StudentsFeeSection(
                      students: overview.students,
                      onChangeSemester: (studentId, semester) =>
                          _runWithFeedback(
                            () => _controller.changeStudentSemester(
                              studentId,
                              semester,
                            ),
                          ),
                    ),
                  ],
                ),
          ),
          bottomNavigationBar: NavigationBar(
            selectedIndex: _tab,
            onDestinationSelected: (i) => setState(() => _tab = i),
            destinations: const [
              NavigationDestination(
                icon: Icon(Icons.dashboard_outlined),
                label: 'Overview',
              ),
              NavigationDestination(
                icon: Icon(Icons.work_outline),
                label: 'TA Workspace',
              ),
            ],
          ),
        );
      },
    );
  }
}
