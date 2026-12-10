import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../core/config/api_config.dart';
import '../expedientes/bandeja_revision_api_service.dart' show Pagina;

double _num(Object? v) => (v as num?)?.toDouble() ?? 0;

class MovimientoContable {
  const MovimientoContable({
    required this.id,
    required this.tipo,
    required this.categoria,
    required this.fecha,
    required this.descripcion,
    required this.total,
    required this.moneda,
    required this.automatico,
    required this.anulado,
    this.tercero,
    this.ncf,
    this.formaPago,
    this.motivoAnulacion,
  });

  factory MovimientoContable.fromJson(Map<String, dynamic> json) =>
      MovimientoContable(
        id: json['id'] as String,
        tipo: json['tipo'] as int,
        categoria: json['categoria'] as String,
        fecha: DateTime.parse(json['fecha'] as String),
        descripcion: json['descripcion'] as String,
        tercero: json['tercero'] as String?,
        ncf: json['ncf'] as String?,
        total: _num(json['total']),
        moneda: json['moneda'] as String? ?? 'DOP',
        formaPago: json['formaPago'] as String?,
        automatico: json['automatico'] as bool? ?? false,
        anulado: json['anulado'] as bool? ?? false,
        motivoAnulacion: json['motivoAnulacion'] as String?,
      );

  final String id;
  final int tipo;
  final String categoria;
  final DateTime fecha;
  final String descripcion;
  final String? tercero;
  final String? ncf;
  final double total;
  final String moneda;
  final String? formaPago;
  final bool automatico;
  final bool anulado;
  final String? motivoAnulacion;

  bool get esIngreso => tipo == 1;
}

class GrupoContable {
  const GrupoContable({
    required this.clave,
    required this.cantidad,
    required this.total,
  });

  factory GrupoContable.fromJson(Map<String, dynamic> json) => GrupoContable(
    clave: json['clave'] as String,
    cantidad: json['cantidad'] as int,
    total: _num(json['total']),
  );

  final String clave;
  final int cantidad;
  final double total;
}

class ComisionResumen {
  const ComisionResumen({
    required this.nombre,
    required this.porcentaje,
    required this.total,
    required this.pagado,
    required this.pendiente,
  });

  factory ComisionResumen.fromJson(Map<String, dynamic> json) =>
      ComisionResumen(
        nombre: json['nombre'] as String,
        porcentaje: _num(json['porcentaje']),
        total: _num(json['totalDop']),
        pagado: _num(json['pagadoDop']),
        pendiente: _num(json['pendienteDop']),
      );

  final String nombre;
  final double porcentaje;
  final double total;
  final double pagado;
  final double pendiente;
}

class ResumenContable {
  const ResumenContable({
    required this.ingresos,
    required this.egresos,
    required this.balance,
    required this.itbisFacturado,
    required this.itbisCompras,
    required this.comisionesPendientes,
    required this.ingresosPorCategoria,
    required this.egresosPorCategoria,
    required this.ingresosPorFormaPago,
    required this.egresosPorFormaPago,
    required this.comisiones,
  });

  factory ResumenContable.fromJson(Map<String, dynamic> json) {
    List<GrupoContable> grupos(String k) => [
      for (final g in json[k] as List<dynamic>)
        GrupoContable.fromJson(g as Map<String, dynamic>),
    ];
    return ResumenContable(
      ingresos: _num(json['ingresosDop']),
      egresos: _num(json['egresosDop']),
      balance: _num(json['balanceDop']),
      itbisFacturado: _num(json['itbisFacturadoDop']),
      itbisCompras: _num(json['itbisComprasDop']),
      comisionesPendientes: _num(json['comisionesPendientesDop']),
      ingresosPorCategoria: grupos('ingresosPorCategoria'),
      egresosPorCategoria: grupos('egresosPorCategoria'),
      ingresosPorFormaPago: grupos('ingresosPorFormaPago'),
      egresosPorFormaPago: grupos('egresosPorFormaPago'),
      comisiones: [
        for (final c in json['comisiones'] as List<dynamic>)
          ComisionResumen.fromJson(c as Map<String, dynamic>),
      ],
    );
  }

