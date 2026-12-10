import '../../data/expedientes/comparables_api_service.dart';
import '../enums.dart';

/// Área (m²) sobre la que se calcula el valor por metro cuadrado.
double areaBaseValoracion(
  TipoInmueble tipo, {
  required double areaConstruida,
  required double areaTerreno,
}) {
  final porTerreno = tipo == TipoInmueble.terreno || tipo == TipoInmueble.solar;
  if (porTerreno) return areaTerreno;
  return areaConstruida > 0 ? areaConstruida : areaTerreno;
}

/// Área del comparable usada para su valor/m², con el mismo criterio.
double? areaComparable(Comparable c) {
  final porTerreno =
      c.tipo == TipoInmueble.terreno || c.tipo == TipoInmueble.solar;
  final construida = c.areaConstruida ?? 0;
  final terreno = c.areaTerreno ?? 0;
  final area = porTerreno || construida <= 0 ? terreno : construida;
  return area > 0 ? area : null;
}

double? valorPorM2(Comparable c) {
  final area = areaComparable(c);
  final valor = c.valorDop;
  if (area == null || valor == null || valor <= 0) return null;
  return valor / area;
}

class EstimacionValor {
  const EstimacionValor({
    required this.utilizados,
    required this.promedioM2,
    required this.medianaM2,
    required this.minimoM2,
    required this.maximoM2,
    required this.valorEstimado,
    required this.valorMinimo,
    required this.valorMaximo,
  });

  final int utilizados;
  final double promedioM2, medianaM2, minimoM2, maximoM2;
  final double valorEstimado, valorMinimo, valorMaximo;
}

/// Estima el valor del sujeto a partir del valor/m² de los comparables.
/// Devuelve null si no hay comparables utilizables o el sujeto no tiene área.
EstimacionValor? estimarValor(
  Iterable<Comparable> comparables, {
  required double areaSujeto,
}) {
  if (areaSujeto <= 0) return null;
  final valores = [for (final c in comparables) ?valorPorM2(c)]..sort();
  if (valores.isEmpty) return null;
  final mitad = valores.length ~/ 2;
  final mediana = valores.length.isOdd
      ? valores[mitad]
      : (valores[mitad - 1] + valores[mitad]) / 2;
  final promedio = valores.reduce((a, b) => a + b) / valores.length;
  return EstimacionValor(
    utilizados: valores.length,
    promedioM2: promedio,
    medianaM2: mediana,
    minimoM2: valores.first,
    maximoM2: valores.last,
    valorEstimado: mediana * areaSujeto,
    valorMinimo: valores.first * areaSujeto,
    valorMaximo: valores.last * areaSujeto,
  );
}
