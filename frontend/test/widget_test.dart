import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/app/app.dart';
import 'package:frontend/features/student/data/models/student_catalog.dart';
import 'package:frontend/features/student/presentation/widgets/student_history_tab.dart';
import 'package:frontend/shared/widgets/weekly_schedule_table.dart';

void main() {
  testWidgets('shows ECU login screen', (WidgetTester tester) async {
    await tester.pumpWidget(const ECUApp());
    expect(find.text('Welcome back'), findsOneWidget);
    expect(find.text('Sign In'), findsOneWidget);
  });

  testWidgets('login layout fits mobile, landscape, and laptop widths', (
    WidgetTester tester,
  ) async {
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    tester.view.devicePixelRatio = 1;

    for (final size in [
      const Size(360, 640),
      const Size(844, 390),
      const Size(1280, 800),
    ]) {
      tester.view.physicalSize = size;
      await tester.pumpWidget(const ECUApp());
      await tester.pumpAndSettle();

      expect(find.text('Welcome back'), findsOneWidget);
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('group timetable shows all five weekdays', (
    WidgetTester tester,
  ) async {
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: WeeklyScheduleTable(
            registrations: const [
              {
                'code': 'CS101',
                'name': 'Programming',
                'group_name': 'A1',
                'day': 'Tuesday',
                'start_time': '10:30',
                'end_time': '12:30',
                'room': 'A-101',
              },
            ],
          ),
        ),
      ),
    );

    for (final day in [
      'Sunday',
      'Monday',
      'Tuesday',
      'Wednesday',
      'Thursday',
    ]) {
      expect(find.text(day), findsOneWidget);
    }
    final dayHeader = tester.getTopLeft(find.text('DAY'));
    final sundayRow = tester.getTopLeft(find.text('Sunday'));
    final firstPeriod = tester.getTopLeft(find.text('8:30 – 10:30'));
    expect(dayHeader.dx, lessThan(firstPeriod.dx));
    expect(sundayRow.dx, lessThan(firstPeriod.dx));
    expect(firstPeriod.dy, lessThan(sundayRow.dy));
    expect(find.text('CS101 · Programming'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('student history tab groups completed courses by semester', (
    WidgetTester tester,
  ) async {
    const catalog = StudentCatalog(
      registrations: [],
      courses: [],
      courseResults: [
        {
          'code': 'CS101',
          'name': 'Programming Fundamentals',
          'level': 1,
          'semester': 1,
          'status': 'passed',
        },
        {
          'code': 'CS107',
          'name': 'Object-Oriented Programming',
          'level': 1,
          'semester': 2,
          'status': 'failed',
        },
      ],
      history: [],
      cohort: 'Group A1',
      currentSemester: 3,
      canSelectSemester: false,
      semesterSelectedThisTerm: true,
      registrationOpen: true,
      termStarted: false,
    );

    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: StudentHistoryTab(catalog: catalog)),
      ),
    );

    expect(find.text('Completed Courses'), findsOneWidget);
    expect(find.text('Semester 1'), findsOneWidget);
    expect(find.text('Semester 2'), findsOneWidget);
    expect(find.text('Programming Fundamentals'), findsOneWidget);
    expect(find.text('Passed'), findsOneWidget);
    expect(find.text('Needs Retake'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
