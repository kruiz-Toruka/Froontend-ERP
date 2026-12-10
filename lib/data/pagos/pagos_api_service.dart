import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../core/config/api_config.dart';
import '../expedientes/bandeja_revision_api_service.dart' show Pagina;

double _num(Object? v) => (v as num?)?.toDouble() ?? 0;

class PagoFila {
  const PagoFila({
    required this.expedienteId,
    required this.codigo,
    required this.estado,
    required this.honorario,
    required this.pagado,
    required this.pendiente,
    required this.estadoPago,
    this.inmueble,
    this.cliente,
    this.ultimoPagoUtc,
  });

  factory PagoFila.fromJson(Map<String, dynamic> json) => PagoFila(
    expedienteId: json['expedienteId'] as String,
    codigo: json['codigo'] as String,
    estado: json['estado'] as int,
    inmueble: json['inmueble'] as String?,
    cliente: json['cliente'] as String?,
    honorario: (json['honorarioDop'] as num?)?.toDouble(),
    pagado: _num(json['pagadoDop']),
    pendiente: _num(json['pendienteDop']),
    estadoPago: json['estadoPago'] as String,
    ultimoPagoUtc: json['ultimoPagoUtc'] == null
        ? null
        : DateTime.parse(json['ultimoPagoUtc'] as String),
  );

  final String expedienteId;
  final String codigo;
  final int estado;
  final String? inmueble;
  final String? cliente;
  final double? honorario;
  final double pagado;
  final double pendiente;
  final String estadoPago;
  final DateTime? ultimoPagoUtc;
}

class PagosListado {
  const PagosListado({
    required this.totalHonorarios,
    required this.totalCobrado,
    required this.totalPendiente,
    required this.conSaldo,
    required this.sinHonorario,
    required this.pagados,
    required this.todos,
    required this.expedientes,
  });

  factory PagosListado.fromJson(Map<String, dynamic> json) {
    final exp = json['expedientes'] as Map<String, dynamic>;
    return PagosListado(
      totalHonorarios: _num(json['totalHonorariosDop']),
      totalCobrado: _num(json['totalCobradoDop']),
      totalPendiente: _num(json['totalPendienteDop']),
      conSaldo: json['conSaldo'] as int,
      sinHonorario: json['sinHonorario'] as int,
      pagados: json['pagados'] as int,
      todos: json['todos'] as int,
      expedientes: Pagina<PagoFila>(
        items: [
          for (final i in exp['items'] as List<dynamic>)
            PagoFila.fromJson(i as Map<String, dynamic>),
        ],
        pagina: exp['pagina'] as int,
        totalElementos: exp['totalElementos'] as int,
        totalPaginas: exp['totalPaginas'] as int,
      ),
    );
  }

  final double totalHonorarios;
  final double totalCobrado;
  final double totalPendiente;
  final int conSaldo;
  final int sinHonorario;
  final int pagados;
  final int todos;
  final Pagina<PagoFila> expedientes;
}

class PagoRegistrado {
  const PagoRegistrado({
    required this.id,
    required this.monto,
    required this.fechaPagoUtc,
    required this.metodo,
    required this.concepto,
    required this.anulado,
    this.referencia,
    this.notas,
    this.motivoAnulacion,
  });

  factory PagoRegistrado.fromJson(Map<String, dynamic> json) => PagoRegistrado(
    id: json['id'] as String,
    monto: _num(json['montoDop']),
    fechaPagoUtc: DateTime.parse(json['fechaPagoUtc'] as String),
    metodo: json['metodo'] as String,
    concepto: json['concepto'] as String,
    referencia: json['referencia'] as String?,
    notas: json['notas'] as String?,
    anulado: json['anulado'] as bool,
    motivoAnulacion: json['motivoAnulacion'] as String?,
  );

  final String id;
  final double monto;
  final DateTime fechaPagoUtc;
  final String metodo;
  final String concepto;
  final String? referencia;
  final String? notas;
  final bool anulado;
  final String? motivoAnulacion;
}

class PagosExpediente {
  const PagosExpediente({
    required this.expedienteId,
    required this.codigo,
    required this.estado,
    required this.pagado,
    required this.pendiente,
    required this.estadoPago,
    required this.pagos,
    this.inmueble,
    this.cliente,
    this.honorario,
  });

  factory PagosExpediente.fromJson(Map<String, dynamic> json) =>
      PagosExpediente(
        expedienteId: json['expedienteId'] as String,
        codigo: json['codigo'] as String,
        estado: json['estado'] as int,
        inmueble: json['inmueble'] as String?,
        cliente: json['cliente'] as String?,
        honorario: (json['honorarioDop'] as num?)?.toDouble(),
        pagado: _num(json['pagadoDop']),
        pendiente: _num(json['pendienteDop']),
        estadoPago: json['estadoPago'] as String,
        pagos: [
          for (final p in json['pagos'] as List<dynamic>)
            PagoRegistrado.fromJson(p as Map<String, dynamic>),
        ],
      );

  final String expedienteId;
  final String codigo;
  final int estado;
  final String? inmueble;
  final String? cliente;
  final double? honorario;
  final double pagado;
  final double pendiente;
  final String estadoPago;
  final List<PagoRegistrado> pagos;
}

class MesFinanzas {
  const MesFinanzas({
    required this.anio,
    required this.mes,
    required this.cobrado,
    required this.facturado,
  });

  factory MesFinanzas.fromJson(Map<String, dynamic> json) => MesFinanzas(
    anio: json['anio'] as int,
    mes: json['mes'] as int,
    cobrado: _num(json['cobradoDop']),
    facturado: _num(json['facturadoDop']),
  );

  final int anio;
  final int mes;
  final double cobrado;
  final double facturado;
}

