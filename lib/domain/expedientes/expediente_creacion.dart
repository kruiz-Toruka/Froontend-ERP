import '../enums.dart';

class CreacionClienteExpediente {
  const CreacionClienteExpediente({
    required this.nombre,
    required this.apellido,
    required this.razonSocial,
    required this.tipoCliente,
    required this.tipoDocumento,
    required this.numeroDocumento,
    required this.correoElectronico,
    required this.telefono,
    required this.telefonoAlternativo,
    required this.direccion,
    required this.sector,
    required this.ciudad,
    required this.provincia,
  });

  final String nombre;
  final String apellido;
  final String? razonSocial;
  final TipoCliente tipoCliente;
  final TipoDocumentoCliente tipoDocumento;
  final String numeroDocumento;
  final String? correoElectronico;
  final String? telefono;
  final String? telefonoAlternativo;
  final String? direccion;
  final String? sector;
  final String? ciudad;
  final String? provincia;

  Map<String, dynamic> toJson() => {
    'nombre': nombre,
    'apellido': apellido,
    'razonSocial': razonSocial,
    'tipoCliente': tipoCliente.value,
    'tipoDocumento': tipoDocumento.value,
    'numeroDocumento': numeroDocumento,
    'correoElectronico': correoElectronico,
    'telefono': telefono,
    'telefonoAlternativo': telefonoAlternativo,
    'direccion': direccion,
    'sector': sector,
    'ciudad': ciudad,
    'provincia': provincia,
  };
}

class CreacionInmuebleExpediente {
  const CreacionInmuebleExpediente({
    required this.tipoInmueble,
    required this.titulo,
    required this.direccion,
    required this.sector,
    required this.ciudad,
    required this.provincia,
    required this.condominio,
    required this.unidadFuncional,
    required this.nivel,
    required this.bloque,
    required this.usoActual,
  });

  final TipoInmueble tipoInmueble;
  final String titulo;
  final String direccion;
  final String? sector;
  final String ciudad;
  final String provincia;
  final String? condominio;
  final String? unidadFuncional;
  final String? nivel;
  final String? bloque;
  final String usoActual;

  Map<String, dynamic> toJson() => {
    'tipoInmueble': tipoInmueble.value,
    'titulo': titulo,
    'direccion': direccion,
    'sector': sector,
    'ciudad': ciudad,
    'provincia': provincia,
    'condominio': condominio,
    'unidadFuncional': unidadFuncional,
    'nivel': nivel,
    'bloque': bloque,
    'usoActual': usoActual,
  };
}

class CreacionExpedienteRecepcion {
  const CreacionExpedienteRecepcion({
    required this.clienteExiste,
    required this.inmuebleExiste,
    required this.tipoServicio,
    this.clienteId,
    this.clienteNuevo,
    this.inmuebleId,
    this.inmuebleNuevo,
    this.fechaInspeccionUtc,
    this.observaciones,
    this.documentoTemporalId,
    this.honorarioDop,
  });

  final bool clienteExiste;
  final String? clienteId;
  final CreacionClienteExpediente? clienteNuevo;
  final bool inmuebleExiste;
  final String? inmuebleId;
  final CreacionInmuebleExpediente? inmuebleNuevo;
  final TipoServicio tipoServicio;
  final DateTime? fechaInspeccionUtc;
  final String? observaciones;
  final String? documentoTemporalId;
  final double? honorarioDop;

  Map<String, dynamic> toJson() => {
    'clienteExiste': clienteExiste,
    if (honorarioDop != null) 'honorarioDop': honorarioDop,
    'clienteId': clienteId,
    'clienteNuevo': clienteNuevo?.toJson(),
    'inmuebleExiste': inmuebleExiste,
    'inmuebleId': inmuebleId,
    'inmuebleNuevo': inmuebleNuevo?.toJson(),
    'tipoServicio': tipoServicio.value,
    'fechaInspeccionUtc': fechaInspeccionUtc?.toUtc().toIso8601String(),
    'observaciones': observaciones,
    if (documentoTemporalId != null) 'documentoTemporalId': documentoTemporalId,
  };
}

class ExpedienteCreacionResultado {
  const ExpedienteCreacionResultado({
    required this.expedienteId,
    required this.codigo,
    required this.clienteId,
    required this.inmuebleId,
    required this.clienteCreado,
    required this.inmuebleCreado,
    required this.estado,
    required this.etapa,
    required this.responsableActualId,
  });

  final String expedienteId;
  final String codigo;
  final String clienteId;
  final String inmuebleId;
  final bool clienteCreado;
  final bool inmuebleCreado;
  final EstadoExpediente estado;
  final EtapaExpediente etapa;
  final String responsableActualId;

  factory ExpedienteCreacionResultado.fromJson(Map<String, dynamic> json) {
    int readInt(String key) =>
        json[key] is int ? json[key] as int : int.tryParse('${json[key]}') ?? 0;

    return ExpedienteCreacionResultado(
      expedienteId: json['expedienteId']?.toString() ?? '',
      codigo: json['codigo']?.toString() ?? '',
      clienteId: json['clienteId']?.toString() ?? '',
      inmuebleId: json['inmuebleId']?.toString() ?? '',
      clienteCreado: json['clienteCreado'] == true,
      inmuebleCreado: json['inmuebleCreado'] == true,
      estado: EstadoExpediente.fromValue(readInt('estado')),
      etapa: EtapaExpediente.fromValue(readInt('etapa')),
      responsableActualId: json['responsableActualId']?.toString() ?? '',
    );
  }
}
