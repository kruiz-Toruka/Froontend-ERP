import '../enums.dart';

String? _string(Map<String, dynamic> json, String key) {
  final value = json[key];
  return value is String && value.isNotEmpty ? value : null;
}

int _int(Map<String, dynamic> json, String key) {
  final value = json[key];
  return value is num ? value.toInt() : 0;
}

double? _double(Map<String, dynamic> json, String key) {
  final value = json[key];
  return value is num ? value.toDouble() : null;
}

List<T> _list<T>(
  Map<String, dynamic> json,
  String key,
  T Function(Map<String, dynamic>) parse,
) {
  final value = json[key];
  if (value is! List) return const [];
  return value.whereType<Map<String, dynamic>>().map(parse).toList();
}

class ClienteResumen {
  const ClienteResumen({
    required this.id,
    required this.tipoCliente,
    required this.nombreCompleto,
    required this.razonSocial,
    required this.tipoDocumento,
    required this.numeroDocumento,
    required this.correoElectronico,
    required this.telefono,
    required this.direccion,
    required this.sector,
    required this.ciudad,
    required this.provincia,
    required this.activo,
    required this.cantidadInmuebles,
    required this.cantidadDocumentos,
    required this.creadoEnUtc,
  });

  final String id;
  final TipoCliente tipoCliente;
  final String nombreCompleto;
  final String? razonSocial;
  final TipoDocumentoCliente tipoDocumento;
  final String numeroDocumento;
  final String? correoElectronico;
  final String? telefono;
  final String? direccion;
  final String? sector;
  final String? ciudad;
  final String? provincia;
  final bool activo;
  final int cantidadInmuebles;
  final int cantidadDocumentos;
  final String? creadoEnUtc;

  String get ubicacion =>
      [sector, ciudad, provincia].whereType<String>().join(' · ');

  factory ClienteResumen.fromJson(Map<String, dynamic> json) {
    return ClienteResumen(
      id: json['id']?.toString() ?? '',
      tipoCliente: TipoCliente.fromValue(_int(json, 'tipoCliente')),
      nombreCompleto: json['nombreCompleto']?.toString() ?? '',
      razonSocial: _string(json, 'razonSocial'),
      tipoDocumento: TipoDocumentoCliente.fromValue(
        _int(json, 'tipoDocumento'),
      ),
      numeroDocumento: json['numeroDocumento']?.toString() ?? '',
      correoElectronico: _string(json, 'correoElectronico'),
      telefono: _string(json, 'telefono'),
      direccion: _string(json, 'direccion'),
      sector: _string(json, 'sector'),
      ciudad: _string(json, 'ciudad'),
      provincia: _string(json, 'provincia'),
      activo: json['activo'] == true,
      cantidadInmuebles: _int(json, 'cantidadInmuebles'),
      cantidadDocumentos: _int(json, 'cantidadDocumentos'),
      creadoEnUtc: _string(json, 'creadoEnUtc'),
    );
  }
}

class ClienteLista {
  const ClienteLista({
    required this.items,
    required this.pagina,
    required this.tamanoPagina,
    required this.totalElementos,
    required this.totalPaginas,
  });

  final List<ClienteResumen> items;
  final int pagina;
  final int tamanoPagina;
  final int totalElementos;
  final int totalPaginas;

  factory ClienteLista.fromJson(Map<String, dynamic> json) {
    return ClienteLista(
      items: _list(json, 'items', ClienteResumen.fromJson),
      pagina: _int(json, 'pagina'),
      tamanoPagina: _int(json, 'tamanoPagina'),
      totalElementos: _int(json, 'totalElementos'),
      totalPaginas: _int(json, 'totalPaginas'),
    );
  }
}

class ClienteInmuebleResumen {
  const ClienteInmuebleResumen({
    required this.id,
    required this.titulo,
    required this.tipoInmueble,
    required this.direccion,
    required this.sector,
    required this.ciudad,
    required this.provincia,
    required this.areaTerreno,
    required this.areaConstruida,
    required this.activo,
  });

  final String id;
  final String titulo;
  final TipoInmueble tipoInmueble;
  final String direccion;
  final String? sector;
  final String ciudad;
  final String provincia;
  final double? areaTerreno;
  final double? areaConstruida;
  final bool activo;

  factory ClienteInmuebleResumen.fromJson(Map<String, dynamic> json) {
    return ClienteInmuebleResumen(
      id: json['id']?.toString() ?? '',
      titulo: json['titulo']?.toString() ?? '',
      tipoInmueble: TipoInmueble.fromValue(_int(json, 'tipoInmueble')),
      direccion: json['direccion']?.toString() ?? '',
      sector: _string(json, 'sector'),
      ciudad: json['ciudad']?.toString() ?? '',
      provincia: json['provincia']?.toString() ?? '',
      areaTerreno: _double(json, 'areaTerreno'),
      areaConstruida: _double(json, 'areaConstruida'),
      activo: json['activo'] == true,
    );
  }
}

class ClienteDocumentoResumen {
  const ClienteDocumentoResumen({
    required this.id,
    required this.expedienteId,
    required this.tipoDocumento,
    required this.nombreArchivo,
    required this.tipoContenido,
    required this.tamanoBytes,
    required this.ladoDocumento,
    required this.estado,
    required this.requiereRevision,
    required this.descripcion,
    required this.fechaCreacionUtc,
  });

