import '../../../../core/network/api_client.dart';
import '../models/student_catalog.dart';

/// Handles student catalog, cohort selection, and cohort change requests.
class StudentRepository {
  final ApiClient _apiClient;

  const StudentRepository({ApiClient apiClient = const ApiClient()})
    : _apiClient = apiClient;

  Future<StudentCatalog> fetchCatalog({
    required String token,
    int? previewSemester,
  }) async {
    final path = previewSemester == null
        ? '/api/student/catalog'
        : '/api/student/catalog?semester=$previewSemester';
    final response = await _apiClient.get(path, token);
    return StudentCatalog.fromJson(response);
  }

  Future<void> selectCohort({
    required String token,
    required int semester,
    required String cohort,
  }) async {
    await _apiClient.post('/api/student/select-cohort', token, {
      'semester': semester,
      'cohort': cohort,
    });
  }

  Future<void> requestCohortChange({
    required String token,
    required int semester,
    required String cohort,
    required String reason,
  }) async {
    await _apiClient.post('/api/student/request-cohort-change', token, {
      'semester': semester,
      'cohort': cohort,
      'reason': reason,
    });
  }

  Future<void> registerCourseGroup({
    required String token,
    required int courseId,
    required int groupId,
  }) async {
    await _apiClient.post('/api/student/register', token, {
      'courseId': courseId,
      'groupId': groupId,
    });
  }

  Future<Map<String, dynamic>> fetchGrades(String token) =>
      _apiClient.get('/api/student/grades', token);

  Future<Map<String, dynamic>> fetchAttendance(String token) =>
      _apiClient.get('/api/student/attendance', token);

  Future<Map<String, dynamic>> fetchOfficeHours(String token) =>
      _apiClient.get('/api/office-hours', token);

  Future<void> bookOfficeHour({
    required String token,
    required int officeHourId,
    required String bookingDate,
    required String topic,
  }) async {
    await _apiClient.post('/api/student/office-hours/book', token, {
      'officeHourId': officeHourId,
      'bookingDate': bookingDate,
      'topic': topic,
    });
  }

  Future<Map<String, dynamic>> fetchRequests(String token) =>
      _apiClient.get('/api/student/requests', token);

  Future<void> submitRequest({
    required String token,
    required int courseId,
    required String requestType,
    String? sessionDate,
    required String reason,
  }) async {
    await _apiClient.post('/api/student/requests', token, {
      'courseId': courseId,
      'requestType': requestType,
      if (sessionDate != null && sessionDate.isNotEmpty) 'sessionDate': sessionDate,
      'reason': reason,
    });
  }

  Future<Map<String, dynamic>> fetchExams(String token) =>
      _apiClient.get('/api/student/exams', token);
}
