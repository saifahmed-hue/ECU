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
}
