import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../core/config/api_config.dart';
import '../../domain/enums.dart';

class ComparablesException implements Exception {
  const ComparablesException(this.message);
  final String message;
}

class Comparable {
  const Comparable({
    required this.inmuebleId,
    required this.titulo,
    required this.tipo,
    required this.direccion,
    required this.ciudad,
    required this.provincia,
    required this.latitud,
    required this.longitud,
    required this.distanciaKm,
    this.expedienteId,
    this.codigo,
    this.valorDop,
    this.fechaTasacion,
    this.areaTerreno,
    this.areaConstruida,
    this.esComparable = false,
    this.fuenteReferencia,
  });

  final bool esComparable;
  final String? fuenteReferencia;
  final String inmuebleId, titulo, direccion, ciudad, provincia;
  final String? expedienteId, codigo;
  final TipoInmueble tipo;
  final double latitud, longitud, distanciaKm;
  final double? valorDop, areaTerreno, areaConstruida;
  final DateTime? fechaTasacion;

  bool get tieneValor => valorDop != null;

  factory Comparable.fromJson(Map<String, dynamic> json) => Comparable(
    expedienteId: json['expedienteId'] as String?,
    esComparable: json['esComparable'] == true,
    fuenteReferencia: json['fuenteReferencia'] as String?,
    codigo: json['codigo'] as String?,
    inmuebleId: json['inmuebleId'] as String,
    titulo: json['titulo'] as String,
    tipo: TipoInmueble.fromValue(json['tipoInmueble'] as int),
    direccion: json['direccion'] as String,
    ciudad: json['ciudad'] as String,
    provincia: json['provincia'] as String,
    latitud: (json['latitud'] as num).toDouble(),
    longitud: (json['longitud'] as num).toDouble(),
    areaTerreno: (json['areaTerreno'] as num?)?.toDouble(),
    areaConstruida: (json['areaConstruida'] as num?)?.toDouble(),
    valorDop: (json['valorDop'] as num?)?.toDouble(),
    fechaTasacion: json['fechaTasacion'] == null
        ? null
        : DateTime.parse(json['fechaTasacion'] as String),
    distanciaKm: (json['distanciaKm'] as num).toDouble(),
  );
}

class ComparablesResultado {
  const ComparablesResultado({
    required this.items,
    this.promedio,
    this.minimo,
    this.maximo,
    this.conValor = 0,
  });
  final List<Comparable> items;
  final double? promedio, minimo, maximo;
  final int conValor;
  factory ComparablesResultado.fromJson(Map<String, dynamic> json) =>
      ComparablesResultado(
        items: (json['items'] as List<dynamic>)
            .map((item) => Comparable.fromJson(item as Map<String, dynamic>))
            .toList(),
        promedio: (json['promedio'] as num?)?.toDouble(),
        minimo: (json['minimo'] as num?)?.toDouble(),
        maximo: (json['maximo'] as num?)?.toDouble(),
        conValor: (json['conValor'] as num?)?.toInt() ?? 0,
      );
}

class ResultadoCatastral {
  const ResultadoCatastral({
    required this.id,
    required this.titulo,
    required this.designacion,
    required this.direccion,
    required this.ciudad,
    required this.provincia,
    this.latitud,
    this.longitud,
  });
  final String id, titulo, designacion, direccion, ciudad, provincia;
  final double? latitud, longitud;
  factory ResultadoCatastral.fromJson(Map<String, dynamic> json) =>
      ResultadoCatastral(
        id: json['id'] as String,
        titulo: json['titulo'] as String,
        designacion: json['designacionCatastral'] as String,
        direccion: json['direccion'] as String,
        ciudad: json['ciudad'] as String,
        provincia: json['provincia'] as String,
        latitud: (json['latitud'] as num?)?.toDouble(),
        longitud: (json['longitud'] as num?)?.toDouble(),
      );
}

class BusquedaCatastral {
  const BusquedaCatastral(this.items, this.hayMas);
  final List<ResultadoCatastral> items;
  final bool hayMas;
}

class ComparablesApiService {
  ComparablesApiService({http.Client? client})
    : _client = client ?? http.Client();
  final http.Client _client;

  Uri _uri(String path, [Map<String, String>? query]) =>
      Uri.parse('${ApiConfig.baseUrl}/api/comparables$path')
          .replace(queryParameters: query);

  Map<String, dynamic> _read(http.Response response) {
    if (response.statusCode < 200 || response.statusCode >= 300) {
      final body = utf8.decode(response.bodyBytes).trim();
      throw ComparablesException(
        (response.statusCode == 400 ||
                response.statusCode == 409 ||
                response.statusCode == 422) &&
                body.isNotEmpty &&
                !body.startsWith('{')
            ? body
            : 'No se pudo completar la operación (${response.statusCode}).',
      );
    }
    return jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
  }

  Future<ComparablesResultado> buscar({
    required String token,
    String? expedienteId,
    double? latitud,
    double? longitud,
    String? excluirInmuebleId,
    required double radioKm,
    TipoInmueble? tipo,
    double? areaConstruidaMin,
    double? areaConstruidaMax,
    double? areaTerrenoMin,
    double? areaTerrenoMax,
    bool soloComparables = false,
  }) async {
    final response = await _client
        .get(
          _uri('', {
            'expedienteId': ?expedienteId,
            'latitud': ?latitud?.toString(),
            'longitud': ?longitud?.toString(),
            'excluirInmuebleId': ?excluirInmuebleId,
            'radioKm': radioKm.toString(),
            if (soloComparables) 'soloComparables': 'true',
            if (tipo != null) 'tipoInmueble': tipo.value.toString(),
            if (areaConstruidaMin != null)
              'areaConstruidaMin': areaConstruidaMin.toString(),
            if (areaConstruidaMax != null)
              'areaConstruidaMax': areaConstruidaMax.toString(),
            if (areaTerrenoMin != null)
              'areaTerrenoMin': areaTerrenoMin.toString(),
            if (areaTerrenoMax != null)
              'areaTerrenoMax': areaTerrenoMax.toString(),
          }),
          headers: {'Authorization': 'Bearer $token'},
        )
        .timeout(const Duration(seconds: 20));
    return ComparablesResultado.fromJson(_read(response));
  }

  Future<BusquedaCatastral> buscarCatastral(
    String token,
    String designacion,
  ) async {
    final response = await _client
        .get(
          _uri('/catastral', {'designacion': designacion}),
          headers: {'Authorization': 'Bearer $token'},
        )
        .timeout(const Duration(seconds: 20));
    final data = _read(response);
    return BusquedaCatastral(
      (data['items'] as List<dynamic>)
          .map(
            (item) => ResultadoCatastral.fromJson(item as Map<String, dynamic>),
          )
          .toList(),
      data['hayMas'] as bool,
    );
  }

  Future<void> registrar({
    required String token,
    required String expedienteId,
    required String valorDop,
    required String fechaTasacion,
  }) async {
    if (!RegExp(r'^\d{1,16}(?:\.\d{1,2})?$').hasMatch(valorDop)) {
      throw const ComparablesException(
        'Introduce un valor válido con hasta dos decimales.',
      );
    }
    valorDop = valorDop.replaceFirst(RegExp(r'^0+(?=\d)'), '');
    final response = await _client
        .put(
          _uri('/$expedienteId/tasacion'),
          headers: {
            'Authorization': 'Bearer $token',
            'Content-Type': 'application/json',
          },
          body:
              '{"valorDop":$valorDop,"fechaTasacion":${jsonEncode(fechaTasacion)}}',
        )
        .timeout(const Duration(seconds: 20));
    _read(response);
  }

  void close() => _client.close();
}
