import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../app/config/app_config.dart';

/// Lightweight HTTP client for backend API communication.
class ApiClient {
  const ApiClient();

  String get baseUrl => AppConfig.apiBaseUrl;

  Future<Map<String, dynamic>> postUnauthenticated(
    String path,
    Map<String, dynamic> data, {
    String fallbackError = 'Unable to log in',
  }) async {
    final response = await http.post(
      Uri.parse('$baseUrl$path'),
      headers: const {'content-type': 'application/json'},
      body: jsonEncode(data),
    );
    return _decodeOrThrow(response, fallbackError);
  }

  Future<Map<String, dynamic>> get(
    String path,
    String token, {
    String fallbackError = 'Unable to load data',
  }) async {
    final response = await http.get(
      Uri.parse('$baseUrl$path'),
      headers: {'authorization': 'Bearer $token'},
    );
    return _decodeOrThrow(response, fallbackError);
  }

  Future<Map<String, dynamic>> post(
    String path,
    String token,
    Map<String, dynamic> data, {
    String fallbackError = 'Unable to complete request',
  }) async {
    final response = await http.post(
      Uri.parse('$baseUrl$path'),
      headers: {
        'authorization': 'Bearer $token',
        'content-type': 'application/json',
      },
      body: jsonEncode(data),
    );
    return _decodeOrThrow(response, fallbackError);
  }

  Future<String> getText(
    String path,
    String token, {
    String fallbackError = 'Unable to load data',
  }) async {
    final response = await http.get(
      Uri.parse('$baseUrl$path'),
      headers: {'authorization': 'Bearer $token'},
    );
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception(fallbackError);
    }
    return response.body;
  }

  Map<String, dynamic> _decodeOrThrow(
    http.Response response,
    String fallbackError,
  ) {
    final body = jsonDecode(response.body) as Map<String, dynamic>;
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception(body['error'] ?? fallbackError);
    }
    return body;
  }

  /// Extracts a clean user-facing message from an exception.
  static String formatError(Object error) {
    return error.toString().replaceFirst('Exception: ', '');
  }
}
