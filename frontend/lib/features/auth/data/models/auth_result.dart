/// Response payload returned by the authentication endpoint.
class AuthResult {
  final String token;
  final Map<String, dynamic> user;

  const AuthResult({required this.token, required this.user});

  factory AuthResult.fromJson(Map<String, dynamic> json) {
    return AuthResult(
      token: json['token'] as String,
      user: json['user'] as Map<String, dynamic>,
    );
  }
}
