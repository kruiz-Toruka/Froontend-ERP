import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../core/config/api_config.dart';
import '../../domain/visitas/visita.dart';

class VisitasApiException implements Exception {
  const VisitasApiException(this.message);
  final String message;
}

class VisitasApiService {
  VisitasApiService({http.Client? client}) : _client = client ?? http.Client();
  final http.Client _client;

  Map<String, String> _headers(String token) => {
    'Authorization': 'Bearer $token',
    'Accept': 'application/json',
  };

  Uri _uri([String? id]) => Uri.parse(
    '${ApiConfig.baseUrl}/api/visitas${id == null ? '' : '/${Uri.encodeComponent(id)}'}',
  );

  Map<String, dynamic> _read(http.Response response) {
    if (response.statusCode != 200) {
      String? message;
      try {
        final body = jsonDecode(utf8.decode(response.bodyBytes));
        if (body is Map && body['message'] is String) {
          message = body['message'] as String;
        }
      } on FormatException {
        // El servidor también puede devolver texto sin JSON.
      }
      throw VisitasApiException(
        message ??
            switch (response.statusCode) {
              401 => 'Tu sesión expiró. Inicia sesión nuevamente.',
              403 => 'No tienes permiso para realizar esta acción.',
              404 => 'No se encontró la visita o no tienes acceso.',
              _ =>
                'No se pudo completar la operación (HTTP ${response.statusCode}).',
            },
      );
    }
    return jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
  }

  Future<AgendaVisitas> listar({
    required String token,
    DateTime? desde,
    DateTime? hasta,
    EstadoVisita? estado,
    String? tasadorId,
    int pagina = 1,
    int tamanoPagina = 10,
  }) async {
    final query = <String, String>{
      if (desde != null) 'desdeUtc': desde.toUtc().toIso8601String(),
      if (hasta != null) 'hastaUtc': hasta.toUtc().toIso8601String(),
      if (estado != null) 'estado': '${estado.value}',
      'tasadorId': ?tasadorId,
      'pagina': '$pagina',
      'tamanoPagina': '$tamanoPagina',
    };
    final response = await _client
        .get(_uri().replace(queryParameters: query), headers: _headers(token))
        .timeout(const Duration(seconds: 30));
    return AgendaVisitas.fromJson(_read(response));
  }

  Future<List<Visita>> listarPorExpediente(
    String token,
    String expedienteId,
  ) async {
    final response = await _client
        .get(
          Uri.parse(
            '${ApiConfig.baseUrl}/api/visitas/expediente/${Uri.encodeComponent(expedienteId)}',
          ),
          headers: _headers(token),
        )
        .timeout(const Duration(seconds: 30));
    return (_read(response)['items'] as List)
        .map((item) => Visita.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  Future<Visita> obtener(String token, String id) async {
    final response = await _client
        .get(_uri(id), headers: _headers(token))
        .timeout(const Duration(seconds: 30));
    return Visita.fromJson(_read(response));
  }

  Future<Visita> actualizar(
    String token,
    String id,
    Map<String, Object> cambios,
  ) async {
    final response = await _client
        .patch(
          _uri(id),
          headers: {..._headers(token), 'Content-Type': 'application/json'},
          body: jsonEncode(cambios),
        )
        .timeout(const Duration(seconds: 30));
    return Visita.fromJson(_read(response));
  }

  void close() => _client.close();
}
