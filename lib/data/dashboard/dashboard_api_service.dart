import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../core/config/api_config.dart';

class DashboardMes {
  const DashboardMes({
    required this.anio,
    required this.mes,
    required this.ingresados,
    required this.entregados,
  });

  factory DashboardMes.fromJson(Map<String, dynamic> json) => DashboardMes(
    anio: json['anio'] as int,
    mes: json['mes'] as int,
    ingresados: json['ingresados'] as int,
    entregados: json['entregados'] as int,
  );

  final int anio;
  final int mes;
  final int ingresados;
  final int entregados;
}

class DashboardSeguimiento {
  const DashboardSeguimiento({
    required this.expedienteId,
    required this.codigo,
    required this.estado,
    required this.ultimoMovimientoUtc,
    this.inmueble,
  });

  factory DashboardSeguimiento.fromJson(Map<String, dynamic> json) =>
      DashboardSeguimiento(
        expedienteId: json['expedienteId'] as String,
        codigo: json['codigo'] as String,
        inmueble: json['inmueble'] as String?,
        estado: json['estado'] as int,
        ultimoMovimientoUtc: DateTime.parse(
          json['ultimoMovimientoUtc'] as String,
        ),
      );

  final String expedienteId;
  final String codigo;
  final String? inmueble;
  final int estado;
  final DateTime ultimoMovimientoUtc;
}

class DashboardVisita {
  const DashboardVisita({
    required this.expedienteId,
    required this.codigo,
    required this.fechaProgramadaUtc,
    required this.estado,
    this.direccion,
  });

  factory DashboardVisita.fromJson(Map<String, dynamic> json) =>
      DashboardVisita(
        expedienteId: json['expedienteId'] as String,
        codigo: json['codigo'] as String,
        direccion: json['direccion'] as String?,
        fechaProgramadaUtc: DateTime.parse(
          json['fechaProgramadaUtc'] as String,
        ),
        estado: json['estado'] as int,
      );

  final String expedienteId;
  final String codigo;
  final String? direccion;
  final DateTime fechaProgramadaUtc;
  final int estado;
}

class DashboardFinanzas {
  const DashboardFinanzas({
    required this.porCobrar,
    required this.cobradoMes,
    required this.expedientesSinHonorario,
  });

  factory DashboardFinanzas.fromJson(Map<String, dynamic> json) =>
      DashboardFinanzas(
        porCobrar: (json['porCobrarDop'] as num).toDouble(),
        cobradoMes: (json['cobradoMesDop'] as num).toDouble(),
        expedientesSinHonorario: json['expedientesSinHonorario'] as int,
      );

  final double porCobrar;
  final double cobradoMes;
  final int expedientesSinHonorario;
}

class DashboardResumen {
  const DashboardResumen({
    required this.expedientesActivos,
    required this.ingresadosMes,
    required this.entregadosMes,
    required this.visitasHoy,
    required this.visitasSemana,
    required this.pendientesRevision,
    required this.valorTasadoMes,
    required this.porEstado,
    required this.actividad,
    required this.seguimiento,
    required this.visitasDeHoy,
    this.finanzas,
  });

  factory DashboardResumen.fromJson(Map<String, dynamic> json) =>
      DashboardResumen(
        expedientesActivos: json['expedientesActivos'] as int,
        ingresadosMes: json['ingresadosMes'] as int,
        entregadosMes: json['entregadosMes'] as int,
        visitasHoy: json['visitasHoy'] as int,
        visitasSemana: json['visitasSemana'] as int,
        pendientesRevision: json['pendientesRevision'] as int,
        valorTasadoMes: (json['valorTasadoMesDop'] as num).toDouble(),
        porEstado: {
          for (final e in json['porEstado'] as List<dynamic>)
            (e as Map<String, dynamic>)['estado'] as int: e['cantidad'] as int,
        },
        actividad: [
          for (final m in json['actividad'] as List<dynamic>)
            DashboardMes.fromJson(m as Map<String, dynamic>),
        ],
        seguimiento: [
          for (final s in json['seguimiento'] as List<dynamic>)
            DashboardSeguimiento.fromJson(s as Map<String, dynamic>),
        ],
        visitasDeHoy: [
          for (final v in json['visitasDeHoy'] as List<dynamic>)
            DashboardVisita.fromJson(v as Map<String, dynamic>),
        ],
        finanzas: json['finanzas'] == null
            ? null
            : DashboardFinanzas.fromJson(
                json['finanzas'] as Map<String, dynamic>,
              ),
      );

  final int expedientesActivos;
  final int ingresadosMes;
  final int entregadosMes;
  final int visitasHoy;
  final int visitasSemana;
  final int pendientesRevision;
  final double valorTasadoMes;
  final Map<int, int> porEstado;
  final List<DashboardMes> actividad;
  final List<DashboardSeguimiento> seguimiento;
  final List<DashboardVisita> visitasDeHoy;
  final DashboardFinanzas? finanzas;
}

class DashboardApiService {
  DashboardApiService({http.Client? client})
    : _client = client ?? http.Client();
  final http.Client _client;

  Future<DashboardResumen> obtenerResumen(String token) async {
    final response = await _client
        .get(
          Uri.parse('${ApiConfig.baseUrl}/api/dashboard/resumen'),
          headers: {
            'Authorization': 'Bearer $token',
            'Accept': 'application/json',
          },
        )
        .timeout(const Duration(seconds: 30));
    if (response.statusCode != 200) {
      throw Exception('No se pudo cargar el resumen (${response.statusCode}).');
    }
    return DashboardResumen.fromJson(
      jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>,
    );
  }

  void close() => _client.close();
}
