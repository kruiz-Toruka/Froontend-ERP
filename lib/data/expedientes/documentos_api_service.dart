import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';

import '../../core/config/api_config.dart';
import '../../domain/enums.dart';
import '../../domain/expedientes/documento_expediente.dart';

class DocumentoApiException implements Exception {
  const DocumentoApiException(this.statusCode, this.message);
  final int statusCode;
  final String message;

  @override
  String toString() => message;
}

class DocumentosApiService {
  DocumentosApiService({http.Client? client})
    : _client = client ?? http.Client();
  final http.Client _client;

  Uri _uri(String expedienteId, [String suffix = '']) => Uri.parse(
    '${ApiConfig.baseUrl}/api/expedientes/${Uri.encodeComponent(expedienteId)}/documentos$suffix',
  );

  Map<String, String> _headers(String token) => {
    'Authorization': 'Bearer $token',
    'Accept': 'application/json',
  };

  void _check(http.Response response, int expected) {
    if (response.statusCode == expected) return;
    String? message;
    if (response.body.isNotEmpty) {
      try {
        final data = jsonDecode(utf8.decode(response.bodyBytes));
        if (data is Map && data['message'] is String) {
          message = data['message'] as String;
        } else if (data is Map && data['error'] is String) {
          message = data['error'] as String;
        }
      } on FormatException {
        // El servidor puede responder con texto o sin un cuerpo JSON.
      }
    }
    throw DocumentoApiException(
      response.statusCode,
      message ??
          switch (response.statusCode) {
            401 => 'Tu sesión expiró. Inicia sesión nuevamente.',
            403 => 'No tienes permiso para realizar esta acción.',
            404 => 'No se encontró el expediente o documento.',
            _ => 'El servidor respondió con error ${response.statusCode}.',
          },
    );
  }

  Future<List<DocumentoExpediente>> listar(
    String token,
    String expedienteId,
  ) async {
    final response = await _client
        .get(_uri(expedienteId), headers: _headers(token))
        .timeout(const Duration(seconds: 30));
    _check(response, 200);
    return (jsonDecode(utf8.decode(response.bodyBytes)) as List)
        .map(
          (value) =>
              DocumentoExpediente.fromJson(value as Map<String, dynamic>),
        )
        .toList();
  }

  Future<DocumentoExpediente> subir({
    required String token,
    required String expedienteId,
    required TipoDocumento tipo,
    required String nombre,
    required String tipoContenido,
    required Uint8List bytes,
    required bool requiereRevision,
    LadoDocumento? lado,
    DateTime? vencimiento,
    String? descripcion,
  }) async {
    final request = http.MultipartRequest('POST', _uri(expedienteId));
    request.headers.addAll(_headers(token));
    request.fields['tipoDocumento'] = tipo.value.toString();
    request.fields['requiereRevision'] = requiereRevision.toString();
    if (lado != null) request.fields['ladoDocumento'] = lado.value.toString();
    if (vencimiento != null) {
      request.fields['fechaVencimiento'] =
          '${vencimiento.year.toString().padLeft(4, '0')}-${vencimiento.month.toString().padLeft(2, '0')}-${vencimiento.day.toString().padLeft(2, '0')}';
    }
    if (descripcion != null && descripcion.trim().isNotEmpty) {
      request.fields['descripcion'] = descripcion.trim();
    }
    request.files.add(
      http.MultipartFile.fromBytes(
        'archivo',
        bytes,
        filename: nombre,
        contentType: MediaType.parse(tipoContenido),
      ),
    );
    final streamed = await _client
        .send(request)
        .timeout(const Duration(minutes: 2));
    final response = await http.Response.fromStream(streamed)
        .timeout(const Duration(minutes: 2));
    _check(response, 201);
    return DocumentoExpediente.fromJson(
      jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>,
    );
  }

  Future<void> procesar(
    String token,
    String expedienteId,
    String documentoId,
  ) async {
    final response = await _client
        .post(
          _uri(expedienteId, '/${Uri.encodeComponent(documentoId)}/procesar'),
          headers: _headers(token),
        )
        .timeout(const Duration(minutes: 2));
    _check(response, 200);
  }

  Future<DatosExtraidos> obtenerDatos(
    String token,
    String expedienteId,
    String documentoId,
  ) async {
    final response = await _client
        .get(
          _uri(
            expedienteId,
            '/${Uri.encodeComponent(documentoId)}/datos-extraidos',
          ),
          headers: _headers(token),
        )
        .timeout(const Duration(seconds: 30));
    _check(response, 200);
    return DatosExtraidos.fromJson(
      jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>,
    );
  }

