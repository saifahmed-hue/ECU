import 'package:flutter/foundation.dart';

import '../../../../core/network/api_client.dart';
import '../../data/models/auth_result.dart';
import '../../data/repositories/auth_repository.dart';

/// Manages login form state and authentication submission.
class LoginController extends ChangeNotifier {
  final AuthRepository _authRepository;

  LoginController({AuthRepository authRepository = const AuthRepository()})
    : _authRepository = authRepository;

  bool _loading = false;
  bool _obscurePassword = true;
  String? _error;

  bool get loading => _loading;
  bool get obscurePassword => _obscurePassword;
  String? get error => _error;

  void togglePasswordVisibility() {
    _obscurePassword = !_obscurePassword;
    notifyListeners();
  }

  Future<AuthResult?> submit({
    required String nationalId,
    required String password,
    String? expectedRole,
  }) async {
    _loading = true;
    _error = null;
    notifyListeners();

    try {
      final result = await _authRepository.login(
        nationalId: nationalId.trim(),
        password: password,
      );
      if (expectedRole != null && result.user['role'] != expectedRole) {
        _error = expectedRole == 'instructor'
            ? 'Please use the Student Login page for student accounts.'
            : 'Please use the TA Login page for TA accounts.';
        return null;
      }
      return result;
    } catch (e) {
      _error = ApiClient.formatError(e);
      return null;
    } finally {
      _loading = false;
      notifyListeners();
    }
  }
}
