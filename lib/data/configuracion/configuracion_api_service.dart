import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../core/config/api_config.dart';

class ConfiguracionApiException implements Exception {
  const ConfiguracionApiException(this.message);
  final String message;
}

class ParametroSistema {
  const ParametroSistema({
    required this.clave,
    required this.grupo,
    required this.etiqueta,
    required this.descripcion,
    required this.tipo,
    required this.valor,
    required this.porDefecto,
  });

  factory ParametroSistema.fromJson(Map<String, dynamic> json) =>
      ParametroSistema(
        clave: '${json['clave']}',
        grupo: '${json['grupo']}',
        etiqueta: '${json['etiqueta']}',
        descripcion: '${json['descripcion']}',
        tipo: '${json['tipo']}',
        valor: '${json['valor']}',
        porDefecto: '${json['porDefecto']}',
      );

  final String clave;
  final String grupo;
  final String etiqueta;
  final String descripcion;
  final String tipo;
  final String valor;
  final String porDefecto;

  bool get esNumero => tipo != 'texto';
}

class ConfiguracionApiService {
  ConfiguracionApiService({http.Client? client})
    : _client = client ?? http.Client();
  final http.Client _client;

  Map<String, String> _headers(String token) => {
    'Authorization': 'Bearer $token',
    'Accept': 'application/json',
    'Content-Type': 'application/json',
  };

  Uri _uri([String? clave]) => Uri.parse(
    '${ApiConfig.baseUrl}/api/configuracion'
    '${clave == null ? '' : '/${Uri.encodeComponent(clave)}'}',
  );

  Never _fallo(http.Response response) {
    String? message;
    try {
      final body = jsonDecode(utf8.decode(response.bodyBytes));
      if (body is Map && body['message'] is String) {
        message = body['message'] as String;
      }
    } on FormatException {
      // Respuesta sin JSON.
    }
    throw ConfiguracionApiException(
      message ??
          switch (response.statusCode) {
            401 => 'Tu sesión expiró. Inicia sesión nuevamente.',
            403 => 'Solo Gerencia puede cambiar la configuración.',
            _ => 'No se pudo completar la operación (HTTP ${response.statusCode}).',
          },
    );
  }

  Future<List<ParametroSistema>> listar(String token) async {
    final response = await _client
        .get(_uri(), headers: _headers(token))
        .timeout(const Duration(seconds: 30));
    if (response.statusCode != 200) _fallo(response);
    return [
      for (final p in jsonDecode(utf8.decode(response.bodyBytes)) as List)
        ParametroSistema.fromJson(p as Map<String, dynamic>),
    ];
  }

  Future<void> guardar(String token, String clave, String valor) async {
    final response = await _client
        .put(
          _uri(clave),
          headers: _headers(token),
          body: jsonEncode({'valor': valor}),
        )
        .timeout(const Duration(seconds: 30));
    if (response.statusCode != 200) _fallo(response);
  }

  void close() => _client.close();
}