  Future<DatosExtraidos> confirmar(
    String token,
    String expedienteId,
    String documentoId,
    List<Map<String, dynamic>> datos,
  ) async {
    final response = await _client
        .patch(
          _uri(
            expedienteId,
            '/${Uri.encodeComponent(documentoId)}/datos-extraidos',
          ),
          headers: {..._headers(token), 'Content-Type': 'application/json'},
          body: jsonEncode({'datos': datos}),
        )
        .timeout(const Duration(seconds: 30));
    _check(response, 200);
    return DatosExtraidos.fromJson(
      jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>,
    );
  }

  Future<Uri> obtenerUrl(
    String token,
    String expedienteId,
    String documentoId,
  ) async {
    final response = await _client
        .get(
          _uri(expedienteId, '/${Uri.encodeComponent(documentoId)}/url'),
          headers: _headers(token),
        )
        .timeout(const Duration(seconds: 30));
    _check(response, 200);
    final data =
        jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
    final url = Uri.parse(data['urlTemporal'] as String);
    if (url.scheme != 'https' && url.scheme != 'http') {
      throw const FormatException('La URL del documento no es válida.');
    }
    return url;
  }

  void close() => _client.close();

  Uri _temporalUri([String suffix = '']) =>
      Uri.parse('${ApiConfig.baseUrl}/api/documentos$suffix');

  Future<String> subirTemporal({
    required String token,
    required TipoDocumento tipo,
    required String nombre,
    required String tipoContenido,
    required Uint8List bytes,
  }) async {
    final request = http.MultipartRequest('POST', _temporalUri('/temporal'));
    request.headers.addAll(_headers(token));
    request.fields['tipoDocumento'] = tipo.value.toString();
    request.files.add(
      http.MultipartFile.fromBytes(
        'archivo',
        bytes,
        filename: nombre,
        contentType: MediaType.parse(tipoContenido),
      ),
    );
    final streamed = await _client
        .send(request)
        .timeout(const Duration(minutes: 2));
    final response = await http.Response.fromStream(streamed)
        .timeout(const Duration(minutes: 2));
    _check(response, 201);
    final data =
        jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
    final id = data['documentoId'];
    if (id is! String || id.isEmpty) {
      throw const FormatException('El documento no tiene un identificador.');
    }
    return id;
  }

  Future<DatosExtraidos> procesarTemporal(
    String token,
    String documentoId,
  ) async {
    final response = await _client
        .post(
          _temporalUri('/${Uri.encodeComponent(documentoId)}/procesar'),
          headers: _headers(token),
        )
        .timeout(const Duration(minutes: 2));
    _check(response, 200);
    return DatosExtraidos.fromJson(
      jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>,
    );
  }

  Future<ResultadoInmuebleOcr> confirmarTituloTemporal({
    required String token,
    required String documentoId,
    required String clienteId,
    required List<Map<String, dynamic>> datos,
  }) async {
    final response = await _client
        .patch(
          _temporalUri('/${Uri.encodeComponent(documentoId)}/datos-extraidos'),
          headers: {..._headers(token), 'Content-Type': 'application/json'},
          body: jsonEncode({'clienteId': clienteId, 'datos': datos}),
        )
        .timeout(const Duration(seconds: 30));
    if (response.statusCode == 409) {
      final body = jsonDecode(utf8.decode(response.bodyBytes));
      if (body is Map && body['error'] == 'PROPIETARIO_REQUIERE_CLIENTE') {
        throw DocumentoApiException(
          409,
          body['message'] is String
              ? body['message'] as String
              : 'Selecciona un propietario válido y vuelve a intentar.',
        );
      }
    }
    _check(response, 200);
    final body =
        jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
    final resultado = body['resultadoInmueble'];
    if (resultado is! Map<String, dynamic>) {
      throw const FormatException('La respuesta no incluye los inmuebles.');
    }
    return ResultadoInmuebleOcr.fromJson(resultado);
  }

  Future<ClienteDesdeDocumento> confirmarTemporal(
    String token,
    String documentoId,
    List<Map<String, dynamic>> datos,
  ) async {
    final response = await _client
        .patch(
          _temporalUri('/${Uri.encodeComponent(documentoId)}/datos-extraidos'),
          headers: {..._headers(token), 'Content-Type': 'application/json'},
          body: jsonEncode({'datos': datos}),
        )
        .timeout(const Duration(seconds: 30));
    if (response.statusCode == 409 && response.body.isNotEmpty) {
      final data = jsonDecode(utf8.decode(response.bodyBytes));
      if (data is Map &&
          data['error'] == 'CLIENTE_EXISTENTE_CON_DIFERENCIAS' &&
          data['cliente'] is Map<String, dynamic>) {
        throw ClienteConDiferenciasException.fromJson(
          data['cliente'] as Map<String, dynamic>,
        );
      }
    }
    _check(response, 200);
    return ClienteDesdeDocumento.fromJson(
      jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>,
    );
  }
}
