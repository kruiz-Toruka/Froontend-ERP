import '../enums.dart';

dynamic _jsonValue(Map<String, dynamic> json, String camelKey) {
  if (json.containsKey(camelKey)) return json[camelKey];
  final pascalKey = camelKey.isEmpty
      ? camelKey
      : '${camelKey[0].toUpperCase()}${camelKey.substring(1)}';
  return json[pascalKey];
}

Map<String, dynamic> _jsonMap(Map<String, dynamic> json, String key) {
  final value = _jsonValue(json, key);
  return value is Map<String, dynamic>
      ? value
      : value is Map
      ? Map<String, dynamic>.from(value)
      : const {};
}

int _jsonInt(Map<String, dynamic> json, String key) {
  final value = _jsonValue(json, key);
  if (value is int) return value;
  return int.tryParse('$value') ?? 0;
}

bool _jsonBool(Map<String, dynamic> json, String key) =>
    _jsonValue(json, key) == true;

String? _jsonString(Map<String, dynamic> json, String key) {
  final value = _jsonValue(json, key);
  return value is String ? value : value?.toString();
}

DateTime? _jsonDate(Map<String, dynamic> json, String key) {
  final value = _jsonString(json, key);
  return value == null ? null : DateTime.tryParse(value);
}

class ExpedienteResponsable {
  const ExpedienteResponsable({
    required this.id,
    required this.nombreCompleto,
    this.codigoEmpleado,
    this.correoElectronico,
    this.roles = const [],
  });

  final String id;
  final String nombreCompleto;
  final String? codigoEmpleado;
  final String? correoElectronico;
  final List<String> roles;

  factory ExpedienteResponsable.fromJson(Map<String, dynamic> json) {
    return ExpedienteResponsable(
      id: _jsonString(json, 'id') ?? '',
      nombreCompleto: _jsonString(json, 'nombreCompleto') ?? '',
      codigoEmpleado: _jsonString(json, 'codigoEmpleado'),
      correoElectronico: _jsonString(json, 'correoElectronico'),
      roles: (_jsonValue(json, 'roles') as List<dynamic>? ?? const [])
          .map((item) => item.toString())
          .toList(),
    );
  }
}

class ExpedienteClienteDetalle {
  const ExpedienteClienteDetalle({
    required this.id,
    required this.tipoCliente,
    required this.nombreCompleto,
    required this.tipoDocumento,
    required this.numeroDocumento,
    required this.activo,
    this.razonSocial,
    this.correoElectronico,
    this.telefono,
    this.telefonoAlternativo,
    this.direccion,
    this.sector,
    this.ciudad,
    this.provincia,
  });

  final String id;
  final TipoCliente tipoCliente;
  final String nombreCompleto;
  final String? razonSocial;
  final TipoDocumentoCliente tipoDocumento;
  final String numeroDocumento;
  final String? correoElectronico;
  final String? telefono;
  final String? telefonoAlternativo;
  final String? direccion;
  final String? sector;
  final String? ciudad;
  final String? provincia;
  final bool activo;

  factory ExpedienteClienteDetalle.fromJson(Map<String, dynamic> json) {
    return ExpedienteClienteDetalle(
      id: _jsonString(json, 'id') ?? '',
      tipoCliente: TipoCliente.fromValue(_jsonInt(json, 'tipoCliente')),
      nombreCompleto: _jsonString(json, 'nombreCompleto') ?? '',
      razonSocial: _jsonString(json, 'razonSocial'),
      tipoDocumento: TipoDocumentoCliente.fromValue(
        _jsonInt(json, 'tipoDocumento'),
      ),
      numeroDocumento: _jsonString(json, 'numeroDocumento') ?? '',
      correoElectronico: _jsonString(json, 'correoElectronico'),
      telefono: _jsonString(json, 'telefono'),
      telefonoAlternativo: _jsonString(json, 'telefonoAlternativo'),
      direccion: _jsonString(json, 'direccion'),
      sector: _jsonString(json, 'sector'),
      ciudad: _jsonString(json, 'ciudad'),
      provincia: _jsonString(json, 'provincia'),
      activo: _jsonBool(json, 'activo'),
    );
  }
}

