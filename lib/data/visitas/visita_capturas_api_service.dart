import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';

import '../../core/config/api_config.dart';

class CapturasException implements Exception {
  const CapturasException(this.message);
  final String message;
}

class FotoVisita {
  const FotoVisita({
    required this.id,
    required this.nombre,
    required this.esPortada,
    this.descripcion,
    this.urlTemporal,
  });
  final String id, nombre;
  final bool esPortada;
  final String? descripcion, urlTemporal;

  factory FotoVisita.fromJson(Map<String, dynamic> json) => FotoVisita(
    id: json['id'] as String,
    nombre: json['nombreArchivo'] as String? ?? '',
    esPortada: json['esPortada'] as bool? ?? false,
    descripcion: json['descripcion'] as String?,
    urlTemporal: json['urlTemporal'] as String?,
  );
}

class DatoVoz {
  const DatoVoz({
    required this.id,
    required this.nombre,
    required this.valor,
    required this.estado,
    required this.tipoDato,
    this.unidad,
    this.textoOriginal,
  });
  final String id, nombre, valor, estado, tipoDato;
  final String? unidad, textoOriginal;
  bool get pendiente => estado == 'Pendiente';

  factory DatoVoz.fromJson(Map<String, dynamic> json) => DatoVoz(
    id: json['id'] as String,
    nombre: json['nombre'] as String? ?? json['clave'] as String? ?? '',
    valor: json['valor'] as String? ?? '',
    estado: json['estado'] as String? ?? 'Pendiente',
    tipoDato: json['tipoDato'] as String? ?? 'Texto',
    unidad: json['unidad'] as String?,
    textoOriginal: json['textoOriginal'] as String?,
  );
}

class CapturaVoz {
  const CapturaVoz({
    required this.id,
    required this.estado,
    required this.texto,
    required this.datos,
  });
  final String id, estado, texto;
  final List<DatoVoz> datos;

  factory CapturaVoz.fromJson(Map<String, dynamic> json) => CapturaVoz(
    id: json['id'] as String,
    estado: json['estado'] as String? ?? '',
    texto: json['textoTranscrito'] as String? ?? '',
    datos: (json['datos'] as List<dynamic>? ?? [])
        .map((e) => DatoVoz.fromJson(e as Map<String, dynamic>))
        .toList(),
  );
}

class DatoInmuebleVisita {
  const DatoInmuebleVisita({
    required this.id,
    required this.nombre,
    required this.valor,
    required this.creadoEnUtc,
    this.unidad,
  });

  final String id;
  final String nombre;
  final String valor;
  final String? unidad;
  final DateTime creadoEnUtc;

  factory DatoInmuebleVisita.fromJson(Map<String, dynamic> json) =>
      DatoInmuebleVisita(
        id: json['id'] as String,
        nombre: json['nombre'] as String,
        valor: json['valor'] as String,
        unidad: json['unidad'] as String?,
        creadoEnUtc: DateTime.parse(json['creadoEnUtc'] as String),
      );
}

enum AccionRevision {
  validar(1),
  corregir(2),
  rechazar(3);

  const AccionRevision(this.value);
  final int value;
}

class VisitaCapturasApiService {
  VisitaCapturasApiService({http.Client? client})
    : _client = client ?? http.Client();
  final http.Client _client;

  Uri _uri(String visitaId, String path) => Uri.parse(
    '${ApiConfig.baseUrl}/api/visitas/${Uri.encodeComponent(visitaId)}$path',
  );

  Map<String, dynamic> _read(http.Response response) {
    if (response.statusCode < 200 || response.statusCode >= 300) {
      String? message;
      try {
        final body = jsonDecode(utf8.decode(response.bodyBytes));
        if (body is Map) {
          message = (body['error'] ?? body['message']) as String?;
        }
      } on FormatException {
        // Respuesta sin JSON.
      }
      throw CapturasException(
        message ??
            switch (response.statusCode) {
              401 => 'Tu sesión expiró. Inicia sesión nuevamente.',
              403 => 'No tienes permiso para realizar esta acción.',
              404 => 'No se encontró la visita o no tienes acceso.',
              _ =>
                'No se pudo completar la operación (${response.statusCode}).',
            },
      );
    }
    return jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
  }

