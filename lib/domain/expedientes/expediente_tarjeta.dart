import '../enums.dart';

class ExpedienteTarjeta {
  const ExpedienteTarjeta({
    required this.id,
    required this.codigo,
    required this.tipoInmueble,
    required this.titulo,
    required this.sector,
    required this.ciudad,
    required this.nombreCliente,
    required this.activo,
    required this.estado,
    required this.etapa,
    required this.nombreTasador,
    required this.creadoPor,
    required this.fechaRecepcionUtc,
    required this.fechaInspeccionUtc,
    required this.fechaEntregaEstimadaUtc,
    required this.actualizadoEnUtc,
    required this.fotoPortadaUrl,
    this.tipoServicio = TipoServicio.otro,
    this.nombreRevisor,
    this.nombreFirmante,
    this.direccion,
    this.areaConstruida,
    this.areaTerreno,
    this.anioConstruccion,
    this.valorTasacionDop,
    this.totalFotos = 0,
  });

  final String id;
  final String codigo;
  final TipoInmueble tipoInmueble;
  final String titulo;
  final String sector;
  final String ciudad;
  final String nombreCliente;
  final bool activo;
  final EstadoExpediente estado;
  final EtapaExpediente etapa;
  final String? nombreTasador;
  final String creadoPor;
  final String? fechaRecepcionUtc;
  final String? fechaInspeccionUtc;
  final String? fechaEntregaEstimadaUtc;
  final String? actualizadoEnUtc;
  final String? fotoPortadaUrl;
  final TipoServicio tipoServicio;
  final String? nombreRevisor;
  final String? nombreFirmante;
  final String? direccion;
  final double? areaConstruida;
  final double? areaTerreno;
  final int? anioConstruccion;
  final double? valorTasacionDop;
  final int totalFotos;

  factory ExpedienteTarjeta.fromJson(Map<String, dynamic> json) {
    String? nullableString(String key) {
      final value = json[key];
      return value is String ? value : null;
    }

    return ExpedienteTarjeta(
      id: json['id']?.toString() ?? '',
      codigo: json['codigo']?.toString() ?? '',
      tipoInmueble: TipoInmueble.fromValue(
        json['tipoInmueble'] is int ? json['tipoInmueble'] as int : 0,
      ),
      titulo: json['titulo']?.toString() ?? '',
      sector: json['sector']?.toString() ?? '',
      ciudad: json['ciudad']?.toString() ?? '',
      nombreCliente: json['nombreCliente']?.toString() ?? '',
      activo: json['activo'] == true,
      estado: EstadoExpediente.fromValue(
        json['estado'] is int ? json['estado'] as int : 0,
      ),
      etapa: EtapaExpediente.fromValue(
        json['etapa'] is int ? json['etapa'] as int : 0,
      ),
      nombreTasador: nullableString('nombreTasador'),
      creadoPor: json['creadoPor']?.toString() ?? '',
      fechaRecepcionUtc: nullableString('fechaRecepcionUtc'),
      fechaInspeccionUtc: nullableString('fechaInspeccionUtc'),
      fechaEntregaEstimadaUtc: nullableString('fechaEntregaEstimadaUtc'),
      actualizadoEnUtc: nullableString('actualizadoEnUtc'),
      fotoPortadaUrl: nullableString('fotoPortadaUrl'),
      tipoServicio: TipoServicio.fromValue(
        json['tipoServicio'] is int ? json['tipoServicio'] as int : 99,
      ),
      nombreRevisor: nullableString('nombreRevisor'),
      nombreFirmante: nullableString('nombreFirmante'),
      direccion: nullableString('direccion'),
      areaConstruida: (json['areaConstruida'] as num?)?.toDouble(),
      areaTerreno: (json['areaTerreno'] as num?)?.toDouble(),
      anioConstruccion: json['anioConstruccion'] as int?,
      valorTasacionDop: (json['valorTasacionDop'] as num?)?.toDouble(),
      totalFotos: json['totalFotos'] is int ? json['totalFotos'] as int : 0,
    );
  }
}