class ExpedienteInmuebleDetalle {
  const ExpedienteInmuebleDetalle({
    required this.id,
    required this.titulo,
    required this.tipoInmueble,
    required this.direccion,
    required this.ciudad,
    required this.provincia,
    required this.areaTerreno,
    required this.areaConstruida,
    required this.anioConstruccion,
    required this.usoActual,
    this.sector,
    this.coordenadas,
    this.latitud,
    this.longitud,
    this.altitudMetros,
    this.googlePlaceId,
    this.direccionGoogle,
    this.precisionUbicacionMetros,
    this.fuenteUbicacion,
    this.ubicacionActualizadaEnUtc,
    this.designacionCatastral,
    this.condominio,
    this.unidadFuncional,
    this.fotoPortadaUrl,
  });

  final String id;
  final String titulo;
  final TipoInmueble tipoInmueble;
  final String direccion;
  final String? sector;
  final String ciudad;
  final String provincia;
  final String? coordenadas;
  final double? latitud;
  final double? longitud;
  final double? altitudMetros;
  final String? googlePlaceId;
  final String? direccionGoogle;
  final double? precisionUbicacionMetros;
  final String? fuenteUbicacion;
  final DateTime? ubicacionActualizadaEnUtc;
  final String? designacionCatastral;
  final String? condominio;
  final String? unidadFuncional;
  final String? fotoPortadaUrl;
  final double areaTerreno;
  final double areaConstruida;
  final int anioConstruccion;
  final String usoActual;

  factory ExpedienteInmuebleDetalle.fromJson(Map<String, dynamic> json) {
    return ExpedienteInmuebleDetalle(
      id: _jsonString(json, 'id') ?? '',
      titulo: _jsonString(json, 'titulo') ?? '',
      tipoInmueble: TipoInmueble.fromValue(_jsonInt(json, 'tipoInmueble')),
      direccion: _jsonString(json, 'direccion') ?? '',
      sector: _jsonString(json, 'sector'),
      ciudad: _jsonString(json, 'ciudad') ?? '',
      provincia: _jsonString(json, 'provincia') ?? '',
      coordenadas: _jsonString(json, 'coordenadas'),
      latitud: (_jsonValue(json, 'latitud') as num?)?.toDouble(),
      longitud: (_jsonValue(json, 'longitud') as num?)?.toDouble(),
      altitudMetros: (_jsonValue(json, 'altitudMetros') as num?)?.toDouble(),
      googlePlaceId: _jsonString(json, 'googlePlaceId'),
      direccionGoogle: _jsonString(json, 'direccionGoogle'),
      precisionUbicacionMetros:
          (_jsonValue(json, 'precisionUbicacionMetros') as num?)?.toDouble(),
      fuenteUbicacion: _jsonString(json, 'fuenteUbicacion'),
      ubicacionActualizadaEnUtc: _jsonDate(json, 'ubicacionActualizadaEnUtc'),
      designacionCatastral: _jsonString(json, 'designacionCatastral'),
      condominio: _jsonString(json, 'condominio'),
      unidadFuncional: _jsonString(json, 'unidadFuncional'),
      fotoPortadaUrl: _jsonString(json, 'fotoPortadaUrl'),
      areaTerreno:
          (_jsonValue(json, 'areaTerreno') as num?)?.toDouble() ??
          double.tryParse('${_jsonValue(json, 'areaTerreno')}') ??
          0,
      areaConstruida:
          (_jsonValue(json, 'areaConstruida') as num?)?.toDouble() ??
          double.tryParse('${_jsonValue(json, 'areaConstruida')}') ??
          0,
      anioConstruccion: _jsonInt(json, 'anioConstruccion'),
      usoActual: _jsonString(json, 'usoActual') ?? '',
    );
  }
}

