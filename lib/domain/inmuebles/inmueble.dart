import '../enums.dart';

double? _double(Object? v) => v is num ? v.toDouble() : null;

class InmuebleListado {
  const InmuebleListado({
    required this.id,
    required this.titulo,
    required this.tipo,
    required this.direccion,
    required this.ciudad,
    required this.provincia,
    required this.usoActual,
    required this.activo,
    required this.clienteId,
    this.sector,
    this.latitud,
    this.longitud,
    this.areaTerreno,
    this.areaConstruida,
    this.anioConstruccion,
    this.fotoPortadaUrl,
    this.totalFotos = 0,
    this.totalExpedientes = 0,
    this.ultimoValorTasacionDop,
    this.nombreCliente,
    this.esComparable = false,
    this.valorReferenciaDop,
  });

  final bool esComparable;
  final double? valorReferenciaDop;
  final String id;
  final String titulo;
  final TipoInmueble tipo;
  final String direccion;
  final String? sector;
  final String ciudad;
  final String provincia;
  final double? latitud;
  final double? longitud;
  final double? areaTerreno;
  final double? areaConstruida;
  final int? anioConstruccion;
  final String usoActual;
  final bool activo;
  final String? fotoPortadaUrl;
  final int totalFotos;
  final int totalExpedientes;
  final double? ultimoValorTasacionDop;
  final String clienteId;
  final String? nombreCliente;

  bool get tieneUbicacion => latitud != null && longitud != null;

  factory InmuebleListado.fromJson(Map<String, dynamic> json) =>
      InmuebleListado(
        id: json['id'] as String,
        titulo: json['titulo'] as String? ?? '',
        tipo: TipoInmueble.fromValue(json['tipoInmueble'] as int? ?? 99),
        direccion: json['direccion'] as String? ?? '',
        sector: json['sector'] as String?,
        ciudad: json['ciudad'] as String? ?? '',
        provincia: json['provincia'] as String? ?? '',
        latitud: _double(json['latitud']),
        longitud: _double(json['longitud']),
        areaTerreno: _double(json['areaTerreno']),
        areaConstruida: _double(json['areaConstruida']),
        anioConstruccion: json['anioConstruccion'] as int?,
        usoActual: json['usoActual'] as String? ?? '',
        activo: json['activo'] != false,
        fotoPortadaUrl: json['fotoPortadaUrl'] as String?,
        totalFotos: json['totalFotos'] as int? ?? 0,
        totalExpedientes: json['totalExpedientes'] as int? ?? 0,
        ultimoValorTasacionDop: _double(json['ultimoValorTasacionDop']),
        clienteId: json['clienteId'] as String? ?? '',
        nombreCliente: json['nombreCliente'] as String?,
        esComparable: json['esComparable'] == true,
        valorReferenciaDop: _double(json['valorReferenciaDop']),
      );
}

class ResumenInmuebles {
  const ResumenInmuebles({
    this.total = 0,
    this.activos = 0,
    this.archivados = 0,
    this.sinUbicacion = 0,
    this.sinFotos = 0,
  });

  final int total;
  final int activos;
  final int archivados;
  final int sinUbicacion;
  final int sinFotos;

  factory ResumenInmuebles.fromJson(Map<String, dynamic> json) =>
      ResumenInmuebles(
        total: json['total'] as int? ?? 0,
        activos: json['activos'] as int? ?? 0,
        archivados: json['archivados'] as int? ?? 0,
        sinUbicacion: json['sinUbicacion'] as int? ?? 0,
        sinFotos: json['sinFotos'] as int? ?? 0,
      );
}

class InmuebleExpediente {
  const InmuebleExpediente({
    required this.id,
    required this.codigo,
    required this.tipoServicio,
    required this.estado,
    required this.etapa,
    required this.fechaRecepcionUtc,
    required this.activo,
    this.fechaInspeccionUtc,
    this.valorTasacionDop,
    this.fechaTasacion,
  });

  final String id;
  final String codigo;
  final TipoServicio tipoServicio;
  final EstadoExpediente estado;
  final EtapaExpediente etapa;
  final DateTime fechaRecepcionUtc;
  final DateTime? fechaInspeccionUtc;
  final double? valorTasacionDop;
  final String? fechaTasacion;
  final bool activo;

