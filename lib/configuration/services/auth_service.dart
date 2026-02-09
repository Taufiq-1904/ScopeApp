import '../models/auth.dart';

abstract class AuthService {
  Future<AuthSession> login({
    required String username,
    required String password,
  });
}

class MockAuthService implements AuthService {
  @override
  Future<AuthSession> login({
    required String username,
    required String password,
  }) async {
    final normalized = username.trim().toLowerCase();
    final role = normalized.contains('admin') ? UserRole.admin : UserRole.viewer;

    return AuthSession(
      accessToken: 'mock-jwt-token',
      username: username.trim(),
      role: role,
    );
  }
}
