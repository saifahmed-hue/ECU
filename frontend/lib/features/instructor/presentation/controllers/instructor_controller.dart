import 'package:flutter/foundation.dart';

import '../../../../core/network/api_client.dart';
import '../../data/models/instructor_overview.dart';
import '../../data/repositories/instructor_repository.dart';

/// Manages instructor dashboard state, filtering, and approval actions.
class InstructorController extends ChangeNotifier {
  final String token;
  final InstructorRepository _repository;

  InstructorController({
    required this.token,
    InstructorRepository repository = const InstructorRepository(),
  }) : _repository = repository;

  InstructorOverview? _overview;
  String? _error;
  String _groupSearch = '';

  InstructorOverview? get overview => _overview;
  String? get error => _error;
  String get groupSearch => _groupSearch;

  void setGroupSearch(String value) {
    _groupSearch = value;
    notifyListeners();
  }

  Map<String, List<dynamic>> get groupedCourses {
    final grouped = <String, List<dynamic>>{};
    final query = _groupSearch.trim().toLowerCase();
    for (final group in _overview?.courses ?? const []) {
      final code = group['code'].toString();
      final name = group['name'].toString();
      final groupName = group['group_name'].toString();
      if (query.isNotEmpty &&
          !code.toLowerCase().contains(query) &&
          !name.toLowerCase().contains(query) &&
          !groupName.toLowerCase().contains(query)) {
        continue;
      }
      final key = '$code • $name';
      grouped.putIfAbsent(key, () => []).add(group);
    }
    return grouped;
  }

  Future<void> load() async {
    try {
      _overview = await _repository.fetchOverview(token);
      _error = null;
    } catch (e) {
      _error = ApiClient.formatError(e);
    }
    notifyListeners();
  }

  Future<String> decideChangeRequest(int requestId, bool approve) async {
    try {
      await _repository.decideChangeRequest(
        token: token,
        requestId: requestId,
        approve: approve,
      );
      await load();
      return approve ? 'Change request approved' : 'Change request rejected';
    } catch (e) {
      throw Exception(ApiClient.formatError(e));
    }
  }

  Future<String> decideCohortRequest(int requestId, bool approve) async {
    try {
      await _repository.decideCohortRequest(
        token: token,
        requestId: requestId,
        approve: approve,
      );
      await load();
      return approve ? 'Cohort change approved' : 'Cohort change rejected';
    } catch (e) {
      throw Exception(ApiClient.formatError(e));
    }
  }

  Future<void> setPeriod({
    required bool registrationOpen,
    required bool termStarted,
  }) async {
    try {
      await _repository.setPeriod(
        token: token,
        registrationOpen: registrationOpen,
        termStarted: termStarted,
      );
      await load();
    } catch (e) {
      throw Exception(ApiClient.formatError(e));
    }
  }

  Future<String> changeStudentSemester(int studentId, int semester) async {
    try {
      await _repository.changeStudentSemester(
        token: token,
        studentId: studentId,
        semester: semester,
      );
      await load();
      return 'Student semester changed to $semester';
    } catch (e) {
      throw Exception(ApiClient.formatError(e));
    }
  }
}
