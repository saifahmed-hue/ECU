/// Typed representation of the instructor overview API response.
class InstructorOverview {
  final bool termStarted;
  final bool registrationOpen;
  final List<dynamic> cohortRequests;
  final List<dynamic> changeRequests;
  final List<dynamic> courses;
  final List<dynamic> students;

  const InstructorOverview({
    required this.termStarted,
    required this.registrationOpen,
    required this.cohortRequests,
    required this.changeRequests,
    required this.courses,
    required this.students,
  });

  factory InstructorOverview.fromJson(Map<String, dynamic> json) {
    return InstructorOverview(
      termStarted: json['termStarted'] == true,
      registrationOpen: json['registrationOpen'] == true,
      cohortRequests: (json['cohortRequests'] as List?) ?? const [],
      changeRequests: (json['changeRequests'] as List?) ?? const [],
      courses: (json['courses'] as List?) ?? const [],
      students: (json['students'] as List?) ?? const [],
    );
  }
}
