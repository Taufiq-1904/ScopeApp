enum UserRole {
  admin,
  viewer,
  user,
}

class AuthSession {
  final String accessToken;
  final String username;
  final UserRole role;

  const AuthSession({
    required this.accessToken,
    required this.username,
    required this.role,
  });
}
