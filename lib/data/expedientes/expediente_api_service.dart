import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../core/config/api_config.dart';
import '../../domain/enums.dart';
import '../../domain/expedientes/expediente_creacion.dart';
import '../../domain/expedientes/expediente_detalle.dart';
import '../../domain/expedientes/expediente_lista.dart';
import '../../domain/expedientes/asignar_tasador.dart';
import '../../domain/usuario/tasador.dart';
import '../../domain/expedientes/inmueble_ubicacion.dart';

class ExpedienteApiException implements Exception {
  const ExpedienteApiException(this.statusCode, [this.message]);

  final int statusCode;
  final String? message;

  @override
  String toString() => message ?? 'Error HTTP $statusCode';
}

class ExpedienteApiService {
  ExpedienteApiService({http.Client? client})
    : _client = client ?? http.Client();

  final http.Client _client;

  ExpedienteApiException _error(http.Response response) {
    final body = utf8.decode(response.bodyBytes).trim();
    String? message;
    if (body.isNotEmpty) {
      try {
        final value = jsonDecode(body);
        if (value is Map<String, dynamic>) {
          message =
              value['detail'] as String? ??
              value['message'] as String? ??
              value['error'] as String? ??
              value['title'] as String?;
        } else if (value is String) {
          message = value;
        }
      } on FormatException {
        message = body;
      }
    }
    return ExpedienteApiException(
      response.statusCode,
      message,
    );
  }

