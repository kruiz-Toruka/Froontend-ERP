import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:toruka_erp/data/contabilidad/contabilidad_api_service.dart';

void main() {
  test('resumen interpreta los totales del mes', () async {
    final client = MockClient((request) async {
      expect(request.url.path, '/api/contabilidad/resumen');
      return http.Response(
        jsonEncode({
          'ingresosDop': 350160.88,
          'egresosDop': 424171.10,
          'balanceDop': -74010.22,
          'itbisFacturadoDop': 0,
          'itbisComprasDop': 10,
          'comisionesPendientesDop': 0,
          'ingresosPorCategoria': [
            {'clave': 'Tasacion', 'cantidad': 3, 'total': 350160.88},
          ],
          'egresosPorCategoria': [],
          'ingresosPorFormaPago': [],
          'egresosPorFormaPago': [],
          'comisiones': [],
        }),
        200,
        headers: {'content-type': 'application/json; charset=utf-8'},
      );
    });
    final r = await ContabilidadApiService(client: client)
        .resumen('t', 2026, 9);
    expect(r.balance, -74010.22);
    expect(r.ingresosPorCategoria.single.cantidad, 3);
  });

  test('un 409 muestra el mensaje del servidor', () async {
    final client = MockClient(
      (_) async => http.Response.bytes(
        utf8.encode('El ingreso tiene comisiones ya pagadas'),
        409,
      ),
    );
    expect(
      ContabilidadApiService(client: client).anularMovimiento('t', 'id', 'm'),
      throwsA(
        isA<ContabilidadApiException>().having(
          (e) => e.mensaje,
          'mensaje',
          contains('comisiones'),
        ),
      ),
    );
  });

  test('socios y nómina leen sus datos y registran el pago', () async {
    final client = MockClient((request) async {
      if (request.url.path == '/api/contabilidad/socios') {
        return http.Response(
          jsonEncode([
            {
              'id': 'socio-1',
              'nombre': 'Pablo Castillo',
              'cargo': 'Socio',
              'participacionPorcentual': 25,
              'fechaIngreso': '2026-01-01T00:00:00Z',
              'activo': true,
            },
          ]),
          200,
        );
      }
      if (request.url.path == '/api/contabilidad/nomina') {
        return http.Response(
          jsonEncode([
            {
              'id': 'nomina-1',
              'socioId': 'socio-1',
              'beneficiario': 'Pablo Castillo',
              'anio': 2026,
              'mes': 9,
              'salarioBase': 30000,
              'comisiones': 2500,
              'bonificaciones': 500,
              'deducciones': 3000,
              'neto': 30000,
              'pagada': false,
            },
          ]),
          200,
        );
      }
      if (request.url.path == '/api/contabilidad/nomina/nomina-1/pagar') {
        expect(request.method, 'POST');
        expect(jsonDecode(request.body)['formaPago'], 'Transferencia');
        return http.Response(jsonEncode({'id': 'movimiento-1'}), 200);
      }
      return http.Response('Ruta inesperada: ${request.url.path}', 404);
    });
    final service = ContabilidadApiService(client: client);

    final socios = await service.socios('token');
    final nomina = await service.nomina('token', anio: 2026, mes: 9);
    await service.pagarRegistroNomina(
      'token',
      'nomina-1',
      formaPago: 'Transferencia',
    );

    expect(socios.single.participacionPorcentual, 25);
    expect(nomina.single.neto, 30000);
    expect(nomina.single.pagada, isFalse);
  });

  test('configura perfiles, genera nómina y procesa obligaciones fiscales', () async {
    final client = MockClient((request) async {
      if (request.url.path == '/api/contabilidad/nomina/configuraciones') {
        return http.Response(
          jsonEncode([
            {
              'usuarioId': 'empleado-1',
              'sueldoMensual': 50000,
              'afpPorcentaje': 2.87,
              'sfsPorcentaje': 3.04,
              'isrPorQuincena': 927,
              'activa': true,
            },
          ]),
          200,
        );
      }
      if (request.url.path ==
          '/api/contabilidad/nomina/configuraciones/empleado-1') {
        expect(request.method, 'PUT');
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        expect(body['sueldoMensual'], 50000);
        expect(body['isrPorQuincena'], 927);
        return http.Response(jsonEncode({'usuarioId': 'empleado-1'}), 200);
      }
      if (request.url.path == '/api/contabilidad/nomina/generar') {
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        expect(body['quincena'], 2);
        return http.Response(
          jsonEncode([
            {
              'id': 'nomina-2',
              'usuarioId': 'empleado-1',
              'beneficiario': 'Ana Empleada',
              'anio': 2026,
              'mes': 9,
              'quincena': 2,
              'salarioBase': 25000,
              'comisiones': 0,
              'bonificaciones': 0,
              'afpDeduccion': 717.5,
              'sfsDeduccion': 760,
              'isr': 927,
              'otrasDeducciones': 0,
              'deducciones': 2404.5,
              'neto': 22595.5,
              'pagada': false,
            },
          ]),
          200,
        );
      }
      if (request.url.path == '/api/contabilidad/obligaciones-fiscales') {
        return http.Response(
          jsonEncode([
            {
              'id': 'itbis',
              'codigo': 'ITBIS-PAGO',
              'nombre': 'Pagar ITBIS',
              'tipo': 1,
              'anio': 2026,
              'mes': 9,
              'fechaVencimiento': '2026-09-21T00:00:00Z',
              'montoSugerido': 1200,
              'completada': false,
            },
          ]),
          200,
        );
      }
      if (request.url.path ==
          '/api/contabilidad/obligaciones-fiscales/itbis/pagar') {
        expect((jsonDecode(request.body) as Map)['monto'], 1350);
        return http.Response(jsonEncode({'id': 'egreso-1'}), 200);
      }
      if (request.url.path ==
          '/api/contabilidad/obligaciones-fiscales/ir1/presentar') {
        expect(request.method, 'POST');
        return http.Response(jsonEncode({'id': 'ir1'}), 200);
      }
      return http.Response('Ruta inesperada: ${request.url.path}', 404);
    });
    final service = ContabilidadApiService(client: client);

    final perfiles = await service.configuracionesNomina('token');
    await service.guardarConfiguracionNomina(
      'token',
      usuarioId: 'empleado-1',
      sueldoMensual: 50000,
      afpPorcentaje: 2.87,
      sfsPorcentaje: 3.04,
      isrPorQuincena: 927,
      activa: true,
    );
    final nomina = await service.generarNomina(
      'token',
      anio: 2026,
      mes: 9,
      quincena: 2,
    );
    final obligaciones = await service.obligacionesFiscales(
      'token',
      anio: 2026,
      mes: 9,
    );
    await service.pagarObligacionFiscal(
      'token',
      'itbis',
      monto: 1350,
      formaPago: 'Transferencia',
    );
    await service.presentarDeclaracionFiscal('token', 'ir1');

    expect(perfiles.single.sueldoMensual, 50000);
    expect(nomina.single.quincena, 2);
    expect(nomina.single.afp, 717.5);
    expect(obligaciones.single.montoSugerido, 1200);
    expect(obligaciones.single.esPago, isTrue);
  });
}