  final double ingresos;
  final double egresos;
  final double balance;
  final double itbisFacturado;
  final double itbisCompras;
  final double comisionesPendientes;
  final List<GrupoContable> ingresosPorCategoria;
  final List<GrupoContable> egresosPorCategoria;
  final List<GrupoContable> ingresosPorFormaPago;
  final List<GrupoContable> egresosPorFormaPago;
  final List<ComisionResumen> comisiones;
}

class Beneficiario {
  const Beneficiario({
    required this.id,
    required this.nombre,
    required this.porcentaje,
    required this.activo,
  });

  factory Beneficiario.fromJson(Map<String, dynamic> json) => Beneficiario(
    id: json['id'] as String,
    nombre: json['nombre'] as String,
    porcentaje: _num(json['porcentaje']),
    activo: json['activo'] as bool,
  );

  final String id;
  final String nombre;
  final double porcentaje;
  final bool activo;
}

class SocioEmpresa {
  const SocioEmpresa({
    required this.id,
    required this.nombre,
    required this.fechaIngreso,
    required this.activo,
    this.cargo,
    this.participacionPorcentual,
    this.observacion,
  });

  factory SocioEmpresa.fromJson(Map<String, dynamic> json) => SocioEmpresa(
    id: json['id'] as String,
    nombre: json['nombre'] as String,
    cargo: json['cargo'] as String?,
    participacionPorcentual: json['participacionPorcentual'] == null
        ? null
        : _num(json['participacionPorcentual']),
    fechaIngreso: DateTime.parse(json['fechaIngreso'] as String),
    activo: json['activo'] as bool,
    observacion: json['observacion'] as String?,
  );

  final String id;
  final String nombre;
  final String? cargo;
  final double? participacionPorcentual;
  final DateTime fechaIngreso;
  final bool activo;
  final String? observacion;
}

class RegistroNomina {
  const RegistroNomina({
    required this.id,
    required this.beneficiario,
    required this.anio,
    required this.mes,
    required this.quincena,
    required this.salarioBase,
    required this.comisiones,
    required this.bonificaciones,
    required this.afp,
    required this.sfs,
    required this.isr,
    required this.otrasDeducciones,
    required this.deducciones,
    required this.neto,
    required this.pagada,
    this.usuarioId,
    this.socioId,
    this.fechaPago,
  });

  factory RegistroNomina.fromJson(Map<String, dynamic> json) => RegistroNomina(
    id: json['id'] as String,
    usuarioId: json['usuarioId'] as String?,
    socioId: json['socioId'] as String?,
    beneficiario: json['beneficiario'] as String,
    anio: json['anio'] as int,
    mes: json['mes'] as int,
    quincena: json['quincena'] as int? ?? 1,
    salarioBase: _num(json['salarioBase']),
    comisiones: _num(json['comisiones']),
    bonificaciones: _num(json['bonificaciones']),
    afp: _num(json['afpDeduccion']),
    sfs: _num(json['sfsDeduccion']),
    isr: _num(json['isr']),
    otrasDeducciones: _num(json['otrasDeducciones']),
    deducciones: _num(json['deducciones']),
    neto: _num(json['neto']),
    pagada: json['pagada'] as bool,
    fechaPago: json['fechaPagoUtc'] == null
        ? null
        : DateTime.parse(json['fechaPagoUtc'] as String),
  );

  final String id;
  final String? usuarioId;
  final String? socioId;
  final String beneficiario;
  final int anio;
  final int mes;
  final int quincena;
  final double salarioBase;
  final double comisiones;
  final double bonificaciones;
  final double afp;
  final double sfs;
  final double isr;
  final double otrasDeducciones;
  final double deducciones;
  final double neto;
  final bool pagada;
  final DateTime? fechaPago;
}

