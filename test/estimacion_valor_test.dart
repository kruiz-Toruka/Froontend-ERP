import 'package:flutter_test/flutter_test.dart';
import 'package:toruka_erp/data/expedientes/comparables_api_service.dart';
import 'package:toruka_erp/domain/enums.dart';
import 'package:toruka_erp/domain/expedientes/estimacion_valor.dart';

Comparable _c(double? valor, double? construida, {double? terreno}) =>
    Comparable(
      inmuebleId: '${valor}_$construida',
      titulo: 't',
      tipo: TipoInmueble.casa,
      direccion: 'd',
      ciudad: 'c',
      provincia: 'p',
      latitud: 0,
      longitud: 0,
      distanciaKm: 1,
      valorDop: valor,
      areaConstruida: construida,
      areaTerreno: terreno,
    );

void main() {
  test(
    'estima con la mediana del valor por m² y ignora comparables sin datos',
    () {
      final r = estimarValor([
        _c(1000000, 100),
        _c(3000000, 100),
        _c(2000000, 100),
        _c(null, 100),
        _c(500000, null),
      ], areaSujeto: 50);
      expect(r, isNotNull);
      expect(r!.utilizados, 3);
      expect(r.medianaM2, 20000);
      expect(r.valorEstimado, 1000000);
      expect(r.valorMinimo, 500000);
      expect(r.valorMaximo, 1500000);
    },
  );

  test(
    'sin comparables utilizables o sin área del sujeto no hay estimación',
    () {
      expect(estimarValor([_c(null, 100)], areaSujeto: 50), isNull);
      expect(estimarValor([_c(1000, 10)], areaSujeto: 0), isNull);
    },
  );

  test('terrenos usan el área de terreno', () {
    expect(
      areaBaseValoracion(
        TipoInmueble.solar,
        areaConstruida: 80,
        areaTerreno: 300,
      ),
      300,
    );
  });
}