class FinanzasResumen {
  const FinanzasResumen({
    required this.totalHonorarios,
    required this.totalCobrado,
    required this.totalPendiente,
    required this.cobradoMes,
    required this.expedientesConSaldo,
    required this.expedientesSinHonorario,
    required this.meses,
  });

  factory FinanzasResumen.fromJson(Map<String, dynamic> json) =>
      FinanzasResumen(
        totalHonorarios: _num(json['totalHonorariosDop']),
        totalCobrado: _num(json['totalCobradoDop']),
        totalPendiente: _num(json['totalPendienteDop']),
        cobradoMes: _num(json['cobradoMesDop']),
        expedientesConSaldo: json['expedientesConSaldo'] as int,
        expedientesSinHonorario: json['expedientesSinHonorario'] as int,
        meses: [
          for (final m in json['meses'] as List<dynamic>)
            MesFinanzas.fromJson(m as Map<String, dynamic>),
        ],
      );

  final double totalHonorarios;
  final double totalCobrado;
  final double totalPendiente;
  final double cobradoMes;
  final int expedientesConSaldo;
  final int expedientesSinHonorario;
  final List<MesFinanzas> meses;
}

class PagosApiException implements Exception {
  const PagosApiException(this.mensaje);
  final String mensaje;

  @override
  String toString() => mensaje;
}

class PagosApiService {
  PagosApiService({http.Client? client}) : _client = client ?? http.Client();
  final http.Client _client;

  Map<String, String> _headers(String token, {bool json = false}) => {
    'Authorization': 'Bearer $token',
    'Accept': 'application/json',
    if (json) 'Content-Type': 'application/json',
  };

  Future<Map<String, dynamic>> _leer(
    http.Response response,
    String fallback,
  ) async {
    if (response.statusCode == 200) {
      return jsonDecode(utf8.decode(response.bodyBytes))
          as Map<String, dynamic>;
    }
    final texto = utf8.decode(response.bodyBytes).trim();
    if ((response.statusCode == 400 || response.statusCode == 409) &&
        texto.isNotEmpty &&
        !texto.startsWith('{')) {
      throw PagosApiException(texto);
    }
    throw PagosApiException('$fallback (${response.statusCode}).');
  }

  Future<PagosListado> listar(
    String token, {
    String filtro = 'Todos',
    String? busqueda,
    int pagina = 1,
    int tamanoPagina = 10,
  }) async {
    final response = await _client
        .get(
          Uri.parse('${ApiConfig.baseUrl}/api/pagos').replace(
            queryParameters: {
              'filtro': filtro,
              'pagina': '$pagina',
              'tamanoPagina': '$tamanoPagina',
              if (busqueda != null && busqueda.trim().isNotEmpty)
                'busqueda': busqueda.trim(),
            },
          ),
          headers: _headers(token),
        )
        .timeout(const Duration(seconds: 30));
    return PagosListado.fromJson(
      await _leer(response, 'No se pudieron cargar los pagos'),
    );
  }

  Future<PagosExpediente> obtener(String token, String expedienteId) async {
    final response = await _client
        .get(
          Uri.parse('${ApiConfig.baseUrl}/api/pagos/expediente/$expedienteId'),
          headers: _headers(token),
        )
        .timeout(const Duration(seconds: 30));
    return PagosExpediente.fromJson(
      await _leer(response, 'No se pudo cargar el expediente'),
    );
  }

  Future<PagosExpediente> fijarHonorario(
    String token,
    String expedienteId,
    double? honorario,
  ) async {
    final response = await _client
        .put(
          Uri.parse(
            '${ApiConfig.baseUrl}/api/pagos/expediente/$expedienteId/honorario',
          ),
          headers: _headers(token, json: true),
          body: jsonEncode({'honorarioDop': honorario}),
        )
        .timeout(const Duration(seconds: 30));
    return PagosExpediente.fromJson(
      await _leer(response, 'No se pudo guardar el honorario'),
    );
  }

  Future<PagosExpediente> registrarPago(
    String token,
    String expedienteId, {
    required double monto,
    required String metodo,
    required String concepto,
    DateTime? fechaPagoUtc,
    String? referencia,
    String? notas,
  }) async {
    final response = await _client
        .post(
          Uri.parse('${ApiConfig.baseUrl}/api/pagos/expediente/$expedienteId'),
          headers: _headers(token, json: true),
          body: jsonEncode({
            'montoDop': monto,
            'metodo': metodo,
            'concepto': concepto,
            'fechaPagoUtc': fechaPagoUtc?.toUtc().toIso8601String(),
            'referencia': referencia,
            'notas': notas,
          }),
        )
        .timeout(const Duration(seconds: 30));
    return PagosExpediente.fromJson(
      await _leer(response, 'No se pudo registrar el pago'),
    );
  }

  Future<PagosExpediente> anular(
    String token,
    String pagoId,
    String motivo,
  ) async {
    final response = await _client
        .post(
          Uri.parse('${ApiConfig.baseUrl}/api/pagos/$pagoId/anular'),
          headers: _headers(token, json: true),
          body: jsonEncode({'motivo': motivo}),
        )
        .timeout(const Duration(seconds: 30));
    return PagosExpediente.fromJson(
      await _leer(response, 'No se pudo anular el pago'),
    );
  }

  Future<FinanzasResumen> finanzas(String token) async {
    final response = await _client
        .get(
          Uri.parse('${ApiConfig.baseUrl}/api/pagos/finanzas'),
          headers: _headers(token),
        )
        .timeout(const Duration(seconds: 30));
    return FinanzasResumen.fromJson(
      await _leer(response, 'No se pudieron cargar las finanzas'),
    );
  }

  void close() => _client.close();
}