class ConfiguracionNomina {
  const ConfiguracionNomina({
    required this.usuarioId,
    required this.sueldoMensual,
    required this.afpPorcentaje,
    required this.sfsPorcentaje,
    required this.isrPorQuincena,
    required this.activa,
  });

  factory ConfiguracionNomina.fromJson(Map<String, dynamic> json) =>
      ConfiguracionNomina(
        usuarioId: json['usuarioId'] as String,
        sueldoMensual: _num(json['sueldoMensual']),
        afpPorcentaje: _num(json['afpPorcentaje']),
        sfsPorcentaje: _num(json['sfsPorcentaje']),
        isrPorQuincena: _num(json['isrPorQuincena']),
        activa: json['activa'] as bool,
      );

  final String usuarioId;
  final double sueldoMensual;
  final double afpPorcentaje;
  final double sfsPorcentaje;
  final double isrPorQuincena;
  final bool activa;
}

class ObligacionFiscal {
  const ObligacionFiscal({
    required this.id,
    required this.codigo,
    required this.nombre,
    required this.tipo,
    required this.anio,
    required this.mes,
    required this.fechaVencimiento,
    required this.completada,
    this.monto,
    this.montoSugerido,
  });

  factory ObligacionFiscal.fromJson(Map<String, dynamic> json) =>
      ObligacionFiscal(
        id: json['id'] as String,
        codigo: json['codigo'] as String,
        nombre: json['nombre'] as String,
        tipo: json['tipo'] as int,
        anio: json['anio'] as int,
        mes: json['mes'] as int,
        fechaVencimiento: DateTime.parse(json['fechaVencimiento'] as String),
        monto: json['monto'] == null ? null : _num(json['monto']),
        montoSugerido: json['montoSugerido'] == null
            ? null
            : _num(json['montoSugerido']),
        completada: json['completada'] as bool,
      );

  final String id;
  final String codigo;
  final String nombre;
  final int tipo;
  final int anio;
  final int mes;
  final DateTime fechaVencimiento;
  final double? monto;
  final double? montoSugerido;
  final bool completada;

  bool get esPago => tipo == 1;
}

class ComisionFila {
  const ComisionFila({
    required this.id,
    required this.beneficiarioId,
    required this.beneficiario,
    required this.fecha,
    required this.descripcion,
    required this.porcentaje,
    required this.monto,
    required this.pagada,
    this.tercero,
  });

  factory ComisionFila.fromJson(Map<String, dynamic> json) => ComisionFila(
    id: json['id'] as String,
    beneficiarioId: json['beneficiarioId'] as String,
    beneficiario: json['beneficiario'] as String,
    fecha: DateTime.parse(json['fecha'] as String),
    descripcion: json['descripcion'] as String,
    tercero: json['tercero'] as String?,
    porcentaje: _num(json['porcentaje']),
    monto: _num(json['montoDop']),
    pagada: json['pagada'] as bool,
  );

  final String id;
  final String beneficiarioId;
  final String beneficiario;
  final DateTime fecha;
  final String descripcion;
  final String? tercero;
  final double porcentaje;
  final double monto;
  final bool pagada;
}

class ContabilidadApiException implements Exception {
  const ContabilidadApiException(this.mensaje);
  final String mensaje;

  @override
  String toString() => mensaje;
}

class ContabilidadApiService {
  ContabilidadApiService({http.Client? client})
    : _client = client ?? http.Client();
  final http.Client _client;

  void close() => _client.close();

  Map<String, String> _headers(String token, {bool json = false}) => {
    'Authorization': 'Bearer $token',
    'Accept': 'application/json',
    if (json) 'Content-Type': 'application/json',
  };

