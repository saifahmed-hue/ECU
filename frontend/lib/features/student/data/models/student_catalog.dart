/// Typed representation of the student catalog API response.
class StudentCatalog {
  final List<dynamic> registrations;
  final List<dynamic> courses;
  final List<dynamic> courseResults;
  final List<dynamic> history;
  final List<dynamic> cohortRequests;
  final String? cohort;
  final int currentSemester;
  final bool canSelectSemester;
  final bool semesterSelectedThisTerm;
  final bool registrationOpen;
  final bool termStarted;

  const StudentCatalog({
    required this.registrations,
    required this.courses,
    required this.courseResults,
    required this.history,
    this.cohortRequests = const [],
    required this.cohort,
    required this.currentSemester,
    required this.canSelectSemester,
    required this.semesterSelectedThisTerm,
    required this.registrationOpen,
    required this.termStarted,
  });

  factory StudentCatalog.fromJson(Map<String, dynamic> json) {
    return StudentCatalog(
      registrations: (json['registrations'] as List?) ?? const [],
      courses: (json['courses'] as List?) ?? const [],
      courseResults: (json['courseResults'] as List?) ?? const [],
      history: (json['history'] as List?) ?? const [],
      cohortRequests: (json['cohortRequests'] as List?) ?? const [],
      cohort: json['cohort'] as String?,
      currentSemester: (json['currentSemester'] as int?) ?? 1,
      canSelectSemester: json['canSelectSemester'] == true,
      semesterSelectedThisTerm: json['semesterSelectedThisTerm'] == true,
      registrationOpen: json['registrationOpen'] == true,
      termStarted: json['termStarted'] == true,
    );
  }
}
