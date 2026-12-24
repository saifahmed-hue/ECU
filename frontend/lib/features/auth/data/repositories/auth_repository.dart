import 'package:shared_preferences/shared_preferences.dart';

import '../../../../core/network/api_client.dart';
import '../models/auth_result.dart';

/// Handles authentication API calls and token persistence.
class AuthRepository {
  final ApiClient _apiClient;

  const AuthRepository({ApiClient apiClient = const ApiClient()})
    : _apiClient = apiClient;

  Future<AuthResult> login({
    required String nationalId,
    required String password,
  }) async {
    final response = await _apiClient.postUnauthenticated(
      '/api/auth/login',
      {'nationalId': nationalId, 'password': password},
      fallbackError: 'Unable to log in',
    );
    final result = AuthResult.fromJson(response);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('token', result.token);
    return result;
  }
}
