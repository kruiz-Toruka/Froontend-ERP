import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:toruka_erp/data/expedientes/comparables_api_service.dart';
import 'package:toruka_erp/domain/expedientes/expediente_detalle.dart';
import 'package:toruka_erp/features/expedientes/presentation/comparables_tab.dart';
import 'package:toruka_erp/features/shared/presentation/expediente_location_map.dart';

ExpedienteDetalle detalle({bool permiso = false, bool ubicacion = true}) =>
    ExpedienteDetalle.fromJson({
      'id': 'expediente',
      'inmuebleDto': {
        'tipoInmueble': 2,
        if (ubicacion) 'latitud': 18.5,
        if (ubicacion) 'longitud': -69.9,
      },
      'permisos': {'puedeRegistrarTasacion': permiso},
    });

void main() {
  test('servicio envía filtros y lee el contrato camelCase', () async {
    final service = ComparablesApiService(
      client: MockClient((request) async {
        expect(request.headers['Authorization'], 'Bearer token');
        expect(request.url.queryParameters['expedienteId'], 'expediente');
        expect(request.url.queryParameters['radioKm'], '5.0');
        expect(request.url.queryParameters['areaConstruidaMin'], '50.0');
        return http.Response(
          jsonEncode({
            'promedio': 100000,
            'minimo': 100000,
            'maximo': 100000,
            'items': [
              {
                'expedienteId': 'otro',
                'codigo': 'EXP-1',
                'inmuebleId': 'inmueble',
                'titulo': 'Apartamento',
                'tipoInmueble': 2,
                'direccion': 'Calle',
                'ciudad': 'Santo Domingo',
                'provincia': 'Santo Domingo',
                'latitud': 18.5,
                'longitud': -69.9,
                'valorDop': 100000,
                'fechaTasacion': '2026-01-01',
                'distanciaKm': 1.2,
              },
            ],
          }),
          200,
        );
      }),
    );
    addTearDown(service.close);
    final result = await service.buscar(
      token: 'token',
      expedienteId: 'expediente',
      radioKm: 5,
      areaConstruidaMin: 50,
    );
    expect(result.items.single.titulo, 'Apartamento');
    expect(result.promedio, 100000);
    expect(result.items.single.fechaTasacion, DateTime(2026, 1, 1));
    expect(
      Comparable.fromJson({
        'inmuebleId': 'x',
        'titulo': 'Sin valor',
        'tipoInmueble': 2,
        'direccion': 'Calle',
        'ciudad': 'SD',
        'provincia': 'SD',
        'latitud': 18.5,
        'longitud': -69.9,
        'valorDop': null,
        'fechaTasacion': null,
        'distanciaKm': 0.5,
      }).tieneValor,
      isFalse,
    );
  });

  test(
    'registro conserva precisión decimal y rechaza entrada inválida',
    () async {
      var requests = 0;
      final service = ComparablesApiService(
        client: MockClient((request) async {
          requests++;
          expect(request.method, 'PUT');
          expect(request.body, contains('"valorDop":9999999999999999.99'));
          return http.Response(
            '{"valorDop":1,"fechaTasacion":"2026-01-01"}',
            200,
          );
        }),
      );
      addTearDown(service.close);
      await service.registrar(
        token: 'token',
        expedienteId: 'expediente',
        valorDop: '9999999999999999.99',
        fechaTasacion: '2026-01-01',
      );
      await expectLater(
        service.registrar(
          token: 'token',
          expedienteId: 'expediente',
          valorDop: '1.234',
          fechaTasacion: '2026-01-01',
        ),
        throwsA(isA<ComparablesException>()),
      );
      expect(requests, 1);
    },
  );

  testWidgets('valoración respeta permisos y presenta errores', (tester) async {
    final service = ComparablesApiService(
      client: MockClient(
        (request) async => http.Response(
          'Inválido',
          400,
          headers: {'content-type': 'text/plain; charset=utf-8'},
        ),
      ),
    );
    addTearDown(service.close);
    Widget pantalla(bool permiso) => MaterialApp(
      home: Scaffold(
        body: SingleChildScrollView(
          child: ValoracionTab(
            detail: detalle(permiso: permiso),
            token: 'token',
            onSaved: () {},
            service: service,
          ),
        ),
      ),
    );
    await tester.pumpWidget(pantalla(false));
    expect(find.text('Guardar tasación'), findsNothing);
    expect(find.text('Sin fecha'), findsOneWidget);
    await tester.pumpWidget(pantalla(true));
    await tester.enterText(find.byType(TextField).first, '100');
    await tester.tap(find.text('Guardar tasación'));
    await tester.pumpAndSettle();
    expect(find.text('Inválido'), findsOneWidget);
  });

  testWidgets('búsqueda catastral muestra resultados y marcadores', (
    tester,
  ) async {
    const plugin = MethodChannel('io.jns.webview.win');
    const methods = MethodChannel('io.jns.webview.win/1');
    const events = MethodChannel('io.jns.webview.win/1/events');
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(plugin, (call) async {
      if (call.method == 'initialize') return {'textureId': 1};
      return null;
    });
    messenger.setMockMethodCallHandler(methods, (call) async => null);
    messenger.setMockMethodCallHandler(events, (call) async => null);
    addTearDown(() {
      messenger.setMockMethodCallHandler(plugin, null);
      messenger.setMockMethodCallHandler(methods, null);
      messenger.setMockMethodCallHandler(events, null);
    });
    final service = ComparablesApiService(
      client: MockClient((request) async {
        if (request.url.path.endsWith('catastral')) {
          expect(request.url.queryParameters['designacion'], '123456789012');
          return http.Response(
            jsonEncode({
              'hayMas': false,
              'items': [
                {
                  'id': 'inmueble',
                  'titulo': 'Resultado',
                  'designacionCatastral': '123456789012 : A-1',
                  'direccion': 'Calle',
                  'ciudad': 'Ciudad',
                  'provincia': 'Provincia',
                  'latitud': 18.5,
                  'longitud': -69.9,
                },
              ],
            }),
            200,
          );
        }
        return http.Response(
          '{"items":[],"promedio":null,"minimo":null,"maximo":null}',
          200,
        );
      }),
    );
    addTearDown(service.close);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: ComparablesTab(
              detail: detalle(),
              token: 'token',
              service: service,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      find.text('No se encontraron inmuebles con estos filtros.'),
      findsOneWidget,
    );
    await tester.enterText(
      find.widgetWithText(TextField, 'Designación posicional (12 dígitos)'),
      '123',
    );
    await tester.tap(find.text('Buscar').last);
    await tester.pumpAndSettle();
    expect(find.text('Introduce exactamente 12 dígitos.'), findsOneWidget);
    await tester.enterText(
      find.widgetWithText(TextField, 'Designación posicional (12 dígitos)'),
      '123456789012',
    );
    await tester.tap(find.text('Buscar').last);
    await tester.pumpAndSettle();
    expect(find.text('Resultado'), findsOneWidget);
    final map = tester.widget<ExpedienteLocationMap>(
      find.byType(ExpedienteLocationMap),
    );
    expect(map.points.single.titulo, contains('123456789012'));
  });
}
