import 'dart:convert';

class AuthSession {
  const AuthSession({
    required this.accessToken,
    required this.refreshToken,
    required this.sessionId,
    required this.roles,
    required this.name,
    required this.email,
    required this.debeCambiarContrasena,
    this.accessTokenExpiresAtUtc,
    this.refreshTokenExpiresAtUtc,
  });

  final String accessToken;
  final String refreshToken;
  final String sessionId;
  final List<String> roles;
  final String name;
  final String email;
  final bool debeCambiarContrasena;
  final DateTime? accessTokenExpiresAtUtc;
  final DateTime? refreshTokenExpiresAtUtc;

  AuthSession copyWith({
    String? accessToken,
    String? refreshToken,
    bool? debeCambiarContrasena,
    DateTime? accessTokenExpiresAtUtc,
    DateTime? refreshTokenExpiresAtUtc,
  }) {
    return AuthSession(
      accessToken: accessToken ?? this.accessToken,
      refreshToken: refreshToken ?? this.refreshToken,
      sessionId: sessionId,
      roles: roles,
      name: name,
      email: email,
      debeCambiarContrasena:
          debeCambiarContrasena ?? this.debeCambiarContrasena,
      accessTokenExpiresAtUtc:
          accessTokenExpiresAtUtc ?? this.accessTokenExpiresAtUtc,
      refreshTokenExpiresAtUtc:
          refreshTokenExpiresAtUtc ?? this.refreshTokenExpiresAtUtc,
    );
  }

  factory AuthSession.fromAccessToken({
    required String accessToken,
    required String refreshToken,
    required String sessionId,
    bool debeCambiarContrasena = false,
    DateTime? accessTokenExpiresAtUtc,
    DateTime? refreshTokenExpiresAtUtc,
  }) {
    final parts = accessToken.split('.');
    Map<String, dynamic> claims = const {};
    if (parts.length == 3) {
      var payload = parts[1].replaceAll('-', '+').replaceAll('_', '/');
      payload = payload.padRight(
        payload.length + ((4 - payload.length % 4) % 4),
        '=',
      );
      claims = jsonDecode(
        utf8.decode(base64Decode(payload)),
      ) as Map<String, dynamic>;
    }

    final rawRoles = claims['rol'];
    final roles = rawRoles is List
        ? rawRoles.map((role) => role.toString()).toList()
        : rawRoles is String
        ? <String>[rawRoles]
        : <String>[];

    DateTime? expiresAtUtc;
    final exp = claims['exp'];
    if (exp is int) {
      expiresAtUtc = DateTime.fromMillisecondsSinceEpoch(
        exp * 1000,
        isUtc: true,
      );
    } else if (exp is String) {
      final seconds = int.tryParse(exp);
      if (seconds != null) {
        expiresAtUtc = DateTime.fromMillisecondsSinceEpoch(
          seconds * 1000,
          isUtc: true,
        );
      }
    }

    return AuthSession(
      accessToken: accessToken,
      refreshToken: refreshToken,
      sessionId: sessionId,
      roles: roles,
      name:
          (claims['http://schemas.xmlsoap.org/ws/2005/05/identity/claims/name'] ??
                  'Usuario TORUKA')
              .toString(),
      email:
          (claims['http://schemas.xmlsoap.org/ws/2005/05/identity/claims/emailaddress'] ??
                  '')
              .toString(),
      debeCambiarContrasena: debeCambiarContrasena,
      accessTokenExpiresAtUtc: accessTokenExpiresAtUtc ?? expiresAtUtc,
      refreshTokenExpiresAtUtc: refreshTokenExpiresAtUtc,
    );
  }

  bool hasRole(String role) =>
      roles.any((item) => item.toLowerCase() == role.toLowerCase());

  String get primaryRole {
    for (final role in const [
      'Gerencia',
      'Administracion',
      'Recepcion',
      'Tasador',
      'Revisor',
      'Firmante',
      'Desarrollador',
    ]) {
      if (hasRole(role)) return role;
    }
    return roles.isEmpty ? 'Usuario' : roles.first;
  }
}
