import 'package:flutter/foundation.dart';

import '../../../../core/network/api_client.dart';
import '../../data/models/student_catalog.dart';
import '../../data/repositories/student_repository.dart';

/// Manages student registration state, cohort previewing, and actions.
class StudentController extends ChangeNotifier {
  final String token;
  final StudentRepository _repository;

  StudentController({
    required this.token,
    StudentRepository repository = const StudentRepository(),
  }) : _repository = repository;

  StudentCatalog? _catalog;
  String? _error;
  bool _loading = true;
  int _tab = 0;
  bool _hasLoadedCatalog = false;
  int _semester = 1;
  bool _changeCohortMode = false;
  bool _registrationOpen = false;
  bool _termStarted = false;
  String? _previewCohort;
  String _selectedGroupLetter = 'A';
  int? _selectedGroupNumber;

  StudentCatalog? get catalog => _catalog;
  String? get error => _error;
  bool get loading => _loading;
  int get tab => _tab;
  int get semester => _semester;
  bool get changeCohortMode => _changeCohortMode;
  bool get registrationOpen => _registrationOpen;
  bool get termStarted => _termStarted;
  String? get previewCohort => _previewCohort;
  String get selectedGroupLetter => _selectedGroupLetter;
  int? get selectedGroupNumber => _selectedGroupNumber;

  int get registrationsCount => _catalog?.registrations.length ?? 0;

  void setTab(int value) {
    if (_tab == value) return;
    _tab = value;
    notifyListeners();
  }

  void enterChangeCohortMode(String selectedCohort) {
    _changeCohortMode = true;
    _previewCohort = selectedCohort;
    final code = selectedCohort.replaceFirst('Group ', '');
    _selectedGroupLetter = code.substring(0, 1);
    _selectedGroupNumber = int.parse(code.substring(1));
    notifyListeners();
  }

  void exitChangeCohortMode() {
    _changeCohortMode = false;
    _previewCohort = null;
    _selectedGroupNumber = null;
    notifyListeners();
  }

  void selectGroupLetter(String letter) {
    _selectedGroupLetter = letter;
    _selectedGroupNumber = null;
    _previewCohort = null;
    notifyListeners();
  }

  void selectGroupNumber(int number) {
    _selectedGroupNumber = number;
    _previewCohort = 'Group $_selectedGroupLetter$number';
    notifyListeners();
  }

  Future<void> load({int? previewSemester}) async {
    _loading = true;
    _error = null;
    notifyListeners();

    try {
      final result = await _repository.fetchCatalog(
        token: token,
        previewSemester: previewSemester,
      );
      _catalog = result;
      _registrationOpen = result.registrationOpen;
      _termStarted = result.termStarted;
      _semester = previewSemester ?? result.currentSemester;
      if (!_hasLoadedCatalog) {
        _tab = 0;
        _hasLoadedCatalog = true;
      }
      final cohort = result.cohort ?? result.suggestedCohort;
      if (result.canSelectSemester && cohort != null && !_changeCohortMode) {
        _previewCohort = cohort;
        final code = cohort.replaceFirst('Group ', '');
        _selectedGroupLetter = code.substring(0, 1);
        _selectedGroupNumber = int.parse(code.substring(1));
      } else if (!result.canSelectSemester) {
        _previewCohort = null;
      }
    } catch (e) {
      _error = ApiClient.formatError(e);
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  Future<String?> selectCohort(String cohort) async {
    try {
      await _repository.selectCohort(
        token: token,
        semester: _semester,
        cohort: cohort,
      );
      await load();
      _tab = 0;
      _changeCohortMode = false;
      _previewCohort = null;
      notifyListeners();
      return '$cohort timetable selected';
    } catch (e) {
      throw Exception(ApiClient.formatError(e));
    }
  }

  Future<String?> requestCohortChange(String cohort, String reason) async {
    try {
      await _repository.requestCohortChange(
        token: token,
        semester: _semester,
        cohort: cohort,
        reason: reason,
      );
      await load();
      _changeCohortMode = false;
      _previewCohort = null;
      notifyListeners();
      return 'Group change request sent';
    } catch (e) {
      throw Exception(ApiClient.formatError(e));
    }
  }

  Future<String?> registerCourseGroup(int courseId, int groupId) async {
    try {
      await _repository.registerCourseGroup(
        token: token,
        courseId: courseId,
        groupId: groupId,
      );
      await load();
      return 'Course group updated';
    } catch (e) {
      throw Exception(ApiClient.formatError(e));
    }
  }
}
