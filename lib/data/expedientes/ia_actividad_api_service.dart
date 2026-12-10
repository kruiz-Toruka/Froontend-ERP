import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../core/config/api_config.dart';
import '../../domain/enums.dart';
import 'bandeja_revision_api_service.dart' show Pagina;

class IaExtraccionItem {
  const IaExtraccionItem({
    required this.expedienteId,
    required this.codigoExpediente,
    required this.tipo,
    required this.nombreArchivo,
    required this.estado,
    required this.totalDatos,
    required this.datosValidados,
    required this.datosBajaConfianza,
    this.error,
    this.procesadoEnUtc,
  });

  final String expedienteId;
  final String codigoExpediente;
  final TipoDocumento tipo;
  final String nombreArchivo;
  final int estado;
  final String? error;
  final int totalDatos;
  final int datosValidados;
  final int datosBajaConfianza;
  final DateTime? procesadoEnUtc;

  String get estadoLabel => switch (estado) {
    1 => 'Pendiente',
    2 => 'Procesando',
    3 => 'Datos por validar',
    4 => 'Validado',
    5 => 'Rechazado',
    _ => 'Error',
  };

  factory IaExtraccionItem.fromJson(Map<String, dynamic> json) =>
      IaExtraccionItem(
        expedienteId: json['expedienteId'] as String,
        codigoExpediente: json['codigoExpediente'] as String? ?? '',
        tipo: TipoDocumento.fromValue(json['tipoDocumento'] as int),
        nombreArchivo: json['nombreArchivo'] as String? ?? 'Documento',
        estado: json['estado'] as int,
        error: json['error'] as String?,
        totalDatos: json['totalDatos'] as int? ?? 0,
        datosValidados: json['datosValidados'] as int? ?? 0,
        datosBajaConfianza: json['datosBajaConfianza'] as int? ?? 0,
        procesadoEnUtc: json['procesadoEnUtc'] == null
            ? null
            : DateTime.parse(json['procesadoEnUtc'] as String),
      );
}

class IaTranscripcionItem {
  const IaTranscripcionItem({
    required this.expedienteId,
    required this.codigoExpediente,
    required this.estado,
    required this.totalDatos,
    required this.datosPendientes,
    required this.fechaCapturaUtc,
    this.texto,
    this.error,
    this.duracionSegundos,
    this.confianzaPromedio,
    this.nombreTasador,
  });

  final String expedienteId;
  final String codigoExpediente;
  final int estado;
  final String? texto;
  final String? error;
  final int? duracionSegundos;
  final double? confianzaPromedio;
  final int totalDatos;
  final int datosPendientes;
  final String? nombreTasador;
  final DateTime fechaCapturaUtc;

  String get estadoLabel => switch (estado) {
    1 => 'Pendiente',
    2 => 'Transcribiendo',
    3 => 'Por validar',
    4 => 'Validado',
    5 => 'Rechazado',
    _ => 'Error',
  };

  factory IaTranscripcionItem.fromJson(Map<String, dynamic> json) =>
      IaTranscripcionItem(
        expedienteId: json['expedienteId'] as String,
        codigoExpediente: json['codigoExpediente'] as String? ?? '',
        estado: json['estado'] as int,
        texto: json['texto'] as String?,
        error: json['error'] as String?,
        duracionSegundos: json['duracionSegundos'] as int?,
        confianzaPromedio: (json['confianzaPromedio'] as num?)?.toDouble(),
        totalDatos: json['totalDatos'] as int? ?? 0,
        datosPendientes: json['datosPendientes'] as int? ?? 0,
        nombreTasador: json['nombreTasador'] as String?,
        fechaCapturaUtc: DateTime.parse(json['fechaCapturaUtc'] as String),
      );
}

class IaResumen {
  const IaResumen({
    this.documentosProcesados = 0,
    this.documentosConDatosPorValidar = 0,
    this.documentosConError = 0,
    this.datosBajaConfianza = 0,
    this.notasDeVozTranscritas = 0,
    this.notasDeVozConError = 0,
    this.datosDeVozPorValidar = 0,
  });

  final int documentosProcesados;
  final int documentosConDatosPorValidar;
  final int documentosConError;
  final int datosBajaConfianza;
  final int notasDeVozTranscritas;
  final int notasDeVozConError;
  final int datosDeVozPorValidar;

  factory IaResumen.fromJson(Map<String, dynamic> json) => IaResumen(
    documentosProcesados: json['documentosProcesados'] as int? ?? 0,
    documentosConDatosPorValidar:
        json['documentosConDatosPorValidar'] as int? ?? 0,
    documentosConError: json['documentosConError'] as int? ?? 0,
    datosBajaConfianza: json['datosBajaConfianza'] as int? ?? 0,
    notasDeVozTranscritas: json['notasDeVozTranscritas'] as int? ?? 0,
    notasDeVozConError: json['notasDeVozConError'] as int? ?? 0,
    datosDeVozPorValidar: json['datosDeVozPorValidar'] as int? ?? 0,
  );
}

class IaActividadApiService {
  IaActividadApiService({http.Client? client})
    : _client = client ?? http.Client();
  final http.Client _client;

  Future<Map<String, dynamic>> _get(
    String token,
    String path, [
    Map<String, String>? query,
  ]) async {
    final response = await _client
        .get(
          Uri.parse('${ApiConfig.baseUrl}/api/revision/$path')
              .replace(queryParameters: query),
          headers: {
            'Authorization': 'Bearer $token',
            'Accept': 'application/json',
          },
        )
        .timeout(const Duration(seconds: 30));
    if (response.statusCode != 200) {
      throw Exception(
        response.statusCode == 403
            ? 'No tienes permiso para ver esta información.'
            : 'El servidor respondió con error ${response.statusCode}.',
      );
    }
    return jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
  }

  Future<IaResumen> resumen(String token) async =>
      IaResumen.fromJson(await _get(token, 'ia/resumen'));

  // `soloAtencion` equivale a FiltroExtraccionIa.RequierenAtencion (2); si no, Todas (1).
  Future<Pagina<IaExtraccionItem>> extracciones(
    String token, {
    required bool soloAtencion,
    int pagina = 1,
    int tamanoPagina = 10,
  }) async => Pagina.fromJson(
    await _get(token, 'ia/extracciones', {
      'filtro': soloAtencion ? '2' : '1',
      'pagina': '$pagina',
      'tamanoPagina': '$tamanoPagina',
    }),
    IaExtraccionItem.fromJson,
  );

  Future<Pagina<IaTranscripcionItem>> transcripciones(
    String token, {
    int pagina = 1,
    int tamanoPagina = 10,
  }) async => Pagina.fromJson(
    await _get(token, 'ia/transcripciones', {
      'pagina': '$pagina',
      'tamanoPagina': '$tamanoPagina',
    }),
    IaTranscripcionItem.fromJson,
  );

  void close() => _client.close();
}