  dynamic _leer(http.Response response, String fallback) {
    if (response.statusCode == 200) {
      return jsonDecode(utf8.decode(response.bodyBytes));
    }
    final texto = utf8.decode(response.bodyBytes).trim();
    if ((response.statusCode == 400 || response.statusCode == 409) &&
        texto.isNotEmpty &&
        !texto.startsWith('{')) {
      throw ContabilidadApiException(texto);
    }
    throw ContabilidadApiException('$fallback (${response.statusCode}).');
  }

  Uri _uri(String ruta, [Map<String, String>? query]) =>
      Uri.parse('${ApiConfig.baseUrl}/api/contabilidad/$ruta')
          .replace(queryParameters: query);

  Pagina<T> _pagina<T>(
    Map<String, dynamic> json,
    T Function(Map<String, dynamic>) mapa,
  ) => Pagina<T>(
    items: [
      for (final i in json['items'] as List<dynamic>)
        mapa(i as Map<String, dynamic>),
    ],
    pagina: json['pagina'] as int,
    totalElementos: json['totalElementos'] as int,
    totalPaginas: json['totalPaginas'] as int,
  );

  Future<ResumenContable> resumen(String token, int anio, int mes) async {
    final response = await _client
        .get(
          _uri('resumen', {'anio': '$anio', 'mes': '$mes'}),
          headers: _headers(token),
        )
        .timeout(const Duration(seconds: 30));
    return ResumenContable.fromJson(
      _leer(response, 'No se pudo cargar el resumen') as Map<String, dynamic>,
    );
  }

  Future<Pagina<MovimientoContable>> movimientos(
    String token, {
    required int anio,
    required int mes,
    int? tipo,
    String? busqueda,
    int pagina = 1,
    int tamanoPagina = 20,
  }) async {
    final response = await _client
        .get(
          _uri('movimientos', {
            'anio': '$anio',
            'mes': '$mes',
            'pagina': '$pagina',
            'tamanoPagina': '$tamanoPagina',
            if (tipo != null) 'tipo': '$tipo',
            if (busqueda != null && busqueda.trim().isNotEmpty)
              'busqueda': busqueda.trim(),
          }),
          headers: _headers(token),
        )
        .timeout(const Duration(seconds: 30));
    return _pagina(
      _leer(response, 'No se pudieron cargar los movimientos')
          as Map<String, dynamic>,
      MovimientoContable.fromJson,
    );
  }

  Future<void> crearMovimiento(
    String token, {
    required int tipo,
    required String categoria,
    required DateTime fecha,
    required String descripcion,
    required double subtotal,
    double itbis = 0,
    double propinaLey = 0,
    String? tercero,
    String? ncf,
    String? formaPago,
    String moneda = 'DOP',
    double? montoOriginal,
    double? tasaCambio,
    bool aplicarComisiones = true,
  }) async {
    final response = await _client
        .post(
          _uri('movimientos'),
          headers: _headers(token, json: true),
          body: jsonEncode({
            'tipo': tipo,
            'categoria': categoria,
            'fecha': DateTime.utc(
              fecha.year,
              fecha.month,
              fecha.day,
            ).toIso8601String(),
            'descripcion': descripcion,
            'subtotal': subtotal,
            'itbis': itbis,
            'propinaLey': propinaLey,
            'tercero': tercero,
            'ncf': ncf,
            'formaPago': formaPago,
            'moneda': moneda,
            'montoOriginal': montoOriginal,
            'tasaCambio': tasaCambio,
            'aplicarComisiones': aplicarComisiones,
          }),
        )
        .timeout(const Duration(seconds: 30));
    _leer(response, 'No se pudo guardar el movimiento');
  }

  Future<void> anularMovimiento(String token, String id, String motivo) async {
    final response = await _client
        .post(
          _uri('movimientos/$id/anular'),
          headers: _headers(token, json: true),
          body: jsonEncode({'motivo': motivo}),
        )
        .timeout(const Duration(seconds: 30));
    _leer(response, 'No se pudo anular el movimiento');
  }

