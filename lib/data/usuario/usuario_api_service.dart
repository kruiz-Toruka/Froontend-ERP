import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';

import '../../core/config/api_config.dart';
import '../../domain/usuario/crear_usuario.dart';
import '../../domain/usuario/perfil_usuario.dart';
import '../../domain/usuario/usuario_lista.dart';

class UsuarioApiException implements Exception {
  const UsuarioApiException({
    required this.statusCode,
    this.error,
    this.errors = const [],
  });

  final int statusCode;
  final String? error;
  final List<String> errors;

  @override
  String toString() => error ?? 'Error HTTP $statusCode';
}

class UsuarioApiService {
  UsuarioApiService({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  Future<String?> obtenerUrlFoto({
    required String accessToken,
    String? usuarioId,
  }) async {
    final ruta = usuarioId == null
        ? 'perfil/foto'
        : '${Uri.encodeComponent(usuarioId)}/foto';
    final response = await _client
        .get(
          Uri.parse('${ApiConfig.baseUrl}/api/usuario/$ruta'),
          headers: {
            'Authorization': 'Bearer $accessToken',
            'Accept': 'application/json',
          },
        )
        .timeout(const Duration(seconds: 20));
    if (response.statusCode == 404) return null;
    if (response.statusCode != 200) {
      final data = _decodeResponse(response.bodyBytes);
      throw UsuarioApiException(
        statusCode: response.statusCode,
        error: data['error']?.toString(),
      );
    }
    final data = jsonDecode(utf8.decode(response.bodyBytes));
    if (data is! Map<String, dynamic> ||
        data['urlTemporal'] is! String ||
        (data['urlTemporal'] as String).isEmpty) {
      throw const FormatException('Respuesta de foto inválida.');
    }
    return data['urlTemporal'] as String;
  }

  Future<({String blobName, String urlTemporal})> subirFoto({
    required String accessToken,
    required String nombreArchivo,
    required Uint8List bytes,
    required String tipoContenido,
    String? usuarioId,
  }) async {
    final ruta = usuarioId == null
        ? 'perfil/foto'
        : '${Uri.encodeComponent(usuarioId)}/foto';
    final request = http.MultipartRequest(
      'POST',
      Uri.parse('${ApiConfig.baseUrl}/api/usuario/$ruta'),
    );
    request.headers['Authorization'] = 'Bearer $accessToken';
    request.headers['Accept'] = 'application/json';
    request.files.add(
      http.MultipartFile.fromBytes(
        'archivo',
        bytes,
        filename: nombreArchivo,
        contentType: MediaType.parse(tipoContenido),
      ),
    );
    final response = await http.Response.fromStream(
      await _client.send(request).timeout(const Duration(seconds: 30)),
    ).timeout(const Duration(seconds: 30));
    if (response.statusCode != 200) {
      final data = _decodeResponse(response.bodyBytes);
      throw UsuarioApiException(
        statusCode: response.statusCode,
        error: data['error']?.toString(),
      );
    }
    final data = jsonDecode(utf8.decode(response.bodyBytes));
    if (data is! Map<String, dynamic> ||
        data['urlTemporal'] is! String ||
        (data['urlTemporal'] as String).isEmpty ||
        data['blobName'] is! String ||
        (data['blobName'] as String).isEmpty) {
      throw const FormatException('Respuesta de foto inválida.');
    }
    return (
      blobName: data['blobName'] as String,
      urlTemporal: data['urlTemporal'] as String,
    );
  }

  Future<List<UsuarioLista>> listar({required String accessToken}) async {
    final response = await _client
        .get(
          Uri.parse('${ApiConfig.baseUrl}/api/usuario/usuarios'),
          headers: {
            'Authorization': 'Bearer $accessToken',
            'Accept': 'application/json',
          },
        )
        .timeout(const Duration(seconds: 20));

    if (response.statusCode == 200) {
      final decoded = jsonDecode(utf8.decode(response.bodyBytes));
      return (decoded as List<dynamic>)
          .map((item) => UsuarioLista.fromJson(item as Map<String, dynamic>))
          .toList();
    }
    throw UsuarioApiException(
      statusCode: response.statusCode,
      error: response.statusCode == 403
          ? 'No tienes permiso para ver los usuarios.'
          : response.statusCode == 401
          ? 'Tu sesión expiró. Inicia sesión nuevamente.'
          : null,
    );
  }

  Future<PerfilUsuario> obtenerPerfil({required String accessToken}) async {
    final response = await _client
        .get(
          Uri.parse('${ApiConfig.baseUrl}/api/usuario/perfil'),
          headers: {
            'Authorization': 'Bearer $accessToken',
            'Accept': 'application/json',
          },
        )
        .timeout(const Duration(seconds: 20));

    if (response.statusCode == 200) {
      return PerfilUsuario.fromJson(_decodeResponse(response.bodyBytes));
    }
    throw UsuarioApiException(
      statusCode: response.statusCode,
      error: response.statusCode == 401
          ? 'Tu sesión expiró. Inicia sesión nuevamente.'
          : response.statusCode == 404
          ? 'No se encontró tu perfil.'
          : null,
    );
  }

  Future<UsuarioCreado> crear({
    required String accessToken,
    required CrearUsuarioRequest request,
  }) async {
    final response = await _client
        .post(
          Uri.parse('${ApiConfig.baseUrl}/api/usuario/crear'),
          headers: {
            'Authorization': 'Bearer $accessToken',
            'Content-Type': 'application/json',
            'Accept': 'application/json',
          },
          body: jsonEncode(request.toJson()),
        )
        .timeout(const Duration(seconds: 20));

    final data = _decodeResponse(response.bodyBytes);
    if (response.statusCode == 201) {
      return UsuarioCreado.fromJson(data);
    }

    final errors = (data['errors'] as List<dynamic>? ?? const [])
        .map((error) => error.toString())
        .toList();
    throw UsuarioApiException(
      statusCode: response.statusCode,
      error: data['error']?.toString(),
      errors: errors,
    );
  }

  Future<UsuarioCreado> actualizar({
    required String accessToken,
    required String id,
    required ActualizarUsuarioRequest request,
  }) async {
    final response = await _client
        .patch(
          Uri.parse('${ApiConfig.baseUrl}/api/usuario/actualizar/$id'),
          headers: {
            'Authorization': 'Bearer $accessToken',
            'Content-Type': 'application/json-patch+json',
            'Accept': 'application/json',
          },
          body: jsonEncode(request.toPatchOperations()),
        )
        .timeout(const Duration(seconds: 20));

    final data = _decodeResponse(response.bodyBytes);
    if (response.statusCode == 200) {
      return UsuarioCreado.fromJson(data);
    }

    final errors = (data['errors'] as List<dynamic>? ?? const [])
        .map((error) => error.toString())
        .toList();
    throw UsuarioApiException(
      statusCode: response.statusCode,
      error: data['error']?.toString(),
      errors: errors,
    );
  }

  Future<UsuarioCreado> cambiarRoles({
    required String accessToken,
    required String id,
    required CambiarRolesRequest request,
  }) async {
    final response = await _client
        .put(
          Uri.parse('${ApiConfig.baseUrl}/api/usuario/$id/roles'),
          headers: {
            'Authorization': 'Bearer $accessToken',
            'Content-Type': 'application/json',
            'Accept': 'application/json',
          },
          body: jsonEncode(request.toJson()),
        )
        .timeout(const Duration(seconds: 20));

    final data = _decodeResponse(response.bodyBytes);
    if (response.statusCode == 200) {
      return UsuarioCreado.fromJson(data);
    }

    final errors = (data['errors'] as List<dynamic>? ?? const [])
        .map((error) => error.toString())
        .toList();
    throw UsuarioApiException(
      statusCode: response.statusCode,
      error: data['error']?.toString(),
      errors: errors,
    );
  }

  Map<String, dynamic> _decodeResponse(List<int> bytes) {
    try {
      return jsonDecode(utf8.decode(bytes)) as Map<String, dynamic>;
    } catch (_) {
      return const {};
    }
  }

  void close() => _client.close();
}
