import '../../domain/entities/auth_session.dart';

class AuthSessionModel extends AuthSession {
  const AuthSessionModel({
    required super.access,
    required super.refresh,
    super.email,
  });

  factory AuthSessionModel.fromMap(Map<String, Object?> map) {
    return AuthSessionModel(
      access: map['access'] as String? ?? '',
      refresh: map['refresh'] as String? ?? '',
      email: map['email'] as String?,
    );
  }

  Map<String, Object?> toMap() => {
        'access': access,
        'refresh': refresh,
        'email': email,
      };

  AuthSession toEntity() => AuthSession(
        access: access,
        refresh: refresh,
        email: email,
      );
}
