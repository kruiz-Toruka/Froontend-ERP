import '../enums.dart';

class DocumentoExpediente {
  const DocumentoExpediente({
    required this.id,
    required this.nombre,
    required this.tipo,
    required this.estado,
    required this.tamano,
    this.lado,
    this.descripcion,
    this.tipoContenido,
  });

  final String id;
  final String nombre;
  final TipoDocumento tipo;
  final EstadoDocumento estado;
  final int tamano;
  final LadoDocumento? lado;
  final String? descripcion;
  final String? tipoContenido;

  factory DocumentoExpediente.fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    if (id is! String || id.isEmpty) {
      throw const FormatException(
        'El documento no tiene un identificador válido.',
      );
    }
    return DocumentoExpediente(
      id: id,
      nombre: json['nombreArchivo'] as String? ?? 'Documento',
      tipo: TipoDocumento.fromValue(json['tipoDocumento'] as int),
      estado: EstadoDocumento.fromValue(json['estado'] as int),
      tamano: json['tamanoBytes'] as int,
      lado: json['ladoDocumento'] == null
          ? null
          : LadoDocumento.fromValue(json['ladoDocumento'] as int),
      descripcion: json['descripcion'] as String?,
      tipoContenido: json['tipoContenido'] as String?,
    );
  }
}

class DatoExtraido {
  const DatoExtraido({
    required this.clave,
    required this.nombre,
    required this.valor,
    required this.validado,
    this.tipoDato,
    this.confianza,
  });

  final String clave;
  final String nombre;
  final String? valor;
  final String? tipoDato;
  final double? confianza;
  final bool validado;

  factory DatoExtraido.fromJson(Map<String, dynamic> json) => DatoExtraido(
    clave: json['clave'] as String,
    nombre: json['nombreVisible'] as String,
    valor: json['valor'] as String?,
    tipoDato: json['tipoDato'] as String?,
    confianza: (json['confianza'] as num?)?.toDouble(),
    validado: json['validado'] as bool,
  );
}

class DatosExtraidos {
  const DatosExtraidos({
    required this.documentoId,
    required this.estado,
    required this.sugerencias,
    this.texto,
    this.procesadoEnUtc,
  });

  final String documentoId;
  final String estado;
  final List<DatoExtraido> sugerencias;
  final String? texto;
  final DateTime? procesadoEnUtc;

  factory DatosExtraidos.fromJson(Map<String, dynamic> json) => DatosExtraidos(
    documentoId: json['documentoId'] as String,
    estado: json['estado'] as String,
    texto: json['textoExtraido'] as String?,
    procesadoEnUtc: json['procesadoEnUtc'] == null
        ? null
        : DateTime.parse(json['procesadoEnUtc'] as String),
    sugerencias: (json['sugerencias'] as List)
        .map((item) => DatoExtraido.fromJson(item as Map<String, dynamic>))
        .toList(),
  );
}

class InmuebleExtraido {
  const InmuebleExtraido({
    required this.id,
    required this.titulo,
    required this.tipo,
    required this.creado,
    this.matricula,
    this.unidad,
    this.condominio,
    this.area,
  });

  final String id;
  final String titulo;
  final String tipo;
  final bool creado;
  final String? matricula;
  final String? unidad;
  final String? condominio;
  final double? area;

  factory InmuebleExtraido.fromJson(Map<String, dynamic> json) {
    final id = json['inmuebleId'];
    if (id is! String || id.isEmpty) {
      throw const FormatException('El inmueble no tiene identificador.');
    }
    return InmuebleExtraido(
      id: id,
      titulo: json['titulo'] as String,
      tipo: json['tipoInmueble'] as String,
      creado: json['inmuebleCreado'] as bool,
      matricula: json['matricula'] as String?,
      unidad: json['unidadFuncional'] as String?,
      condominio: json['condominio'] as String?,
      area: (json['areaUnidadFuncional'] as num?)?.toDouble(),
    );
  }
}

class ResultadoInmuebleOcr {
  const ResultadoInmuebleOcr({
    required this.clienteId,
    required this.requiereSeleccionCliente,
    required this.inmuebles,
  });

  final String? clienteId;
  final bool requiereSeleccionCliente;
  final List<InmuebleExtraido> inmuebles;

  factory ResultadoInmuebleOcr.fromJson(Map<String, dynamic> json) =>
      ResultadoInmuebleOcr(
        clienteId: json['clienteId'] as String?,
        requiereSeleccionCliente: json['requiereSeleccionCliente'] as bool,
        inmuebles: (json['inmuebles'] as List)
            .map(
              (item) => InmuebleExtraido.fromJson(item as Map<String, dynamic>),
            )
            .toList(),
      );
}

class ClienteDesdeDocumento {
  const ClienteDesdeDocumento({
    required this.clienteId,
    required this.clienteCreado,
  });

  final String clienteId;
  final bool clienteCreado;

  factory ClienteDesdeDocumento.fromJson(Map<String, dynamic> json) {
    final id = json['clienteId'];
    if (id is! String || id.isEmpty) {
      throw const FormatException('La respuesta no incluye el cliente.');
    }
    return ClienteDesdeDocumento(
      clienteId: id,
      clienteCreado: json['clienteCreado'] == true,
    );
  }
}

class DiferenciaCliente {
  const DiferenciaCliente({
    required this.campo,
    required this.valorActual,
    required this.valorExtraido,
  });

  final String campo;
  final String? valorActual;
  final String? valorExtraido;
}

class ClienteConDiferenciasException implements Exception {
  const ClienteConDiferenciasException({
    required this.clienteId,
    required this.diferencias,
  });

  final String clienteId;
  final List<DiferenciaCliente> diferencias;

  factory ClienteConDiferenciasException.fromJson(Map<String, dynamic> json) {
    final lista = json['diferencias'];
    return ClienteConDiferenciasException(
      clienteId: json['clienteId']?.toString() ?? '',
      diferencias: [
        if (lista is List)
          for (final item in lista.whereType<Map<String, dynamic>>())
            DiferenciaCliente(
              campo: item['campo']?.toString() ?? '',
              valorActual: item['valorActual']?.toString(),
              valorExtraido: item['valorExtraido']?.toString(),
            ),
      ],
    );
  }
}
