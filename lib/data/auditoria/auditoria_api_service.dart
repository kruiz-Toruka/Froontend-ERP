import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../core/config/api_config.dart';

class AuditoriaApiException implements Exception {
  const AuditoriaApiException(this.message);
  final String message;
}

class RegistroAuditoria {
  const RegistroAuditoria({
    required this.id,
    required this.fechaUtc,
    required this.usuario,
    required this.accion,
    required this.entidad,
    required this.resumen,
    required this.cambios,
    this.entidadId,
    this.ip,
  });

  factory RegistroAuditoria.fromJson(Map<String, dynamic> json) {
    final cambios = <String, ({String? antes, String? despues})>{};
    final raw = json['cambios'];
    Object? decoded = raw;
    if (raw is String && raw.isNotEmpty) {
      try {
        decoded = jsonDecode(raw);
      } on FormatException {
        decoded = null;
      }
    }
    if (decoded is Map) {
      decoded.forEach((campo, valor) {
        if (valor is Map) {
          cambios['$campo'] = (
            antes: valor['antes']?.toString(),
            despues: valor['despues']?.toString(),
          );
        }
      });
    }
    final usuario = json['usuario'] as String?;
    return RegistroAuditoria(
      id: '${json['id']}',
      fechaUtc: DateTime.parse('${json['fechaUtc']}').toLocal(),
      usuario: usuario == null || usuario.isEmpty ? 'Sistema' : usuario,
      accion: '${json['accion']}',
      entidad: '${json['entidad']}',
      entidadId: json['entidadId'] as String?,
      resumen: '${json['resumen'] ?? ''}',
      ip: json['ip'] as String?,
      cambios: cambios,
    );
  }

  final String id;
  final DateTime fechaUtc;
  final String usuario;
  final String accion;
  final String entidad;
  final String? entidadId;
  final String resumen;
  final String? ip;
  final Map<String, ({String? antes, String? despues})> cambios;
}

class PaginaAuditoria {
  const PaginaAuditoria({
    required this.items,
    required this.pagina,
    required this.totalElementos,
    required this.totalPaginas,
  });
  final List<RegistroAuditoria> items;
  final int pagina;
  final int totalElementos;
  final int totalPaginas;
}

class AuditoriaApiService {
  AuditoriaApiService({http.Client? client})
    : _client = client ?? http.Client();
  final http.Client _client;

  Map<String, String> _headers(String token) => {
    'Authorization': 'Bearer $token',
    'Accept': 'application/json',
  };

  dynamic _read(http.Response response) {
    if (response.statusCode != 200) {
      throw AuditoriaApiException(switch (response.statusCode) {
        401 => 'Tu sesión expiró. Inicia sesión nuevamente.',
        403 => 'Solo Gerencia puede consultar la auditoría.',
        _ => 'No se pudo cargar la auditoría (HTTP ${response.statusCode}).',
      });
    }
    return jsonDecode(utf8.decode(response.bodyBytes));
  }

  Future<PaginaAuditoria> listar({
    required String token,
    DateTime? desde,
    DateTime? hasta,
    String? entidad,
    String? accion,
    String? busqueda,
    int pagina = 1,
    int tamanoPagina = 25,
  }) async {
    final query = <String, String>{
      if (desde != null) 'desdeUtc': desde.toUtc().toIso8601String(),
      if (hasta != null) 'hastaUtc': hasta.toUtc().toIso8601String(),
      if (entidad != null && entidad.isNotEmpty) 'entidad': entidad,
      if (accion != null && accion.isNotEmpty) 'accion': accion,
      if (busqueda != null && busqueda.trim().isNotEmpty)
        'busqueda': busqueda.trim(),
      'pagina': '$pagina',
      'tamanoPagina': '$tamanoPagina',
    };
    final response = await _client
        .get(
          Uri.parse(
            '${ApiConfig.baseUrl}/api/auditoria',
          ).replace(queryParameters: query),
          headers: _headers(token),
        )
        .timeout(const Duration(seconds: 30));
    final body = _read(response) as Map<String, dynamic>;
    return PaginaAuditoria(
      items: [
        for (final i in body['items'] as List)
          RegistroAuditoria.fromJson(i as Map<String, dynamic>),
      ],
      pagina: body['pagina'] as int,
      totalElementos: body['totalElementos'] as int,
      totalPaginas: body['totalPaginas'] as int,
    );
  }

  Future<List<String>> entidades(String token) async {
    final response = await _client
        .get(
          Uri.parse('${ApiConfig.baseUrl}/api/auditoria/entidades'),
          headers: _headers(token),
        )
        .timeout(const Duration(seconds: 30));
    return [for (final e in _read(response) as List) '$e'];
  }

  void close() => _client.close();
}
