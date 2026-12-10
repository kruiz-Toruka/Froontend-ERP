enum EstadoVisita {
  programada(1, 'Programada'),
  enCurso(2, 'En curso'),
  realizada(3, 'Realizada'),
  reprogramada(4, 'Reprogramada'),
  cancelada(5, 'Cancelada'),
  noCompletada(6, 'No completada');

  const EstadoVisita(this.value, this.label);
  final int value;
  final String label;

  static EstadoVisita fromValue(int value) =>
      values.firstWhere((item) => item.value == value);
}

enum TipoVisita {
  inicial(1, 'Inspección inicial'),
  adicional(2, 'Inspección adicional'),
  verificacion(3, 'Verificación');

  const TipoVisita(this.value, this.label);
  final int value;
  final String label;

  static TipoVisita fromValue(int value) =>
      values.firstWhere((item) => item.value == value);
}

class Visita {
  const Visita({
    required this.id,
    required this.expedienteId,
    required this.expedienteCodigo,
    required this.inmuebleTitulo,
    required this.inmuebleDireccion,
    required this.nombreTasador,
    required this.tipo,
    required this.estado,
    required this.fechaProgramada,
    this.fechaRealInicio,
    this.fechaRealFin,
    this.fechaReprogramacion,
    this.nombreContacto,
    this.telefonoContacto,
    this.personaRecibio,
    this.direccionConfirmada,
    this.observacionesAcceso,
    this.observaciones,
    this.motivoCancelacion,
  });

  final String id;
  final String expedienteId;
  final String expedienteCodigo;
  final String inmuebleTitulo;
  final String? inmuebleDireccion;
  final String nombreTasador;
  final TipoVisita tipo;
  final EstadoVisita estado;
  final DateTime fechaProgramada;
  final DateTime? fechaRealInicio;
  final DateTime? fechaRealFin;
  final DateTime? fechaReprogramacion;
  final String? nombreContacto;
  final String? telefonoContacto;
  final String? personaRecibio;
  final String? direccionConfirmada;
  final String? observacionesAcceso;
  final String? observaciones;
  final String? motivoCancelacion;

  static DateTime _fecha(String value) {
    final tieneZona = RegExp(
      r'(Z|[+-]\d{2}:\d{2})$',
      caseSensitive: false,
    ).hasMatch(value);
    return DateTime.parse(tieneZona ? value : '${value}Z').toLocal();
  }

  static DateTime? _fechaOpcional(dynamic value) =>
      value == null ? null : _fecha(value as String);

  factory Visita.fromJson(Map<String, dynamic> json) => Visita(
    id: json['id'] as String,
    expedienteId: json['expedienteId'] as String,
    expedienteCodigo: json['expedienteCodigo'] as String,
    inmuebleTitulo: json['inmuebleTitulo'] as String,
    inmuebleDireccion: json['inmuebleDireccion'] as String?,
    nombreTasador: json['nombreTasador'] as String,
    tipo: TipoVisita.fromValue(json['tipoVisita'] as int),
    estado: EstadoVisita.fromValue(json['estado'] as int),
    fechaProgramada: _fecha(json['fechaProgramadaUtc'] as String),
    fechaRealInicio: _fechaOpcional(json['fechaRealInicioUtc']),
    fechaRealFin: _fechaOpcional(json['fechaRealFinUtc']),
    fechaReprogramacion: _fechaOpcional(json['fechaReprogramacionUtc']),
    nombreContacto: json['nombreContacto'] as String?,
    telefonoContacto: json['telefonoContacto'] as String?,
    personaRecibio: json['personaRecibio'] as String?,
    direccionConfirmada: json['direccionConfirmada'] as String?,
    observacionesAcceso: json['observacionesAcceso'] as String?,
    observaciones: json['observaciones'] as String?,
    motivoCancelacion: json['motivoCancelacion'] as String?,
  );
}

class AgendaVisitas {
  const AgendaVisitas({
    required this.items,
    required this.pagina,
    required this.totalElementos,
    required this.totalPaginas,
  });

  final List<Visita> items;
  final int pagina;
  final int totalElementos;
  final int totalPaginas;

  factory AgendaVisitas.fromJson(Map<String, dynamic> json) => AgendaVisitas(
    items: (json['items'] as List)
        .map((item) => Visita.fromJson(item as Map<String, dynamic>))
        .toList(),
    pagina: json['pagina'] as int,
    totalElementos: json['totalElementos'] as int,
    totalPaginas: json['totalPaginas'] as int,
  );
}
