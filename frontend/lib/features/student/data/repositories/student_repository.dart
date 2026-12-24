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
}
