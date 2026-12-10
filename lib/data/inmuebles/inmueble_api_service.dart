import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../core/config/api_config.dart';
import '../../domain/enums.dart';
import '../../domain/inmuebles/inmueble.dart';
import '../expedientes/bandeja_revision_api_service.dart';

class InmuebleApiException implements Exception {
  const InmuebleApiException(this.statusCode, this.message);

  final int statusCode;
  final String message;

  @override
  String toString() => message;
}

enum FiltroEstadoInmueble {
  activos(1, 'Activos'),
  archivados(2, 'Archivados'),
  todos(3, 'Todos');

  const FiltroEstadoInmueble(this.value, this.label);
  final int value;
  final String label;
}

class InmuebleLista {
  const InmuebleLista({required this.resumen, required this.inmuebles});
  final ResumenInmuebles resumen;
  final Pagina<InmuebleListado> inmuebles;
}

class InmuebleApiService {
  InmuebleApiService({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  Map<String, String> _headers(String token, {bool json = false}) => {
    'Authorization': 'Bearer $token',
    'Accept': 'application/json',
    if (json) 'Content-Type': 'application/json',
  };

  Uri _uri(String path, [Map<String, String>? query]) =>
      Uri.parse('${ApiConfig.baseUrl}/api/inmuebles$path')
          .replace(queryParameters: query);

  Never _fallo(http.Response response) {
    String? mensaje;
    try {
      final body = jsonDecode(utf8.decode(response.bodyBytes));
      if (body is Map && body['error'] is String) {
        mensaje = body['error'] as String;
      }
    } catch (_) {}
    mensaje ??= switch (response.statusCode) {
      403 => 'No tienes permiso para esta acción.',
      404 => 'El inmueble no existe o no tienes acceso a él.',
      _ => 'El servidor respondió con error ${response.statusCode}.',
    };
    throw InmuebleApiException(response.statusCode, mensaje);
  }

  Map<String, dynamic> _decode(http.Response response) =>
      jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;

  Future<InmuebleLista> listar(
    String token, {
    String busqueda = '',
    TipoInmueble? tipo,
    String? provincia,
    String? clienteId,
    bool? esComparable,
    FiltroEstadoInmueble estado = FiltroEstadoInmueble.activos,
    int pagina = 1,
    int tamanoPagina = 12,
  }) async {
    final response = await _client
        .get(
          _uri('', {
            'busqueda': ?(busqueda.trim().isEmpty ? null : busqueda.trim()),
            'tipo': ?tipo?.value.toString(),
            'provincia': ?provincia,
            'clienteId': ?clienteId,
            'esComparable': ?esComparable?.toString(),
            'estado': '${estado.value}',
            'pagina': '$pagina',
            'tamanoPagina': '$tamanoPagina',
          }),
          headers: _headers(token),
        )
        .timeout(const Duration(seconds: 30));
    if (response.statusCode != 200) _fallo(response);
    final json = _decode(response);
    return InmuebleLista(
      resumen: ResumenInmuebles.fromJson(
        json['resumen'] as Map<String, dynamic>,
      ),
      inmuebles: Pagina.fromJson(
        json['inmuebles'] as Map<String, dynamic>,
        InmuebleListado.fromJson,
      ),
    );
  }

  Future<List<String>> provincias(String token) async {
    final response = await _client
        .get(_uri('/provincias'), headers: _headers(token))
        .timeout(const Duration(seconds: 20));
    if (response.statusCode != 200) _fallo(response);
    return (jsonDecode(utf8.decode(response.bodyBytes)) as List)
        .map((e) => e.toString())
        .toList();
  }

  Future<InmuebleDetalle> obtener(String token, String id) async {
    final response = await _client
        .get(_uri('/$id'), headers: _headers(token))
        .timeout(const Duration(seconds: 30));
    if (response.statusCode != 200) _fallo(response);
    return InmuebleDetalle.fromJson(_decode(response));
  }

  Future<InmuebleDetalle> crear(String token, GuardarInmueble datos) async {
    final response = await _client
        .post(
          _uri(''),
          headers: _headers(token, json: true),
          body: jsonEncode(datos.toJson()),
        )
        .timeout(const Duration(seconds: 30));
    if (response.statusCode != 201 && response.statusCode != 200) {
      _fallo(response);
    }
    return InmuebleDetalle.fromJson(_decode(response));
  }

  Future<InmuebleDetalle> actualizar(
    String token,
    String id,
    GuardarInmueble datos,
  ) async {
    final response = await _client
        .put(
          _uri('/$id'),
          headers: _headers(token, json: true),
          body: jsonEncode(datos.toJson()),
        )
        .timeout(const Duration(seconds: 30));
    if (response.statusCode != 200) _fallo(response);
    return InmuebleDetalle.fromJson(_decode(response));
  }

  Future<InmuebleDetalle> cambiarEstado(
    String token,
    String id, {
    required bool activo,
  }) async {
    final response = await _client
        .patch(
          _uri('/$id/estado'),
          headers: _headers(token, json: true),
          body: jsonEncode({'activo': activo}),
        )
        .timeout(const Duration(seconds: 30));
    if (response.statusCode != 200) _fallo(response);
    return InmuebleDetalle.fromJson(_decode(response));
  }

  Future<void> marcarPortada(String token, String id, String fotoId) async {
    final response = await _client
        .post(_uri('/$id/fotos/$fotoId/portada'), headers: _headers(token))
        .timeout(const Duration(seconds: 30));
    if (response.statusCode != 200) _fallo(response);
  }

  void close() => _client.close();
}