  factory InmuebleExpediente.fromJson(Map<String, dynamic> json) =>
      InmuebleExpediente(
        id: json['id'] as String,
        codigo: json['codigo'] as String? ?? '',
        tipoServicio: TipoServicio.fromValue(
          json['tipoServicio'] as int? ?? 99,
        ),
        estado: EstadoExpediente.fromValue(json['estado'] as int? ?? 1),
        etapa: EtapaExpediente.fromValue(json['etapa'] as int? ?? 1),
        fechaRecepcionUtc: DateTime.parse(json['fechaRecepcionUtc'] as String),
        fechaInspeccionUtc: json['fechaInspeccionUtc'] == null
            ? null
            : DateTime.parse(json['fechaInspeccionUtc'] as String),
        valorTasacionDop: _double(json['valorTasacionDop']),
        fechaTasacion: json['fechaTasacion'] as String?,
        activo: json['activo'] != false,
      );
}

class InmuebleFoto {
  const InmuebleFoto({
    required this.id,
    required this.nombreArchivo,
    required this.orden,
    required this.esPortada,
    required this.creadoEnUtc,
    this.descripcion,
    this.urlTemporal,
  });

  final String id;
  final String nombreArchivo;
  final String? descripcion;
  final int orden;
  final bool esPortada;
  final DateTime creadoEnUtc;
  final String? urlTemporal;

  factory InmuebleFoto.fromJson(Map<String, dynamic> json) => InmuebleFoto(
    id: json['id'] as String,
    nombreArchivo: json['nombreArchivo'] as String? ?? '',
    descripcion: json['descripcion'] as String?,
    orden: json['orden'] as int? ?? 0,
    esPortada: json['esPortada'] == true,
    creadoEnUtc: DateTime.parse(json['creadoEnUtc'] as String),
    urlTemporal: json['urlTemporal'] as String?,
  );
}

class InmuebleDato {
  const InmuebleDato({
    required this.nombre,
    required this.valor,
    this.grupo,
    this.confianzaIA,
    this.validado = true,
  });

  final String nombre;
  final String? grupo;
  final String valor;
  final double? confianzaIA;
  final bool validado;

  factory InmuebleDato.fromJson(Map<String, dynamic> json) => InmuebleDato(
    nombre: json['nombre'] as String? ?? '',
    grupo: json['grupo'] as String?,
    valor: json['valor'] as String? ?? '',
    confianzaIA: _double(json['confianzaIA']),
    validado: json['validado'] != false,
  );
}

class InmuebleDetalle {
  const InmuebleDetalle({
    required this.id,
    required this.clienteId,
    required this.tipo,
    required this.titulo,
    required this.direccion,
    required this.ciudad,
    required this.provincia,
    required this.usoActual,
    required this.activo,
    required this.creadoEnUtc,
    required this.fotos,
    required this.expedientes,
    required this.datos,
    this.nombreCliente,
    this.sector,
    this.areaTerreno,
    this.areaConstruida,
    this.anioConstruccion,
    this.campos = const {},
    this.latitud,
    this.longitud,
    this.altitudMetros,
    this.googlePlaceId,
    this.direccionGoogle,
    this.precisionUbicacionMetros,
    this.fuenteUbicacion,
    this.actualizadoEnUtc,
    this.esComparable = false,
    this.valorReferenciaDop,
    this.fechaReferencia,
    this.fuenteReferencia,
  });

  final bool esComparable;
  final double? valorReferenciaDop;
  final String? fechaReferencia;
  final String? fuenteReferencia;
  final String id;
  final String clienteId;
  final String? nombreCliente;
  final TipoInmueble tipo;
  final String titulo;
  final String direccion;
  final String? sector;
  final String ciudad;
  final String provincia;
  final String usoActual;
  final double? areaTerreno;
  final double? areaConstruida;
  final int? anioConstruccion;

  // Campos de texto opcionales (catastro, registro y condominio) por clave JSON.
  final Map<String, String> campos;
  final double? latitud;
  final double? longitud;
  final double? altitudMetros;
  final String? googlePlaceId;
  final String? direccionGoogle;
  final double? precisionUbicacionMetros;
  final String? fuenteUbicacion;
  final bool activo;
  final DateTime creadoEnUtc;
  final DateTime? actualizadoEnUtc;
  final List<InmuebleFoto> fotos;
  final List<InmuebleExpediente> expedientes;
  final List<InmuebleDato> datos;

  static const camposTexto = <String, String>{
    'condominio': 'Condominio',
    'unidadFuncional': 'Unidad funcional',
    'nivel': 'Nivel',
    'bloque': 'Bloque',
    'propietario': 'Propietario',
    'rncPropietario': 'RNC del propietario',
    'matricula': 'Matrícula',
    'libro': 'Libro',
    'folio': 'Folio',
    'designacionCatastral': 'Designación catastral',
    'solarNo': 'Solar No.',
    'manzanaNo': 'Manzana No.',
    'parcelaNo': 'Parcela No.',
    'distritoCatastralNo': 'Distrito catastral No.',
  };