class ExpedienteAsignacionDetalle {
  const ExpedienteAsignacionDetalle({
    required this.id,
    required this.etapa,
    required this.estado,
    required this.usuario,
    required this.asignadoPor,
    required this.asignadoEnUtc,
    this.finalizadoEnUtc,
    this.observacion,
  });

  final String id;
  final EtapaExpediente etapa;
  final EstadoAsignacion estado;
  final ExpedienteResponsable usuario;
  final ExpedienteResponsable asignadoPor;
  final DateTime asignadoEnUtc;
  final DateTime? finalizadoEnUtc;
  final String? observacion;

  factory ExpedienteAsignacionDetalle.fromJson(Map<String, dynamic> json) {
    int intValue(String key) =>
        json[key] is int ? json[key] as int : int.tryParse('${json[key]}') ?? 0;
    return ExpedienteAsignacionDetalle(
      id: json['id']?.toString() ?? '',
      etapa: EtapaExpediente.fromValue(intValue('etapa')),
      estado: EstadoAsignacion.fromValue(intValue('estado')),
      usuario: ExpedienteResponsable.fromJson(
        json['usuario'] as Map<String, dynamic>,
      ),
      asignadoPor: ExpedienteResponsable.fromJson(
        json['asignadoPor'] as Map<String, dynamic>,
      ),
      asignadoEnUtc: DateTime.parse(json['asignadoEnUtc'].toString()),
      finalizadoEnUtc: json['finalizadoEnUtc'] == null
          ? null
          : DateTime.tryParse(json['finalizadoEnUtc'].toString()),
      observacion: json['observacion']?.toString(),
    );
  }
}

class ExpedienteMovimientoDetalle {
  const ExpedienteMovimientoDetalle({
    required this.id,
    required this.tipoMovimiento,
    required this.usuario,
    required this.creadoEnUtc,
    this.estadoAnterior,
    this.estadoNuevo,
    this.etapaAnterior,
    this.etapaNueva,
    this.responsableAnterior,
    this.responsableNuevo,
    this.comentario,
  });

  final String id;
  final TipoMovimientoExpediente tipoMovimiento;
  final ExpedienteResponsable usuario;
  final DateTime creadoEnUtc;
  final EstadoExpediente? estadoAnterior;
  final EstadoExpediente? estadoNuevo;
  final EtapaExpediente? etapaAnterior;
  final EtapaExpediente? etapaNueva;
  final ExpedienteResponsable? responsableAnterior;
  final ExpedienteResponsable? responsableNuevo;
  final String? comentario;

  factory ExpedienteMovimientoDetalle.fromJson(Map<String, dynamic> json) {
    int intValue(String key) =>
        json[key] is int ? json[key] as int : int.tryParse('${json[key]}') ?? 0;
    return ExpedienteMovimientoDetalle(
      id: json['id']?.toString() ?? '',
      tipoMovimiento: TipoMovimientoExpediente.fromValue(
        intValue('tipoMovimiento'),
      ),
      usuario: ExpedienteResponsable.fromJson(
        json['usuario'] as Map<String, dynamic>,
      ),
      creadoEnUtc: DateTime.parse(json['creadoEnUtc'].toString()),
      estadoAnterior: json['estadoAnterior'] == null
          ? null
          : EstadoExpediente.fromValue(intValue('estadoAnterior')),
      estadoNuevo: json['estadoNuevo'] == null
          ? null
          : EstadoExpediente.fromValue(intValue('estadoNuevo')),
      etapaAnterior: json['etapaAnterior'] == null
          ? null
          : EtapaExpediente.fromValue(intValue('etapaAnterior')),
      etapaNueva: json['etapaNueva'] == null
          ? null
          : EtapaExpediente.fromValue(intValue('etapaNueva')),
      responsableAnterior: json['responsableAnterior'] == null
          ? null
          : ExpedienteResponsable.fromJson(
              json['responsableAnterior'] as Map<String, dynamic>,
            ),
      responsableNuevo: json['responsableNuevo'] == null
          ? null
          : ExpedienteResponsable.fromJson(
              json['responsableNuevo'] as Map<String, dynamic>,
            ),
      comentario: json['comentario']?.toString(),
    );
  }
}