  Future<List<Beneficiario>> beneficiarios(String token) async {
    final response = await _client
        .get(_uri('beneficiarios'), headers: _headers(token))
        .timeout(const Duration(seconds: 30));
    return [
      for (final b in _leer(
        response,
        'No se pudieron cargar los beneficiarios',
      ) as List<dynamic>)
        Beneficiario.fromJson(b as Map<String, dynamic>),
    ];
  }

  Future<void> crearBeneficiario(
    String token, {
    required String nombre,
    required double porcentaje,
  }) async {
    final response = await _client
        .post(
          _uri('beneficiarios'),
          headers: _headers(token, json: true),
          body: jsonEncode({'nombre': nombre, 'porcentaje': porcentaje}),
        )
        .timeout(const Duration(seconds: 30));
    _leer(response, 'No se pudo crear el beneficiario');
  }

  Future<void> actualizarBeneficiario(
    String token,
    String id, {
    double? porcentaje,
    bool? activo,
  }) async {
    final response = await _client
        .put(
          _uri('beneficiarios/$id'),
          headers: _headers(token, json: true),
          body: jsonEncode({'porcentaje': porcentaje, 'activo': activo}),
        )
        .timeout(const Duration(seconds: 30));
    _leer(response, 'No se pudo actualizar el beneficiario');
  }

  Future<Pagina<ComisionFila>> comisiones(
    String token, {
    bool? pagada,
    int pagina = 1,
    int tamanoPagina = 20,
  }) async {
    final response = await _client
        .get(
          _uri('comisiones', {
            'pagina': '$pagina',
            'tamanoPagina': '$tamanoPagina',
            if (pagada != null) 'pagada': '$pagada',
          }),
          headers: _headers(token),
        )
        .timeout(const Duration(seconds: 30));
    return _pagina(
      _leer(response, 'No se pudieron cargar las comisiones')
          as Map<String, dynamic>,
      ComisionFila.fromJson,
    );
  }

  Future<void> pagarComisiones(
    String token,
    List<String> ids, {
    String? formaPago,
  }) async {
    final response = await _client
        .post(
          _uri('comisiones/pagar'),
          headers: _headers(token, json: true),
          body: jsonEncode({'ids': ids, 'formaPago': formaPago}),
        )
        .timeout(const Duration(seconds: 30));
    _leer(response, 'No se pudo pagar las comisiones');
  }

  Future<List<SocioEmpresa>> socios(String token) async {
    final response = await _client
        .get(_uri('socios'), headers: _headers(token))
        .timeout(const Duration(seconds: 30));
    return [
      for (final socio in _leer(
        response,
        'No se pudieron cargar los socios',
      ) as List<dynamic>)
        SocioEmpresa.fromJson(socio as Map<String, dynamic>),
    ];
  }

  Future<void> crearSocio(
    String token, {
    required String nombre,
    String? cargo,
    double? participacionPorcentual,
    required DateTime fechaIngreso,
    String? observacion,
  }) async {
    final response = await _client
        .post(
          _uri('socios'),
          headers: _headers(token, json: true),
          body: jsonEncode({
            'nombre': nombre,
            'cargo': cargo,
            'participacionPorcentual': participacionPorcentual,
            'fechaIngreso': DateTime.utc(
              fechaIngreso.year,
              fechaIngreso.month,
              fechaIngreso.day,
            ).toIso8601String(),
            'observacion': observacion,
          }),
        )
        .timeout(const Duration(seconds: 30));
    _leer(response, 'No se pudo crear el socio');
  }