  Future<List<Tasador>> obtenerTasadores({required String accessToken}) async {
    final response = await _client
        .get(
          Uri.parse('${ApiConfig.baseUrl}/api/usuario/tasadores'),
          headers: {
            'Authorization': 'Bearer $accessToken',
            'Accept': 'application/json',
          },
        )
        .timeout(const Duration(seconds: 20));

    if (response.statusCode == 401) {
      throw const ExpedienteApiException(401);
    }
    if (response.statusCode != 200) {
      throw ExpedienteApiException(response.statusCode);
    }
    final data = jsonDecode(utf8.decode(response.bodyBytes)) as List<dynamic>;
    return data
        .map((item) => Tasador.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  Future<ExpedienteDetalle> obtenerPorId({
    required String accessToken,
    required String id,
  }) async {
    final response = await _client
        .get(
          Uri.parse('${ApiConfig.baseUrl}/api/expedientes/$id'),
          headers: {
            'Authorization': 'Bearer $accessToken',
            'Accept': 'application/json',
          },
        )
        .timeout(const Duration(seconds: 20));

    if (response.statusCode == 404) {
      throw const ExpedienteApiException(404);
    }
    if (response.statusCode != 200) {
      throw ExpedienteApiException(response.statusCode);
    }
    final data =
        jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
    return ExpedienteDetalle.fromJson(data);
  }

  Future<void> completarComparables({
    required String accessToken,
    required String expedienteId,
  }) async {
    final response = await _client
        .post(
          Uri.parse(
            '${ApiConfig.baseUrl}/api/expedientes/'
            '$expedienteId/comparables/completar',
          ),
          headers: {
            'Authorization': 'Bearer $accessToken',
            'Accept': 'application/json',
          },
        )
        .timeout(const Duration(seconds: 30));
    if (response.statusCode != 200) throw _error(response);
  }

  Future<void> aprobarRevision({
    required String accessToken,
    required String expedienteId,
  }) async {
    final response = await _client
        .post(
          Uri.parse(
            '${ApiConfig.baseUrl}/api/expedientes/'
            '$expedienteId/revision/aprobar',
          ),
          headers: {
            'Authorization': 'Bearer $accessToken',
            'Accept': 'application/json',
          },
        )
        .timeout(const Duration(seconds: 30));
    if (response.statusCode != 200) throw _error(response);
  }

  Future<void> devolverRevision({
    required String accessToken,
    required String expedienteId,
    required String comentario,
  }) async {
    final response = await _client
        .post(
          Uri.parse(
            '${ApiConfig.baseUrl}/api/expedientes/'
            '$expedienteId/revision/devolver',
          ),
          headers: {
            'Authorization': 'Bearer $accessToken',
            'Content-Type': 'application/json',
            'Accept': 'application/json',
          },
          body: jsonEncode({'comentario': comentario}),
        )
        .timeout(const Duration(seconds: 30));
    if (response.statusCode != 200) throw _error(response);
  }

  Future<InmuebleUbicacion> actualizarUbicacion({
    required String accessToken,
    required String expedienteId,
    required double latitud,
    required double longitud,
    double? altitudMetros,
    required String direccion,
    String? sector,
    required String ciudad,
    required String provincia,
    String? googlePlaceId,
    String? direccionGoogle,
    double? precisionUbicacionMetros,
    String? fuenteUbicacion,
  }) async {
    final response = await _client
        .patch(
          Uri.parse(
            '${ApiConfig.baseUrl}/api/expedientes/$expedienteId/ubicacion',
          ),
          headers: {
            'Authorization': 'Bearer $accessToken',
            'Content-Type': 'application/json',
            'Accept': 'application/json',
          },
          body: jsonEncode({
            'latitud': latitud,
            'longitud': longitud,
            'altitudMetros': altitudMetros,
            'direccion': direccion,
            'sector': sector,
            'ciudad': ciudad,
            'provincia': provincia,
            'googlePlaceId': googlePlaceId,
            'direccionGoogle': direccionGoogle,
            'precisionUbicacionMetros': precisionUbicacionMetros,
            'fuenteUbicacion': fuenteUbicacion,
          }),
        )
        .timeout(const Duration(seconds: 20));

    if (response.statusCode == 404) {
      throw const ExpedienteApiException(404);
    }
    if (response.statusCode == 401) {
      throw const ExpedienteApiException(401);
    }
    if (response.statusCode != 200) {
      throw ExpedienteApiException(response.statusCode);
    }
    final data =
        jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
    return InmuebleUbicacion.fromJson(data);
  }

  Future<AsignarTasadorResultado> asignarTasador({
    required String accessToken,
    required String expedienteId,
    required String tasadorId,
    required DateTime fechaInspeccionUtc,
    String? observacion,
  }) async {
    final response = await _client
        .post(
          Uri.parse(
            '${ApiConfig.baseUrl}/api/expedientes/'
            '$expedienteId/asignar-tasador',
          ),
          headers: {
            'Authorization': 'Bearer $accessToken',
            'Content-Type': 'application/json',
            'Accept': 'application/json',
          },
          body: jsonEncode({
            'tasadorId': tasadorId,
            'fechaInspeccionUtc': fechaInspeccionUtc.toUtc().toIso8601String(),
            'observacion': observacion,
          }),
        )
        .timeout(const Duration(seconds: 20));

    if (response.statusCode == 404) {
      throw const ExpedienteApiException(404);
    }
    if (response.statusCode == 401) {
      throw const ExpedienteApiException(401);
    }
    if (response.statusCode != 200) {
      throw ExpedienteApiException(response.statusCode);
    }
    final data =
        jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
    return AsignarTasadorResultado.fromJson(data);
  }

  Future<void> asignarRevisor({
    required String accessToken,
    required String expedienteId,
    required String revisorId,
  }) => _asignarResponsable(
    accessToken: accessToken,
    expedienteId: expedienteId,
    ruta: 'asignar-revisor',
    body: {'revisorId': revisorId},
  );

  Future<void> asignarResponsableComparables({
    required String accessToken,
    required String expedienteId,
    required String usuarioId,
  }) => _asignarResponsable(
    accessToken: accessToken,
    expedienteId: expedienteId,
    ruta: 'asignar-responsable-comparables',
    body: {'usuarioId': usuarioId},
  );

  Future<void> _asignarResponsable({
    required String accessToken,
    required String expedienteId,
    required String ruta,
    required Map<String, String> body,
  }) async {
    final response = await _client
        .post(
          Uri.parse(
            '${ApiConfig.baseUrl}/api/expedientes/$expedienteId/$ruta',
          ),
          headers: {
            'Authorization': 'Bearer $accessToken',
            'Content-Type': 'application/json',
            'Accept': 'application/json',
          },
          body: jsonEncode(body),
        )
        .timeout(const Duration(seconds: 20));
    if (response.statusCode != 200) {
      throw ExpedienteApiException(response.statusCode);
    }
  }

  Future<ExpedienteDetalle> actualizar({
    required String accessToken,
    required String id,
    required TipoServicio tipoServicio,
    required DateTime? fechaInspeccionUtc,
    required DateTime? fechaEntregaEstimadaUtc,
    required String? observaciones,
  }) async {
    final response = await _client
        .patch(
          Uri.parse('${ApiConfig.baseUrl}/api/expedientes/$id'),
          headers: {
            'Authorization': 'Bearer $accessToken',
            'Content-Type': 'application/json',
            'Accept': 'application/json',
          },
          body: jsonEncode({
            'tipoServicio': tipoServicio.value,
            'fechaInspeccionUtc': fechaInspeccionUtc?.toUtc().toIso8601String(),
            'fechaEntregaEstimadaUtc': fechaEntregaEstimadaUtc
                ?.toUtc()
                .toIso8601String(),
            'observaciones': observaciones,
          }),
        )
        .timeout(const Duration(seconds: 20));

    if (response.statusCode == 404) {
      throw const ExpedienteApiException(404);
    }
    if (response.statusCode == 401) {
      throw const ExpedienteApiException(401);
    }
    if (response.statusCode != 200) {
      throw ExpedienteApiException(response.statusCode);
    }
    final data =
        jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
    return ExpedienteDetalle.fromJson(data);
  }

  Future<bool> eliminar({
    required String accessToken,
    required String id,
    String? motivo,
  }) async {
    final uri = Uri.parse('${ApiConfig.baseUrl}/api/expedientes/$id').replace(
      queryParameters: motivo?.trim().isNotEmpty == true
          ? {'motivo': motivo!.trim()}
          : null,
    );
    final response = await _client
        .delete(
          uri,
          headers: {
            'Authorization': 'Bearer $accessToken',
            'Accept': 'application/json',
          },
        )
        .timeout(const Duration(seconds: 20));

    if (response.statusCode == 204) return true;
    if (response.statusCode == 404) {
      throw const ExpedienteApiException(404);
    }
    if (response.statusCode == 401) {
      throw const ExpedienteApiException(401);
    }
    throw ExpedienteApiException(response.statusCode);
  }

  Future<ExpedienteCreacionResultado> crear({
    required String accessToken,
    required CreacionExpedienteRecepcion payload,
  }) async {
    final response = await _client
        .post(
          Uri.parse('${ApiConfig.baseUrl}/api/expedientes'),
          headers: {
            'Authorization': 'Bearer $accessToken',
            'Content-Type': 'application/json',
            'Accept': 'application/json',
          },
          body: jsonEncode(payload.toJson()),
        )
        .timeout(const Duration(seconds: 20));

    if (response.statusCode != 201) {
      throw ExpedienteApiException(response.statusCode);
    }
    final data =
        jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
    return ExpedienteCreacionResultado.fromJson(data);
  }

  Future<ExpedienteLista> listar({
    required String accessToken,
    String busqueda = '',
    EstadoExpediente? estado,
    EtapaExpediente? etapa,
    int pagina = 1,
    int tamanoPagina = 12,
  }) async {
    final query = <String, String>{
      'busqueda': busqueda.trim(),
      'pagina': pagina.toString(),
      'tamanoPagina': tamanoPagina.toString(),
      if (estado != null) 'estado': estado.value.toString(),
      if (etapa != null) 'etapa': etapa.value.toString(),
    };
    final uri = Uri.parse('${ApiConfig.baseUrl}/api/expedientes')
        .replace(queryParameters: query);
    final response = await _client
        .get(
          uri,
          headers: {
            'Authorization': 'Bearer $accessToken',
            'Accept': 'application/json',
          },
        )
        .timeout(const Duration(seconds: 20));

    if (response.statusCode != 200) {
      throw ExpedienteApiException(response.statusCode);
    }
    final data =
        jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
    return ExpedienteLista.fromJson(data);
  }

  void close() => _client.close();
}