class ExpedienteDocumentoDetalle {
  const ExpedienteDocumentoDetalle({
    required this.id,
    required this.tipoDocumento,
    required this.nombreVisible,
    required this.estado,
    required this.requiereRevision,
    required this.fechaCreacionUtc,
    required this.puedeDescargar,
    this.ladoDocumento,
    this.fechaVencimiento,
    this.descripcion,
    this.fechaModificacionUtc,
    this.creadoPor,
  });

  final String id;
  final TipoDocumento tipoDocumento;
  final String nombreVisible;
  final LadoDocumento? ladoDocumento;
  final EstadoDocumento estado;
  final bool requiereRevision;
  final DateTime? fechaVencimiento;
  final String? descripcion;
  final DateTime fechaCreacionUtc;
  final DateTime? fechaModificacionUtc;
  final ExpedienteResponsable? creadoPor;
  final bool puedeDescargar;

  factory ExpedienteDocumentoDetalle.fromJson(Map<String, dynamic> json) {
    int intValue(String key) =>
        json[key] is int ? json[key] as int : int.tryParse('${json[key]}') ?? 0;
    return ExpedienteDocumentoDetalle(
      id: json['id']?.toString() ?? '',
      tipoDocumento: TipoDocumento.fromValue(intValue('tipoDocumento')),
      nombreVisible: json['nombreVisible']?.toString() ?? '',
      ladoDocumento: json['ladoDocumento'] == null
          ? null
          : LadoDocumento.fromValue(intValue('ladoDocumento')),
      estado: EstadoDocumento.fromValue(intValue('estado')),
      requiereRevision: json['requiereRevision'] == true,
      fechaVencimiento: json['fechaVencimiento'] == null
          ? null
          : DateTime.tryParse(json['fechaVencimiento'].toString()),
      descripcion: json['descripcion']?.toString(),
      fechaCreacionUtc: DateTime.parse(json['fechaCreacionUtc'].toString()),
      fechaModificacionUtc: json['fechaModificacionUtc'] == null
          ? null
          : DateTime.tryParse(json['fechaModificacionUtc'].toString()),
      creadoPor: json['creadoPor'] == null
          ? null
          : ExpedienteResponsable.fromJson(
              json['creadoPor'] as Map<String, dynamic>,
            ),
      puedeDescargar: json['puedeDescargar'] == true,
    );
  }
}

class ExpedientePermisosDetalle {
  const ExpedientePermisosDetalle({
    required this.puedeEditar,
    required this.puedeAsignarTasador,
    required this.puedeAsignarRevisor,
    required this.puedeAsignarResponsableComparables,
    required this.puedeAsignarFirmante,
    required this.puedeCompletarInspeccion,
    required this.puedeEnviarARevision,
    required this.puedeAprobarRevision,
    required this.puedeFirmar,
    required this.puedeEntregar,
    required this.puedeCancelar,
    required this.puedeSubirDocumentos,
    required this.puedeVerDocumentos,
    this.puedeRegistrarTasacion = false,
    this.puedeCompletarComparables = false,
    this.puedeDevolverRevision = false,
  });