  Future<void> actualizarSocio(
    String token,
    String id, {
    String? nombre,
    String? cargo,
    double? participacionPorcentual,
    DateTime? fechaIngreso,
    bool? activo,
    String? observacion,
  }) async {
    final response = await _client
        .put(
          _uri('socios/$id'),
          headers: _headers(token, json: true),
          body: jsonEncode({
            'nombre': nombre,
            'cargo': cargo,
            'participacionPorcentual': participacionPorcentual,
            'fechaIngreso': fechaIngreso == null
                ? null
                : DateTime.utc(
                    fechaIngreso.year,
                    fechaIngreso.month,
                    fechaIngreso.day,
                  ).toIso8601String(),
            'activo': activo,
            'observacion': observacion,
          }),
        )
        .timeout(const Duration(seconds: 30));
    _leer(response, 'No se pudo actualizar el socio');
  }

  Future<List<RegistroNomina>> nomina(
    String token, {
    required int anio,
    required int mes,
    int quincena = 1,
  }) async {
    final response = await _client
        .get(
          _uri('nomina', {
            'anio': '$anio',
            'mes': '$mes',
            'quincena': '$quincena',
          }),
          headers: _headers(token),
        )
        .timeout(const Duration(seconds: 30));
    return [
      for (final registro
          in _leer(response, 'No se pudo cargar la nómina') as List<dynamic>)
        RegistroNomina.fromJson(registro as Map<String, dynamic>),
    ];
  }

  Future<List<ConfiguracionNomina>> configuracionesNomina(
    String token,
  ) async {
    final response = await _client
        .get(_uri('nomina/configuraciones'), headers: _headers(token))
        .timeout(const Duration(seconds: 30));
    return [
      for (final config
          in _leer(
                response,
                'No se pudieron cargar las configuraciones de nómina',
              )
              as List<dynamic>)
        ConfiguracionNomina.fromJson(config as Map<String, dynamic>),
    ];
  }

  Future<void> guardarConfiguracionNomina(
    String token, {
    required String usuarioId,
    required double sueldoMensual,
    required double afpPorcentaje,
    required double sfsPorcentaje,
    required double isrPorQuincena,
    required bool activa,
  }) async {
    final response = await _client
        .put(
          _uri('nomina/configuraciones/${Uri.encodeComponent(usuarioId)}'),
          headers: _headers(token, json: true),
          body: jsonEncode({
            'sueldoMensual': sueldoMensual,
            'afpPorcentaje': afpPorcentaje,
            'sfsPorcentaje': sfsPorcentaje,
            'isrPorQuincena': isrPorQuincena,
            'activa': activa,
          }),
        )
        .timeout(const Duration(seconds: 30));
    _leer(response, 'No se pudo guardar la configuración de nómina');
  }

  Future<List<RegistroNomina>> generarNomina(
    String token, {
    required int anio,
    required int mes,
    required int quincena,
  }) async {
    final response = await _client
        .post(
          _uri('nomina/generar'),
          headers: _headers(token, json: true),
          body: jsonEncode({
            'anio': anio,
            'mes': mes,
            'quincena': quincena,
          }),
        )
        .timeout(const Duration(seconds: 30));
    return [
      for (final registro
          in _leer(response, 'No se pudo generar la nómina') as List<dynamic>)
        RegistroNomina.fromJson(registro as Map<String, dynamic>),
    ];
  }

  Future<void> crearRegistroNomina(
    String token, {
    String? usuarioId,
    String? socioId,
    required int anio,
    required int mes,
    int quincena = 1,
    required double salarioBase,
    double comisiones = 0,
    double bonificaciones = 0,
    double afpDeduccion = 0,
    double sfsDeduccion = 0,
    double isr = 0,
    double otrasDeducciones = 0,
  }) async {
    final response = await _client
        .post(
          _uri('nomina'),
          headers: _headers(token, json: true),
          body: jsonEncode({
            'usuarioId': usuarioId,
            'socioId': socioId,
            'anio': anio,
            'mes': mes,
            'quincena': quincena,
            'salarioBase': salarioBase,
            'comisiones': comisiones,
            'bonificaciones': bonificaciones,
            'afpDeduccion': afpDeduccion,
            'sfsDeduccion': sfsDeduccion,
            'isr': isr,
            'otrasDeducciones': otrasDeducciones,
          }),
        )
        .timeout(const Duration(seconds: 30));
    _leer(response, 'No se pudo crear el registro de nómina');
  }

