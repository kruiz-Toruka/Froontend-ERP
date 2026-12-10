class PuntoMapa {
  const PuntoMapa({
    required this.id,
    required this.latitud,
    required this.longitud,
    required this.titulo,
    this.color,
  });

  final String id;
  final double latitud;
  final double longitud;
  final String titulo;
  final int? color;
}

class CoordenadasGeo {
  const CoordenadasGeo({required this.latitud, required this.longitud});

  final double latitud;
  final double longitud;

  static CoordenadasGeo? parse(String? value) {
    if (value == null || value.trim().isEmpty) return null;
    final normalized = value
        .replaceAll(',', '.')
        .replaceAll(RegExp(r'[^\d.\-\s]'), ' ');
    final matches = RegExp(r'-?\d+(?:\.\d+)?')
        .allMatches(normalized)
        .map((match) => normalized.substring(match.start, match.end))
        .toList();
    if (matches.length < 2) return null;
    final latitud = double.tryParse(matches[0]);
    final longitud = double.tryParse(matches[1]);
    if (latitud == null ||
        longitud == null ||
        latitud < -90 ||
        latitud > 90 ||
        longitud < -180 ||
        longitud > 180) {
      return null;
    }
    return CoordenadasGeo(latitud: latitud, longitud: longitud);
  }

  String get googleMapsUrl =>
      'https://www.google.com/maps/search/?api=1&query=$latitud,$longitud';
}

class UbicacionSeleccionada {
  const UbicacionSeleccionada({
    required this.latitud,
    required this.longitud,
    this.altitudMetros,
    this.googlePlaceId,
    this.direccionGoogle,
    this.precisionUbicacionMetros,
    this.fuenteUbicacion,
    this.direccion,
    this.sector,
    this.ciudad,
    this.provincia,
  });

  final double latitud;
  final double longitud;
  final double? altitudMetros;
  final String? googlePlaceId;
  final String? direccionGoogle;
  final double? precisionUbicacionMetros;
  final String? fuenteUbicacion;
  final String? direccion;
  final String? sector;
  final String? ciudad;
  final String? provincia;

  Map<String, dynamic> toJson() => {
    'direccion': direccion,
    'sector': sector,
    'ciudad': ciudad,
    'provincia': provincia,
    'latitud': latitud,
    'longitud': longitud,
    'altitudMetros': altitudMetros,
    'googlePlaceId': googlePlaceId,
    'direccionGoogle': direccionGoogle,
    'precisionUbicacionMetros': precisionUbicacionMetros,
    'fuenteUbicacion': fuenteUbicacion,
  };
}
