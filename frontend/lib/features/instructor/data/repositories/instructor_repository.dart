import '../../../../core/network/api_client.dart';
import '../models/instructor_overview.dart';

/// Handles instructor dashboard API requests.
class InstructorRepository {
  final ApiClient _apiClient;

  const InstructorRepository({ApiClient apiClient = const ApiClient()})
    : _apiClient = apiClient;

  Future<InstructorOverview> fetchOverview(String token) async {
    final response = await _apiClient.get('/api/instructor/overview', token);
    return InstructorOverview.fromJson(response);
  }

  Future<void> decideChangeRequest({
    required String token,
    required int requestId,
    required bool approve,
  }) async {
    final action = approve ? 'approve' : 'reject';
    await _apiClient.post(
      '/api/instructor/change-request/$requestId/$action',
      token,
      const {},
    );
  }

  Future<void> decideCohortRequest({
    required String token,
    required int requestId,
    required bool approve,
  }) async {
    final action = approve ? 'approve' : 'reject';
    await _apiClient.post(
      '/api/instructor/cohort-change/$requestId/$action',
      token,
      const {},
    );
  }

  Future<void> setPeriod({
    required String token,
    required bool registrationOpen,
    required bool termStarted,
  }) async {
    await _apiClient.post('/api/instructor/period', token, {
      'registrationOpen': registrationOpen,
      'termStarted': termStarted,
    });
  }

  Future<void> changeStudentSemester({
    required String token,
    required int studentId,
    required int semester,
  }) async {
    await _apiClient.post(
      '/api/instructor/student/$studentId/semester',
      token,
      {'semester': semester},
    );
  }

  Future<Map<String, dynamic>> fetchGrades(String token, int courseId) =>
      _apiClient.get('/api/instructor/grades?courseId=$courseId', token);

  Future<void> saveGrade({
    required String token,
    required int studentId,
    required int courseId,
    required double coursework,
    required double practical,
    required double finalExam,
    String? status,
  }) async {
    await _apiClient.post('/api/instructor/grades', token, {
      'studentId': studentId,
      'courseId': courseId,
      'coursework': coursework,
      'practical': practical,
      'finalExam': finalExam,
      if (status != null) 'status': status,
    });
  }

  Future<void> recordAttendance({
    required String token,
    required int groupId,
    required String sessionDate,
    required List<Map<String, dynamic>> entries,
  }) async {
    await _apiClient.post('/api/instructor/attendance', token, {
      'groupId': groupId,
      'sessionDate': sessionDate,
      'entries': entries,
    });
  }

  Future<Map<String, dynamic>> fetchTeachingSchedule(String token) =>
      _apiClient.get('/api/instructor/teaching-schedule', token);

  Future<Map<String, dynamic>> fetchOfficeHours(String token) =>
      _apiClient.get('/api/office-hours', token);

  Future<void> createOfficeHour({
    required String token,
    required String day,
    required String startTime,
    required String endTime,
    required String room,
    int capacity = 3,
  }) async {
    await _apiClient.post('/api/instructor/office-hours', token, {
      'day': day,
      'startTime': startTime,
      'endTime': endTime,
      'room': room,
      'capacity': capacity,
    });
  }

  Future<void> decideOfficeHourBooking({
    required String token,
    required int bookingId,
    required bool approve,
  }) async {
    final action = approve ? 'approve' : 'reject';
    await _apiClient.post(
      '/api/instructor/office-hours/bookings/$bookingId/$action',
      token,
      const {},
    );
  }

  Future<Map<String, dynamic>> fetchRoster(String token, int groupId) =>
      _apiClient.get('/api/instructor/roster/$groupId', token);

  Future<String> fetchRosterCsv(String token, int groupId) =>
      _apiClient.getText('/api/instructor/roster/$groupId?format=csv', token);

  Future<Map<String, dynamic>> fetchStudentRequests(String token) =>
      _apiClient.get('/api/instructor/student-requests', token);

  Future<void> decideStudentRequest({
    required String token,
    required int requestId,
    required bool approve,
  }) async {
    final action = approve ? 'approve' : 'reject';
    await _apiClient.post(
      '/api/instructor/student-requests/$requestId/$action',
      token,
      const {},
    );
  }

  Future<Map<String, dynamic>> fetchExams(String token) =>
      _apiClient.get('/api/instructor/exams', token);

  Future<void> saveExam({
    required String token,
    required int courseId,
    required String examType,
    required String examDate,
    required String startTime,
    required String endTime,
    required String room,
  }) async {
    await _apiClient.post('/api/instructor/exams', token, {
      'courseId': courseId,
      'examType': examType,
      'examDate': examDate,
      'startTime': startTime,
      'endTime': endTime,
      'room': room,
    });
  }

  Future<Map<String, dynamic>> fetchProctoring(String token) =>
      _apiClient.get('/api/instructor/proctoring', token);

  Future<void> updateProctoringStatus({
    required String token,
    required int assignmentId,
    required String status,
    String notes = '',
  }) async {
    await _apiClient.post('/api/instructor/proctoring/$assignmentId/status', token, {
      'status': status,
      'notes': notes,
    });
  }

  Future<Map<String, dynamic>> fetchAdvising(String token) =>
      _apiClient.get('/api/instructor/advising', token);

  Future<void> addAdvisingNote({
    required String token,
    required int studentId,
    required String note,
    String recommendedCourses = '',
  }) async {
    await _apiClient.post('/api/instructor/advising/$studentId', token, {
      'note': note,
      'recommendedCourses': recommendedCourses,
    });
  }
}
