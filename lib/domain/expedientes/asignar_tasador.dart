import '../enums.dart';

class AsignarTasadorRequest {
  const AsignarTasadorRequest({
    required this.tasadorId,
    required this.fechaInspeccionUtc,
    this.observacion,
  });

  final String tasadorId;
  final DateTime fechaInspeccionUtc;
  final String? observacion;

  Map<String, dynamic> toJson() => {
    'tasadorId': tasadorId,
    'fechaInspeccionUtc': fechaInspeccionUtc.toUtc().toIso8601String(),
    'observacion': observacion,
  };
}

class AsignarTasadorResultado {
  const AsignarTasadorResultado({
    required this.expedienteId,
    required this.codigo,
    required this.tasadorId,
    required this.nombreTasador,
    required this.estado,
    required this.etapa,
    required this.fechaInspeccionUtc,
  });

  final String expedienteId;
  final String codigo;
  final String tasadorId;
  final String nombreTasador;
  final EstadoExpediente estado;
  final EtapaExpediente etapa;
  final DateTime fechaInspeccionUtc;

  factory AsignarTasadorResultado.fromJson(Map<String, dynamic> json) {
    int readInt(String key) => json[key] is int
        ? json[key] as int
        : int.tryParse(json[key]?.toString() ?? '') ?? 0;

    return AsignarTasadorResultado(
      expedienteId: json['expedienteId']?.toString() ?? '',
      codigo: json['codigo']?.toString() ?? '',
      tasadorId: json['tasadorId']?.toString() ?? '',
      nombreTasador: json['nombreTasador']?.toString() ?? '',
      estado: EstadoExpediente.fromValue(readInt('estado')),
      etapa: EtapaExpediente.fromValue(readInt('etapa')),
      fechaInspeccionUtc:
          DateTime.tryParse(json['fechaInspeccionUtc']?.toString() ?? '') ??
          DateTime.now().toUtc(),
    );
  }
}