  final bool puedeEditar;
  final bool puedeAsignarTasador;
  final bool puedeAsignarRevisor;
  final bool puedeAsignarResponsableComparables;
  final bool puedeAsignarFirmante;
  final bool puedeCompletarInspeccion;
  final bool puedeEnviarARevision;
  final bool puedeAprobarRevision;
  final bool puedeFirmar;
  final bool puedeEntregar;
  final bool puedeCancelar;
  final bool puedeSubirDocumentos;
  final bool puedeVerDocumentos;
  final bool puedeRegistrarTasacion;
  final bool puedeCompletarComparables;
  final bool puedeDevolverRevision;

  factory ExpedientePermisosDetalle.fromJson(Map<String, dynamic> json) {
    return ExpedientePermisosDetalle(
      puedeEditar: _jsonBool(json, 'puedeEditar'),
      puedeAsignarTasador: _jsonBool(json, 'puedeAsignarTasador'),
      puedeAsignarRevisor: _jsonBool(json, 'puedeAsignarRevisor'),
      puedeAsignarResponsableComparables: _jsonBool(
        json,
        'puedeAsignarResponsableComparables',
      ),
      puedeAsignarFirmante: _jsonBool(json, 'puedeAsignarFirmante'),
      puedeCompletarInspeccion: _jsonBool(json, 'puedeCompletarInspeccion'),
      puedeEnviarARevision: _jsonBool(json, 'puedeEnviarARevision'),
      puedeAprobarRevision: _jsonBool(json, 'puedeAprobarRevision'),
      puedeFirmar: _jsonBool(json, 'puedeFirmar'),
      puedeEntregar: _jsonBool(json, 'puedeEntregar'),
      puedeCancelar: _jsonBool(json, 'puedeCancelar'),
      puedeSubirDocumentos: _jsonBool(json, 'puedeSubirDocumentos'),
      puedeVerDocumentos: _jsonBool(json, 'puedeVerDocumentos'),
      puedeRegistrarTasacion: _jsonBool(json, 'puedeRegistrarTasacion'),
      puedeCompletarComparables: _jsonBool(
        json,
        'puedeCompletarComparables',
      ),
      puedeDevolverRevision: _jsonBool(json, 'puedeDevolverRevision'),
    );
  }
}

class ExpedienteDetalle {
  const ExpedienteDetalle({
    required this.id,
    required this.codigo,
    required this.tipoServicio,
    required this.estado,
    required this.etapa,
    required this.activo,
    required this.fechaRecepcionUtc,
    required this.cliente,
    required this.inmueble,
    required this.creadoPor,
    required this.asignaciones,
    required this.movimientos,
    required this.documentos,
    required this.permisos,
    this.responsableActual,
    this.tasador,
    this.revisor,
    this.firmante,
    this.responsableRecepcion,
    this.responsableAdministracion,
    this.actualizadoPor,
    this.fechaInspeccionUtc,
    this.fechaEntregaEstimadaUtc,
    this.fechaEntregaRealUtc,
    this.actualizadoEnUtc,
    this.observaciones,
    this.valorTasacionDop,
    this.fechaTasacion,
  });

  final String id;
  final String codigo;
  final TipoServicio tipoServicio;
  final EstadoExpediente estado;
  final EtapaExpediente etapa;
  final bool activo;
  final DateTime fechaRecepcionUtc;
  final ExpedienteClienteDetalle cliente;
  final ExpedienteInmuebleDetalle inmueble;
  final ExpedienteResponsable? responsableActual;
  final ExpedienteResponsable? tasador;
  final ExpedienteResponsable? revisor;
  final ExpedienteResponsable? firmante;
  final ExpedienteResponsable? responsableRecepcion;
  final ExpedienteResponsable? responsableAdministracion;
  final ExpedienteResponsable creadoPor;
  final ExpedienteResponsable? actualizadoPor;
  final DateTime? fechaInspeccionUtc;
  final DateTime? fechaEntregaEstimadaUtc;
  final DateTime? fechaEntregaRealUtc;
  final DateTime? actualizadoEnUtc;
  final String? observaciones;
  final double? valorTasacionDop;
  final DateTime? fechaTasacion;
  final List<ExpedienteAsignacionDetalle> asignaciones;
  final List<ExpedienteMovimientoDetalle> movimientos;
  final List<ExpedienteDocumentoDetalle> documentos;
  final ExpedientePermisosDetalle permisos;