  Future<List<FotoVisita>> listarFotos(String token, String visitaId) async {
    final response = await _client
        .get(
          _uri(visitaId, '/fotos'),
          headers: {'Authorization': 'Bearer $token'},
        )
        .timeout(const Duration(seconds: 20));
    return (_read(response)['items'] as List<dynamic>)
        .map((e) => FotoVisita.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<List<FotoVisita>> listarFotosExpediente(
    String token,
    String expedienteId,
  ) async {
    final response = await _client
        .get(
          Uri.parse(
            '${ApiConfig.baseUrl}/api/visitas/expediente/${Uri.encodeComponent(expedienteId)}/fotos',
          ),
          headers: {'Authorization': 'Bearer $token'},
        )
        .timeout(const Duration(seconds: 30));
    return (_read(response)['items'] as List<dynamic>)
        .map((e) => FotoVisita.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<void> marcarPortada({
    required String token,
    required String visitaId,
    required String fotoId,
  }) async {
    final response = await _client
        .post(
          _uri(visitaId, '/fotos/${Uri.encodeComponent(fotoId)}/portada'),
          headers: {'Authorization': 'Bearer $token'},
        )
        .timeout(const Duration(seconds: 20));
    _read(response);
  }

  Future<FotoVisita> subirFoto({
    required String token,
    required String visitaId,
    required List<int> bytes,
    required String nombre,
    required String tipoContenido,
    String? descripcion,
  }) async {
    final request = http.MultipartRequest('POST', _uri(visitaId, '/fotos'))
      ..headers['Authorization'] = 'Bearer $token'
      ..files.add(
        http.MultipartFile.fromBytes(
          'archivo',
          bytes,
          filename: nombre,
          contentType: MediaType.parse(tipoContenido),
        ),
      );
    if (descripcion != null && descripcion.trim().isNotEmpty) {
      request.fields['descripcion'] = descripcion.trim();
    }
    final response = await http.Response.fromStream(
      await _client.send(request).timeout(const Duration(minutes: 2)),
    );
    return FotoVisita.fromJson(_read(response));
  }

  Future<List<CapturaVoz>> listarVoz(String token, String visitaId) async {
    final response = await _client
        .get(
          _uri(visitaId, '/voz'),
          headers: {'Authorization': 'Bearer $token'},
        )
        .timeout(const Duration(seconds: 20));
    return (_read(response)['items'] as List<dynamic>)
        .map((e) => CapturaVoz.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<List<DatoInmuebleVisita>> listarDatosInmueble(
    String token,
    String visitaId,
  ) async {
    final response = await _client
        .get(
          _uri(visitaId, '/datos-inmueble'),
          headers: {'Authorization': 'Bearer $token'},
        )
        .timeout(const Duration(seconds: 20));
    return (_read(response)['items'] as List<dynamic>)
        .map((e) => DatoInmuebleVisita.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<void> agregarDatoManual({
    required String token,
    required String visitaId,
    required String nombre,
    required String valor,
    String? unidad,
    int cantidad = 1,
  }) async {
    final response = await _client
        .post(
          _uri(visitaId, '/datos-inmueble/manual'),
          headers: {
            'Authorization': 'Bearer $token',
            'Content-Type': 'application/json',
          },
          body: jsonEncode({
            'nombre': nombre,
            'valor': valor,
            'unidad': unidad,
            'cantidad': cantidad,
          }),
        )
        .timeout(const Duration(seconds: 20));
    _read(response);
  }

  Future<CapturaVoz> subirVoz({
    required String token,
    required String visitaId,
    required List<int> bytes,
    required String nombre,
    required String tipoContenido,
  }) async {
    final request = http.MultipartRequest('POST', _uri(visitaId, '/voz'))
      ..headers['Authorization'] = 'Bearer $token'
      ..files.add(
        http.MultipartFile.fromBytes(
          'archivo',
          bytes,
          filename: nombre,
          contentType: MediaType.parse(tipoContenido),
        ),
      );
    final response = await http.Response.fromStream(
      await _client.send(request).timeout(const Duration(minutes: 3)),
    );
    return CapturaVoz.fromJson(_read(response));
  }

  Future<void> revisarDato({
    required String token,
    required String visitaId,
    required String datoId,
    required AccionRevision accion,
    String? valor,
  }) async {
    final response = await _client
        .post(
          _uri(visitaId, '/voz/datos/${Uri.encodeComponent(datoId)}/revision'),
          headers: {
            'Authorization': 'Bearer $token',
            'Content-Type': 'application/json',
          },
          body: jsonEncode({'accion': accion.value, 'valor': ?valor}),
        )
        .timeout(const Duration(seconds: 20));
    _read(response);
  }

  void close() => _client.close();
}
