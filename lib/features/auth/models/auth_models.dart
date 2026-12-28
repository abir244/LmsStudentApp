class UserModel {
  const UserModel({
    required this.id,
    required this.email,
    required this.name,
    required this.role,
  });

  final String id;
  final String email;
  final String name;
  final String role;

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id: (json['id'] ?? '').toString(),
      email: (json['email'] ?? '').toString(),
      name: (json['name'] ?? json['fullName'] ?? json['email'] ?? 'Student')
          .toString(),
      role: (json['role'] ?? 'student').toString(),
    );
  }
}

class AuthSession {
  const AuthSession({
    required this.accessToken,
    required this.refreshToken,
    required this.user,
  });

  final String accessToken;
  final String refreshToken;
  final UserModel user;

  factory AuthSession.fromJson(Map<String, dynamic> json) {
    final userJson = json['user'] is Map<String, dynamic>
        ? json['user'] as Map<String, dynamic>
        : <String, dynamic>{};

    return AuthSession(
      accessToken: (json['accessToken'] ?? '').toString(),
      refreshToken: (json['refreshToken'] ?? '').toString(),
      user: UserModel.fromJson(userJson),
    );
  }
}

class AuthState {
  const AuthState({
    required this.isAuthenticated,
    this.user,
    this.errorMessage,
    this.fieldErrors = const {},
  });

  const AuthState.unauthenticated({
    this.errorMessage,
    this.fieldErrors = const {},
  })  : isAuthenticated = false,
        user = null;

  const AuthState.authenticated(UserModel this.user)
      : isAuthenticated = true,
        errorMessage = null,
        fieldErrors = const {};

  final bool isAuthenticated;
  final UserModel? user;
  final String? errorMessage;
  final Map<String, String> fieldErrors;
}
