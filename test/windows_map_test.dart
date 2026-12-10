import 'package:flutter_test/flutter_test.dart';
import 'package:toruka_erp/core/maps/coordenadas.dart';
import 'package:toruka_erp/core/maps/windows_map_html.dart';
import 'package:toruka_erp/domain/expedientes/expediente_detalle.dart';

void main() {
  test('el mapa codifica títulos de marcadores y no habilita selección', () {
    final html = windowsMapHtml(
      apiKey: 'test-key',
      latitud: 18.5,
      longitud: -69.9,
      selectable: false,
      hasLocation: true,
      points: const [
        PuntoMapa(
          id: 'uno',
          latitud: 18.51,
          longitud: -69.91,
          titulo: '</script><img src=x> "Prueba"',
        ),
      ],
    );
    expect(html, contains(r'\u003c/script>'));
    expect(html, isNot(contains('</script><img')));
    expect(html, contains('document.createTextNode(point.title)'));
    expect(html, contains('const selectable = false;'));
    expect(html, contains('if (!selectable) return;'));
  });

  test('el detalle conserva los datos de ubicación extraídos del título', () {
    final inmueble = ExpedienteInmuebleDetalle.fromJson({
      'designacionCatastral': '123456789012',
      'condominio': 'Residencial ejemplo',
      'unidadFuncional': 'A-1',
      'direccionGoogle': 'Dirección verificada',
      'latitud': 18.5,
      'longitud': -69.9,
    });
    expect(inmueble.designacionCatastral, '123456789012');
    expect(inmueble.condominio, 'Residencial ejemplo');
    expect(inmueble.unidadFuncional, 'A-1');
    expect(inmueble.direccionGoogle, 'Dirección verificada');
    expect(inmueble.latitud, 18.5);
    expect(inmueble.longitud, -69.9);
  });

  test('interpreta una ubicación enviada por WebView', () {
    final selection = ubicacionDesdeMensajeWindows({
      'type': 'selection',
      'lat': 18.5,
      'lng': -69,
      'placeId': 'place-1',
      'address': 'Santo Domingo',
    });

    expect(selection, isNotNull);
    expect(selection!.latitud, 18.5);
    expect(selection.longitud, -69);
    expect(selection.googlePlaceId, 'place-1');
    expect(selection.direccionGoogle, 'Santo Domingo');
    expect(selection.direccion, 'Santo Domingo');
    expect(selection.fuenteUbicacion, 'Google Maps Windows');
  });

  test('lee sector, ciudad, provincia, altitud y precisión', () {
    final selection = ubicacionDesdeMensajeWindows({
      'type': 'selection',
      'lat': 18.5,
      'lng': -69,
      'sector': 'Naco',
      'ciudad': 'Santo Domingo',
      'provincia': 'Distrito Nacional',
      'altitude': 23.4,
      'precision': 5,
    });

    expect(selection!.sector, 'Naco');
    expect(selection.ciudad, 'Santo Domingo');
    expect(selection.provincia, 'Distrito Nacional');
    expect(selection.altitudMetros, 23.4);
    expect(selection.precisionUbicacionMetros, 5);
  });

  test('acepta coordenadas sin dirección ni identificador', () {
    final selection = ubicacionDesdeMensajeWindows({
      'type': 'selection',
      'lat': 0,
      'lng': 0,
      'address': null,
      'placeId': null,
    });
    expect(selection?.latitud, 0);
    expect(selection?.direccionGoogle, isNull);
    expect(selection?.googlePlaceId, isNull);
  });

  test('interpreta una ubicación sugerida sin confirmarla', () {
    final selection = ubicacionDesdeMensajeWindows({
      'type': 'suggestion',
      'lat': 18.5,
      'lng': -69.9,
      'address': 'Dirección aproximada',
    });
    expect(selection?.latitud, 18.5);
    expect(selection?.direccionGoogle, 'Dirección aproximada');
  });

  test('rechaza mensajes inválidos y coordenadas fuera de rango', () {
    for (final message in [
      null,
      '{"type":"selection","lat":18,"lng":-69}',
      {'type': 'error', 'lat': 18, 'lng': -69},
      {'type': 'selection', 'lat': 91, 'lng': 0},
      {'type': 'selection', 'lat': 0, 'lng': -181},
      {'type': 'selection', 'lat': double.nan, 'lng': 0},
      {'type': 'selection', 'lat': 0, 'lng': double.infinity},
      {'type': 'selection', 'lat': '18', 'lng': -69},
    ]) {
      expect(ubicacionDesdeMensajeWindows(message), isNull);
    }
  });
}