  final String id;
  final String? expedienteId;
  final TipoDocumento tipoDocumento;
  final String nombreArchivo;
  final String tipoContenido;
  final int tamanoBytes;
  final LadoDocumento? ladoDocumento;
  final EstadoDocumento estado;
  final bool requiereRevision;
  final String? descripcion;
  final String? fechaCreacionUtc;

  factory ClienteDocumentoResumen.fromJson(Map<String, dynamic> json) {
    return ClienteDocumentoResumen(
      id: json['id']?.toString() ?? '',
      expedienteId: _string(json, 'expedienteId'),
      tipoDocumento: TipoDocumento.fromValue(_int(json, 'tipoDocumento')),
      nombreArchivo: json['nombreArchivo']?.toString() ?? '',
      tipoContenido: json['tipoContenido']?.toString() ?? '',
      tamanoBytes: _int(json, 'tamanoBytes'),
      ladoDocumento: json['ladoDocumento'] is num
          ? LadoDocumento.fromValue(_int(json, 'ladoDocumento'))
          : null,
      estado: EstadoDocumento.fromValue(_int(json, 'estado')),
      requiereRevision: json['requiereRevision'] == true,
      descripcion: _string(json, 'descripcion'),
      fechaCreacionUtc: _string(json, 'fechaCreacionUtc'),
    );
  }
}

class ClienteExpedienteResumen {
  const ClienteExpedienteResumen({
    required this.id,
    required this.codigo,
    required this.tipoServicio,
    required this.estado,
    required this.etapa,
    required this.activo,
    required this.fechaRecepcionUtc,
    required this.fechaInspeccionUtc,
    required this.fechaEntregaEstimadaUtc,
    required this.fechaEntregaRealUtc,
  });

  final String id;
  final String codigo;
  final TipoServicio tipoServicio;
  final EstadoExpediente estado;
  final EtapaExpediente etapa;
  final bool activo;
  final String? fechaRecepcionUtc;
  final String? fechaInspeccionUtc;
  final String? fechaEntregaEstimadaUtc;
  final String? fechaEntregaRealUtc;

  factory ClienteExpedienteResumen.fromJson(Map<String, dynamic> json) {
    return ClienteExpedienteResumen(
      id: json['id']?.toString() ?? '',
      codigo: json['codigo']?.toString() ?? '',
      tipoServicio: TipoServicio.fromValue(_int(json, 'tipoServicio')),
      estado: EstadoExpediente.fromValue(_int(json, 'estado')),
      etapa: EtapaExpediente.fromValue(_int(json, 'etapa')),
      activo: json['activo'] == true,
      fechaRecepcionUtc: _string(json, 'fechaRecepcionUtc'),
      fechaInspeccionUtc: _string(json, 'fechaInspeccionUtc'),
      fechaEntregaEstimadaUtc: _string(json, 'fechaEntregaEstimadaUtc'),
      fechaEntregaRealUtc: _string(json, 'fechaEntregaRealUtc'),
    );
  }
}

class ClienteDetalle {
  const ClienteDetalle({
    required this.id,
    required this.tipoCliente,
    required this.nombreCompleto,
    required this.nombre,
    required this.apellido,
    required this.razonSocial,
    required this.tipoDocumento,
    required this.numeroDocumento,
    required this.correoElectronico,
    required this.telefono,
    required this.telefonoAlternativo,
    required this.direccion,
    required this.sector,
    required this.ciudad,
    required this.provincia,
    required this.estadoAdministrativo,
    required this.activo,
    required this.creadoEnUtc,
    required this.actualizadoEnUtc,
    required this.inmuebles,
    required this.documentos,
    required this.expedientes,
  });

  final String id;
  final TipoCliente tipoCliente;
  final String nombreCompleto;
  final String? nombre;
  final String? apellido;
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
  final String? estadoAdministrativo;
  final bool activo;
  final String? creadoEnUtc;
  final String? actualizadoEnUtc;
  final List<ClienteInmuebleResumen> inmuebles;
  final List<ClienteDocumentoResumen> documentos;
  final List<ClienteExpedienteResumen> expedientes;

  factory ClienteDetalle.fromJson(Map<String, dynamic> json) {
    return ClienteDetalle(
      id: json['id']?.toString() ?? '',
      tipoCliente: TipoCliente.fromValue(_int(json, 'tipoCliente')),
      nombreCompleto: json['nombreCompleto']?.toString() ?? '',
      nombre: _string(json, 'nombre'),
      apellido: _string(json, 'apellido'),
      razonSocial: _string(json, 'razonSocial'),
      tipoDocumento: TipoDocumentoCliente.fromValue(
        _int(json, 'tipoDocumento'),
      ),
      numeroDocumento: json['numeroDocumento']?.toString() ?? '',
      correoElectronico: _string(json, 'correoElectronico'),
      telefono: _string(json, 'telefono'),
      telefonoAlternativo: _string(json, 'telefonoAlternativo'),
      direccion: _string(json, 'direccion'),
      sector: _string(json, 'sector'),
      ciudad: _string(json, 'ciudad'),
      provincia: _string(json, 'provincia'),
      estadoAdministrativo: _string(json, 'estadoAdministrativo'),
      activo: json['activo'] == true,
      creadoEnUtc: _string(json, 'creadoEnUtc'),
      actualizadoEnUtc: _string(json, 'actualizadoEnUtc'),
      inmuebles: _list(json, 'inmuebles', ClienteInmuebleResumen.fromJson),
      documentos: _list(json, 'documentos', ClienteDocumentoResumen.fromJson),
      expedientes: _list(
        json,
        'expedientes',
        ClienteExpedienteResumen.fromJson,
      ),
    );
  }
}
