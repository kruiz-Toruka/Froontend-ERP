import 'expediente_tarjeta.dart';

class ExpedienteLista {
  const ExpedienteLista({
    required this.items,
    required this.pagina,
    required this.tamanoPagina,
    required this.totalElementos,
    required this.totalPaginas,
  });

  final List<ExpedienteTarjeta> items;
  final int pagina;
  final int tamanoPagina;
  final int totalElementos;
  final int totalPaginas;

  factory ExpedienteLista.fromJson(Map<String, dynamic> json) {
    return ExpedienteLista(
      items: (json['items'] as List<dynamic>)
          .map(
            (item) => ExpedienteTarjeta.fromJson(item as Map<String, dynamic>),
          )
          .toList(),
      pagina: json['pagina'] as int,
      tamanoPagina: json['tamanoPagina'] as int,
      totalElementos: json['totalElementos'] as int,
      totalPaginas: json['totalPaginas'] as int,
    );
  }
}
