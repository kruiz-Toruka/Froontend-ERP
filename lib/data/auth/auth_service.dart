import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;

import '../../core/config/api_config.dart';

export '../../domain/auth/auth_session.dart';

class AuthTokens {
  const AuthTokens({
    required this.accessToken,
    required this.refreshToken,
    required this.sessionId,
    required this.debeCambiarContrasena,
    this.accessTokenExpiresAtUtc,
    this.refreshTokenExpiresAtUtc,
  });

  final String accessToken;
  final String refreshToken;
  final String sessionId;
  final bool debeCambiarContrasena;
  final DateTime? accessTokenExpiresAtUtc;
  final DateTime? refreshTokenExpiresAtUtc;
}

class AuthService {
  AuthService({FlutterSecureStorage? storage})
    : _storage = storage ?? const FlutterSecureStorage();

  final FlutterSecureStorage _storage;

  static const _accessKey = 'toruka_access_token';
  static const _refreshKey = 'toruka_refresh_token';
  static const _sessionKey = 'toruka_session_id';
  static const _rememberKey = 'toruka_remember_session';

  String get apiBaseUrl {
    return ApiConfig.baseUrl;
  }

  Future<AuthTokens> login({
    required String email,
    required String password,
    required bool rememberSession,
  }) async {
    final response = await http
        .post(
          Uri.parse('$apiBaseUrl/api/auth/login'),
          headers: const {'Content-Type': 'application/json'},
          body: jsonEncode({
            'email': email.trim(),
            'password': password,
            'deviceName': kIsWeb
                ? 'Web'
                : (Platform.isWindows ? 'Windows' : 'Android'),
            'platform': kIsWeb
                ? 'web'
                : (Platform.isWindows ? 'windows' : 'android'),
            'recordarSesion': rememberSession,
          }),
        )
        .timeout(const Duration(seconds: 15));

    if (response.statusCode != 200) {
      throw AuthHttpException(response.statusCode);
    }

    final data =
        jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
    final tokens = AuthTokens(
      accessToken: (data['accessToken'] ?? data['AccessToken']).toString(),
      refreshToken: (data['refreshToken'] ?? data['RefreshToken']).toString(),
      sessionId: (data['sessionId'] ?? data['SessionId']).toString(),
      debeCambiarContrasena:
          (data['debeCambiarContrasena'] ??
              data['DebeCambiarContrasena'] ??
              false) ==
          true,
      accessTokenExpiresAtUtc: _parseUtc(
        data['accessTokenExpiresAtUtc'] ?? data['AccessTokenExpiresAtUtc'],
      ),
      refreshTokenExpiresAtUtc: _parseUtc(
        data['refreshTokenExpiresAtUtc'] ?? data['RefreshTokenExpiresAtUtc'],
      ),
    );
    await saveTokens(tokens, rememberSession: rememberSession);
    return tokens;
  }

  Future<void> saveTokens(
    AuthTokens tokens, {
    required bool rememberSession,
  }) async {
    if (!rememberSession) {
      await clearSession();
      return;
    }
    await _storage.write(key: _accessKey, value: tokens.accessToken);
    await _storage.write(key: _refreshKey, value: tokens.refreshToken);
    await _storage.write(key: _sessionKey, value: tokens.sessionId);
    await _storage.write(key: _rememberKey, value: 'true');
  }

  Future<AuthTokens?> restoreSession() async {
    final remembered = await _storage.read(key: _rememberKey);
    if (remembered != 'true') return null;
    final accessToken = await _storage.read(key: _accessKey);
    final refreshToken = await _storage.read(key: _refreshKey);
    final sessionId = await _storage.read(key: _sessionKey);
    if (accessToken == null || refreshToken == null || sessionId == null) {
      return null;
    }
    return AuthTokens(
      accessToken: accessToken,
      refreshToken: refreshToken,
      sessionId: sessionId,
      debeCambiarContrasena: false,
    );
  }