  factory ExpedienteDetalle.fromJson(Map<String, dynamic> json) {
    ExpedienteResponsable? responsable(String key) {
      final value = _jsonValue(json, key);
      if (value is Map<String, dynamic>) {
        return ExpedienteResponsable.fromJson(value);
      }
      if (value is Map) {
        return ExpedienteResponsable.fromJson(Map<String, dynamic>.from(value));
      }
      return null;
    }

    final clienteJson = _jsonMap(json, 'clienteDto');
    final inmuebleJson = _jsonMap(json, 'inmuebleDto');
    final permisosJson = _jsonMap(json, 'permisos');
    final asignacionesValue =
        _jsonValue(json, 'asignaciones') as List<dynamic>? ?? const [];
    final movimientosValue =
        _jsonValue(json, 'movimientos') as List<dynamic>? ?? const [];
    final documentosValue =
        _jsonValue(json, 'documentos') as List<dynamic>? ?? const [];

    return ExpedienteDetalle(
      id: _jsonString(json, 'id') ?? '',
      codigo: _jsonString(json, 'codigo') ?? '',
      tipoServicio: TipoServicio.fromValue(_jsonInt(json, 'tipoServicio')),
      estado: EstadoExpediente.fromValue(_jsonInt(json, 'estado')),
      etapa: EtapaExpediente.fromValue(_jsonInt(json, 'etapa')),
      activo: _jsonBool(json, 'activo'),
      fechaRecepcionUtc:
          _jsonDate(json, 'fechaRecepcionUtc') ??
          DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
      cliente: ExpedienteClienteDetalle.fromJson(clienteJson),
      inmueble: ExpedienteInmuebleDetalle.fromJson(inmuebleJson),
      responsableActual: responsable('responsableActual'),
      tasador: responsable('tasador'),
      revisor: responsable('revisor'),
      firmante: responsable('firmante'),
      responsableRecepcion: responsable('responsableRecepcion'),
      responsableAdministracion: responsable('responsableAdministracion'),
      creadoPor: ExpedienteResponsable.fromJson(_jsonMap(json, 'creadoPor')),
      actualizadoPor: responsable('actualizadoPor'),
      fechaInspeccionUtc: _jsonDate(json, 'fechaInspeccionUtc'),
      fechaEntregaEstimadaUtc: _jsonDate(json, 'fechaEntregaEstimadaUtc'),
      fechaEntregaRealUtc: _jsonDate(json, 'fechaEntregaRealUtc'),
      actualizadoEnUtc: _jsonDate(json, 'actualizadoEnUtc'),
      valorTasacionDop: (_jsonValue(json, 'valorTasacionDop') as num?)
          ?.toDouble(),
      fechaTasacion: _jsonDate(json, 'fechaTasacion'),
      observaciones: _jsonString(json, 'observaciones'),
      asignaciones: asignacionesValue
          .map(
            (item) => ExpedienteAsignacionDetalle.fromJson(
              item is Map<String, dynamic>
                  ? item
                  : Map<String, dynamic>.from(item as Map),
            ),
          )
          .toList(),
      movimientos: movimientosValue
          .map(
            (item) => ExpedienteMovimientoDetalle.fromJson(
              item is Map<String, dynamic>
                  ? item
                  : Map<String, dynamic>.from(item as Map),
            ),
          )
          .toList(),
      documentos: documentosValue
          .map(
            (item) => ExpedienteDocumentoDetalle.fromJson(
              item is Map<String, dynamic>
                  ? item
                  : Map<String, dynamic>.from(item as Map),
            ),
          )
          .toList(),
      permisos: ExpedientePermisosDetalle.fromJson(permisosJson),
    );
  }
}