  Future<void> actualizarRegistroNomina(
    String token,
    String id, {
    required double salarioBase,
    required double comisiones,
    required double bonificaciones,
    required double afpDeduccion,
    required double sfsDeduccion,
    required double isr,
    required double otrasDeducciones,
  }) async {
    final response = await _client
        .put(
          _uri('nomina/$id'),
          headers: _headers(token, json: true),
          body: jsonEncode({
            'salarioBase': salarioBase,
            'comisiones': comisiones,
            'bonificaciones': bonificaciones,
            'afpDeduccion': afpDeduccion,
            'sfsDeduccion': sfsDeduccion,
            'isr': isr,
            'otrasDeducciones': otrasDeducciones,
          }),
        )
        .timeout(const Duration(seconds: 30));
    _leer(response, 'No se pudo actualizar el registro de nómina');
  }

  Future<void> pagarRegistroNomina(
    String token,
    String id, {
    DateTime? fechaPago,
    String? formaPago,
  }) async {
    final response = await _client
        .post(
          _uri('nomina/$id/pagar'),
          headers: _headers(token, json: true),
          body: jsonEncode({
            'fechaPago': fechaPago == null
                ? null
                : DateTime.utc(
                    fechaPago.year,
                    fechaPago.month,
                    fechaPago.day,
                  ).toIso8601String(),
            'formaPago': formaPago,
          }),
        )
        .timeout(const Duration(seconds: 30));
    _leer(response, 'No se pudo registrar el pago de nómina');
  }

  Future<void> anularPagoNomina(
    String token,
    String id, {
    required String motivo,
  }) async {
    final response = await _client
        .post(
          _uri('nomina/$id/anular-pago'),
          headers: _headers(token, json: true),
          body: jsonEncode({'motivo': motivo}),
        )
        .timeout(const Duration(seconds: 30));
    _leer(response, 'No se pudo anular el pago de nómina');
  }

  Future<List<ObligacionFiscal>> obligacionesFiscales(
    String token, {
    required int anio,
    required int mes,
  }) async {
    final response = await _client
        .get(
          _uri('obligaciones-fiscales', {'anio': '$anio', 'mes': '$mes'}),
          headers: _headers(token),
        )
        .timeout(const Duration(seconds: 30));
    return [
      for (final obligacion
          in _leer(
                response,
                'No se pudieron cargar las obligaciones fiscales',
              )
              as List<dynamic>)
        ObligacionFiscal.fromJson(obligacion as Map<String, dynamic>),
    ];
  }

  Future<void> pagarObligacionFiscal(
    String token,
    String id, {
    required double monto,
    String? formaPago,
  }) async {
    final response = await _client
        .post(
          _uri('obligaciones-fiscales/$id/pagar'),
          headers: _headers(token, json: true),
          body: jsonEncode({'monto': monto, 'formaPago': formaPago}),
        )
        .timeout(const Duration(seconds: 30));
    _leer(response, 'No se pudo registrar el pago de la obligación');
  }

  Future<void> presentarDeclaracionFiscal(String token, String id) async {
    final response = await _client
        .post(
          _uri('obligaciones-fiscales/$id/presentar'),
          headers: _headers(token),
        )
        .timeout(const Duration(seconds: 30));
    _leer(response, 'No se pudo marcar la declaración como presentada');
  }

  Future<void> anularPagoObligacionFiscal(
    String token,
    String id, {
    required String motivo,
  }) async {
    final response = await _client
        .post(
          _uri('obligaciones-fiscales/$id/anular-pago'),
          headers: _headers(token, json: true),
          body: jsonEncode({'motivo': motivo}),
        )
        .timeout(const Duration(seconds: 30));
    _leer(response, 'No se pudo anular el pago de la obligación');
  }
}