  String? get coordenadas =>
      latitud == null || longitud == null ? null : '$latitud, $longitud';

  InmuebleFoto? get portada {
    for (final f in fotos) {
      if (f.esPortada) return f;
    }
    return fotos.isEmpty ? null : fotos.first;
  }

  factory InmuebleDetalle.fromJson(Map<String, dynamic> json) {
    List<T> lista<T>(String key, T Function(Map<String, dynamic>) map) =>
        (json[key] as List? ?? const [])
            .map((v) => map(v as Map<String, dynamic>))
            .toList();
    return InmuebleDetalle(
      id: json['id'] as String,
      clienteId: json['clienteId'] as String? ?? '',
      nombreCliente: json['nombreCliente'] as String?,
      tipo: TipoInmueble.fromValue(json['tipoInmueble'] as int? ?? 99),
      titulo: json['titulo'] as String? ?? '',
      direccion: json['direccion'] as String? ?? '',
      sector: json['sector'] as String?,
      ciudad: json['ciudad'] as String? ?? '',
      provincia: json['provincia'] as String? ?? '',
      usoActual: json['usoActual'] as String? ?? '',
      areaTerreno: _double(json['areaTerreno']),
      areaConstruida: _double(json['areaConstruida']),
      anioConstruccion: json['anioConstruccion'] as int?,
      campos: {
        for (final key in camposTexto.keys)
          if ((json[key] as String?)?.trim().isNotEmpty ?? false)
            key: json[key] as String,
      },
      latitud: _double(json['latitud']),
      longitud: _double(json['longitud']),
      altitudMetros: _double(json['altitudMetros']),
      googlePlaceId: json['googlePlaceId'] as String?,
      direccionGoogle: json['direccionGoogle'] as String?,
      precisionUbicacionMetros: _double(json['precisionUbicacionMetros']),
      fuenteUbicacion: json['fuenteUbicacion'] as String?,
      activo: json['activo'] != false,
      creadoEnUtc: DateTime.parse(json['creadoEnUtc'] as String),
      actualizadoEnUtc: json['actualizadoEnUtc'] == null
          ? null
          : DateTime.parse(json['actualizadoEnUtc'] as String),
      fotos: lista('fotos', InmuebleFoto.fromJson),
      expedientes: lista('expedientes', InmuebleExpediente.fromJson),
      datos: lista('datos', InmuebleDato.fromJson),
      esComparable: json['esComparable'] == true,
      valorReferenciaDop: _double(json['valorReferenciaDop']),
      fechaReferencia: json['fechaReferencia'] as String?,
      fuenteReferencia: json['fuenteReferencia'] as String?,
    );
  }
}

/// Datos editables de un inmueble; se serializan tal cual los espera la API.
class GuardarInmueble {
  const GuardarInmueble({
    required this.tipo,
    required this.titulo,
    required this.direccion,
    required this.ciudad,
    required this.provincia,
    required this.usoActual,
    this.clienteId,
    this.sector,
    this.areaTerreno,
    this.areaConstruida,
    this.anioConstruccion,
    this.campos = const {},
    this.ubicacion,
    this.esComparable = false,
    this.valorReferenciaDop,
    this.fechaReferencia,
    this.fuenteReferencia,
  });

  final bool esComparable;
  final double? valorReferenciaDop;
  final String? fechaReferencia;
  final String? fuenteReferencia;
  final String? clienteId;
  final TipoInmueble tipo;
  final String titulo;
  final String direccion;
  final String? sector;
  final String ciudad;
  final String provincia;
  final String usoActual;
  final double? areaTerreno;
  final double? areaConstruida;
  final int? anioConstruccion;
  final Map<String, String> campos;
  final Map<String, dynamic>? ubicacion;

  Map<String, dynamic> toJson() => {
    if (clienteId != null) 'clienteId': clienteId,
    'tipoInmueble': tipo.value,
    'titulo': titulo,
    'direccion': direccion,
    'sector': sector,
    'ciudad': ciudad,
    'provincia': provincia,
    'usoActual': usoActual,
    'areaTerreno': areaTerreno,
    'areaConstruida': areaConstruida,
    'anioConstruccion': anioConstruccion,
    'esComparable': esComparable,
    if (esComparable) ...{
      'valorReferenciaDop': valorReferenciaDop,
      'fechaReferencia': fechaReferencia,
      'fuenteReferencia': fuenteReferencia,
    },
    ...campos,
    if (ubicacion != null)
      for (final key in const [
        'latitud',
        'longitud',
        'altitudMetros',
        'googlePlaceId',
        'direccionGoogle',
        'precisionUbicacionMetros',
        'fuenteUbicacion',
      ])
        key: ubicacion![key],
  };
}
