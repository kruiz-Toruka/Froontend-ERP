import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../core/config/api_config.dart';
import '../../domain/enums.dart';

class BandejaRevisionItem {
  const BandejaRevisionItem({
    required this.documentoId,
    required this.expedienteId,
    required this.codigoExpediente,
    required this.tipo,
    required this.nombreArchivo,
    required this.estado,
    required this.requiereRevision,
    required this.fechaCreacionUtc,
    this.tituloInmueble,
    this.estadoExtraccion,
    this.nombreTasador,
    this.nombreCliente,
  });

  final String documentoId;
  final String expedienteId;
  final String codigoExpediente;
  final String? tituloInmueble;
  final TipoDocumento tipo;
  final String nombreArchivo;
  final EstadoDocumento estado;
  final int? estadoExtraccion;
  final bool requiereRevision;
  final String? nombreTasador;
  final String? nombreCliente;
  final DateTime fechaCreacionUtc;

  // 3 = datos transcritos y a la espera de validación humana.
  bool get datosPorValidar => estadoExtraccion == 3;

  factory BandejaRevisionItem.fromJson(Map<String, dynamic> json) =>
      BandejaRevisionItem(
        documentoId: json['documentoId'] as String,
        expedienteId: json['expedienteId'] as String,
        codigoExpediente: json['codigoExpediente'] as String? ?? '',
        tituloInmueble: json['tituloInmueble'] as String?,
        tipo: TipoDocumento.fromValue(json['tipoDocumento'] as int),
        nombreArchivo: json['nombreArchivo'] as String? ?? 'Documento',
        estado: EstadoDocumento.fromValue(json['estado'] as int),
        estadoExtraccion: json['estadoExtraccion'] as int?,
        requiereRevision: json['requiereRevision'] == true,
        nombreTasador: json['nombreTasador'] as String?,
        nombreCliente: json['nombreCliente'] as String?,
        fechaCreacionUtc: DateTime.parse(json['fechaCreacionUtc'] as String),
      );
}

class ResumenBandeja {
  const ResumenBandeja({
    this.porVerificar = 0,
    this.datosPorValidar = 0,
    this.rechazados = 0,
    this.validados = 0,
    this.todos = 0,
  });

  final int porVerificar;
  final int datosPorValidar;
  final int rechazados;
  final int validados;
  final int todos;

  factory ResumenBandeja.fromJson(Map<String, dynamic> json) => ResumenBandeja(
    porVerificar: json['porVerificar'] as int? ?? 0,
    datosPorValidar: json['datosPorValidar'] as int? ?? 0,
    rechazados: json['rechazados'] as int? ?? 0,
    validados: json['validados'] as int? ?? 0,
    todos: json['todos'] as int? ?? 0,
  );
}

class Pagina<T> {
  const Pagina({
    required this.items,
    required this.pagina,
    required this.totalElementos,
    required this.totalPaginas,
  });

  final List<T> items;
  final int pagina;
  final int totalElementos;
  final int totalPaginas;

  factory Pagina.fromJson(
    Map<String, dynamic> json,
    T Function(Map<String, dynamic>) map,
  ) => Pagina(
    items: (json['items'] as List? ?? const [])
        .map((v) => map(v as Map<String, dynamic>))
        .toList(),
    pagina: json['pagina'] as int? ?? 1,
    totalElementos: json['totalElementos'] as int? ?? 0,
    totalPaginas: json['totalPaginas'] as int? ?? 0,
  );
}

class BandejaRevision {
  const BandejaRevision({required this.resumen, required this.documentos});
  final ResumenBandeja resumen;
  final Pagina<BandejaRevisionItem> documentos;
}

class BandejaRevisionApiService {
  BandejaRevisionApiService({http.Client? client})
    : _client = client ?? http.Client();
  final http.Client _client;

  // `filtro` usa los valores del enum FiltroBandejaRevision del backend (1-5).
  Future<BandejaRevision> listar(
    String token, {
    required int filtro,
    int pagina = 1,
    int tamanoPagina = 10,
  }) async {
    final response = await _client
        .get(
          Uri.parse('${ApiConfig.baseUrl}/api/revision/bandeja').replace(
            queryParameters: {
              'filtro': '$filtro',
              'pagina': '$pagina',
              'tamanoPagina': '$tamanoPagina',
            },
          ),
          headers: {
            'Authorization': 'Bearer $token',
            'Accept': 'application/json',
          },
        )
        .timeout(const Duration(seconds: 30));
    if (response.statusCode != 200) {
      throw Exception(
        response.statusCode == 403
            ? 'No tienes permiso para ver la bandeja.'
            : 'El servidor respondió con error ${response.statusCode}.',
      );
    }
    final json =
        jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
    return BandejaRevision(
      resumen: ResumenBandeja.fromJson(json['resumen'] as Map<String, dynamic>),
      documentos: Pagina.fromJson(
        json['documentos'] as Map<String, dynamic>,
        BandejaRevisionItem.fromJson,
      ),
    );
  }

  void close() => _client.close();
}
