import 'package:flutter_test/flutter_test.dart';
import 'package:toruka_erp/domain/enums.dart';
import 'package:toruka_erp/domain/inmuebles/inmueble.dart';

void main() {
  test('el detalle conserva campos opcionales, portada y coordenadas', () {
    final detalle = InmuebleDetalle.fromJson({
      'id': 'i1',
      'clienteId': 'c1',
      'tipoInmueble': 9,
      'titulo': 'Parqueo Naco',
      'direccion': 'Calle 1',
      'ciudad': 'Santo Domingo',
      'provincia': 'Distrito Nacional',
      'usoActual': 'Comercial',
      'matricula': '123',
      'folio': '  ',
      'latitud': 18.47,
      'longitud': -69.93,
      'activo': true,
      'creadoEnUtc': '2026-01-01T00:00:00Z',
      'fotos': [
        {
          'id': 'f1',
          'nombreArchivo': 'a.jpg',
          'orden': 1,
          'esPortada': false,
          'creadoEnUtc': '2026-01-01T00:00:00Z',
        },
        {
          'id': 'f2',
          'nombreArchivo': 'b.jpg',
          'orden': 2,
          'esPortada': true,
          'creadoEnUtc': '2026-01-01T00:00:00Z',
        },
      ],
      'expedientes': <Object>[],
      'datos': <Object>[],
    });

    expect(detalle.tipo, TipoInmueble.parqueo);
    expect(detalle.campos, {'matricula': '123'});
    expect(detalle.portada?.id, 'f2');
    expect(detalle.coordenadas, '18.47, -69.93');
  });

  test('guardar envía la ubicación solo si se eligió en el mapa', () {
    const base = GuardarInmueble(
      tipo: TipoInmueble.casa,
      titulo: 'Casa',
      direccion: 'Calle',
      ciudad: 'SD',
      provincia: 'DN',
      usoActual: 'Residencial',
    );
    expect(base.toJson().containsKey('latitud'), isFalse);
    expect(base.toJson().containsKey('clienteId'), isFalse);

    final conMapa = GuardarInmueble(
      clienteId: 'c1',
      tipo: TipoInmueble.casa,
      titulo: 'Casa',
      direccion: 'Calle',
      ciudad: 'SD',
      provincia: 'DN',
      usoActual: 'Residencial',
      ubicacion: {'latitud': 18.4, 'longitud': -69.9},
    );
    expect(conMapa.toJson()['latitud'], 18.4);
    expect(conMapa.toJson()['clienteId'], 'c1');
  });
}
