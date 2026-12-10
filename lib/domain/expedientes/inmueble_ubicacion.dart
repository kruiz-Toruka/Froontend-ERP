class InmuebleUbicacion {
  const InmuebleUbicacion({
    required this.inmuebleId,
    required this.latitud,
    required this.longitud,
    required this.direccion,
    required this.ciudad,
    required this.provincia,
    required this.actualizadoEnUtc,
    this.altitudMetros,
    this.sector,
    this.googlePlaceId,
    this.direccionGoogle,
    this.precisionUbicacionMetros,
    this.fuenteUbicacion,
  });

  final String inmuebleId;
  final double latitud;
  final double longitud;
  final double? altitudMetros;
  final String direccion;
  final String? sector;
  final String ciudad;
  final String provincia;
  final String? googlePlaceId;
  final String? direccionGoogle;
  final double? precisionUbicacionMetros;
  final String? fuenteUbicacion;
  final DateTime actualizadoEnUtc;

  factory InmuebleUbicacion.fromJson(Map<String, dynamic> json) {
    double intOrDouble(String key) {
      final value = json[key];
      if (value is num) return value.toDouble();
      return double.tryParse('$value') ?? 0;
    }

    double? nullableDouble(String key) {
      final value = json[key];
      if (value is num) return value.toDouble();
      return value == null ? null : double.tryParse('$value');
    }

    return InmuebleUbicacion(
      inmuebleId: json['inmuebleId']?.toString() ?? '',
      latitud: intOrDouble('latitud'),
      longitud: intOrDouble('longitud'),
      altitudMetros: nullableDouble('altitudMetros'),
      direccion: json['direccion']?.toString() ?? '',
      sector: json['sector']?.toString(),
      ciudad: json['ciudad']?.toString() ?? '',
      provincia: json['provincia']?.toString() ?? '',
      googlePlaceId: json['googlePlaceId']?.toString(),
      direccionGoogle: json['direccionGoogle']?.toString(),
      precisionUbicacionMetros: nullableDouble('precisionUbicacionMetros'),
      fuenteUbicacion: json['fuenteUbicacion']?.toString(),
      actualizadoEnUtc:
          DateTime.tryParse(json['actualizadoEnUtc']?.toString() ?? '') ??
          DateTime.now().toUtc(),
    );
  }
}