  Future<AuthTokens?> refresh(String refreshToken) async {
    final response = await http
        .post(
          Uri.parse('$apiBaseUrl/api/auth/refresh'),
          headers: const {'Content-Type': 'application/json'},
          body: jsonEncode({'refreshToken': refreshToken}),
        )
        .timeout(const Duration(seconds: 15));
    if (response.statusCode != 200) return null;
    final data =
        jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
    final tokens = AuthTokens(
      accessToken: (data['accessToken'] ?? data['AccessToken']).toString(),
      refreshToken: (data['refreshToken'] ?? data['RefreshToken']).toString(),
      sessionId: (data['sessionId'] ?? data['SessionId']).toString(),
      debeCambiarContrasena:
          (data['debeCambiarContrasena'] ??
              data['DebeCambiarContrasena'] ??
              false) ==
          true,
      accessTokenExpiresAtUtc: _parseUtc(
        data['accessTokenExpiresAtUtc'] ?? data['AccessTokenExpiresAtUtc'],
      ),
      refreshTokenExpiresAtUtc: _parseUtc(
        data['refreshTokenExpiresAtUtc'] ?? data['RefreshTokenExpiresAtUtc'],
      ),
    );
    final remembered = await _storage.read(key: _rememberKey);
    await saveTokens(tokens, rememberSession: remembered == 'true');
    return tokens;
  }

  Future<bool> logout(String accessToken) async {
    final response = await http
        .post(
          Uri.parse('$apiBaseUrl/api/auth/logout'),
          headers: {
            'Authorization': 'Bearer $accessToken',
            'Accept': 'application/json',
          },
        )
        .timeout(const Duration(seconds: 15));
    await clearSession();
    return response.statusCode == 204;
  }

  Future<String> forgotPassword(String email) async {
    final response = await http
        .post(
          Uri.parse('$apiBaseUrl/api/auth/forgot-password'),
          headers: const {'Content-Type': 'application/json'},
          body: jsonEncode({'email': email.trim()}),
        )
        .timeout(const Duration(seconds: 15));
    final data = _decodeBody(response.bodyBytes);
    if (response.statusCode == 200) {
      return data['message']?.toString() ??
          'Si el correo existe, recibirá instrucciones.';
    }
    throw AuthHttpException(response.statusCode);
  }

  Future<String> resetPassword({
    required String email,
    required String token,
    required String newPassword,
  }) async {
    final response = await http
        .post(
          Uri.parse('$apiBaseUrl/api/auth/reset-password'),
          headers: const {'Content-Type': 'application/json'},
          body: jsonEncode({
            'email': email.trim(),
            'token': token,
            'newPassword': newPassword,
          }),
        )
        .timeout(const Duration(seconds: 15));
    final data = _decodeBody(response.bodyBytes);
    if (response.statusCode == 200) {
      return data['message']?.toString() ??
          'Contraseña restablecida correctamente.';
    }
    if (data['error'] != null) {
      throw AuthHttpException.message(data['error'].toString());
    }
    throw AuthHttpException(response.statusCode);
  }

  Future<String> changePassword({
    required String accessToken,
    required String currentPassword,
    required String newPassword,
  }) async {
    final response = await http
        .post(
          Uri.parse('$apiBaseUrl/api/auth/change-password'),
          headers: {
            'Authorization': 'Bearer $accessToken',
            'Content-Type': 'application/json',
          },
          body: jsonEncode({
            'currentPassword': currentPassword,
            'newPassword': newPassword,
          }),
        )
        .timeout(const Duration(seconds: 15));
    final data = _decodeBody(response.bodyBytes);
    if (response.statusCode == 200) {
      return data['message']?.toString() ??
          'Contraseña cambiada correctamente.';
    }
    if (data['errors'] is List) {
      throw AuthHttpException.message((data['errors'] as List).join('\n'));
    }
    throw AuthHttpException(response.statusCode);
  }

  Future<void> clearSession() async {
    await _storage.delete(key: _accessKey);
    await _storage.delete(key: _refreshKey);
    await _storage.delete(key: _sessionKey);
    await _storage.delete(key: _rememberKey);
  }

  Map<String, dynamic> _decodeBody(List<int> bytes) {
    try {
      return jsonDecode(utf8.decode(bytes)) as Map<String, dynamic>;
    } catch (_) {
      return const {};
    }
  }

  DateTime? _parseUtc(dynamic value) {
    if (value is String) return DateTime.tryParse(value)?.toUtc();
    return null;
  }
}

class AuthHttpException implements Exception {
  const AuthHttpException(this.statusCode) : messageText = null;
  const AuthHttpException.message(this.messageText) : statusCode = null;

  final int? statusCode;
  final String? messageText;

  @override
  String toString() =>
      messageText ??
      (statusCode == 401
          ? 'Correo o contraseña incorrectos.'
          : 'La solicitud no pudo completarse.');
}
