import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:toruka_erp/data/contabilidad/contabilidad_api_service.dart';
import 'package:toruka_erp/features/contabilidad/presentation/contabilidad_page.dart';

void main() {
  testWidgets(
    'confirma la generación de la quincena antes de crear registros',
    (tester) async {
      var generadas = 0;
      final service = ContabilidadApiService(
        client: MockClient((request) async {
          if (request.url.path.endsWith('/resumen')) {
            return http.Response('{}', 200);
          }
          if (request.url.path.endsWith('/nomina/generar')) {
            generadas++;
            expect((jsonDecode(request.body) as Map)['quincena'], 1);
          }
          return http.Response('[]', 200);
        }),
      );
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ContabilidadPage(accessToken: 'token', service: service),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Nómina'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Generar nómina'));
      await tester.tap(find.text('Generar nómina'));
      await tester.pumpAndSettle();
      expect(
        find.textContaining('Esta acción no realiza pagos.'),
        findsOneWidget,
      );
      await tester.tap(find.text('Cancelar'));
      await tester.pumpAndSettle();
      expect(generadas, 0);
      await tester.tap(find.text('Generar nómina'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Generar registros'));
      await tester.pumpAndSettle();
      expect(generadas, 1);
      await tester.pumpWidget(const SizedBox());
      service.close();
    },
  );

  testWidgets('confirma el registro de comisiones con beneficiario y monto', (
    tester,
  ) async {
    var pagos = 0;
    final service = ContabilidadApiService(
      client: MockClient((request) async {
        if (request.url.path.endsWith('/resumen')) {
          return http.Response('{}', 200);
        }
        if (request.url.path.endsWith('/beneficiarios')) {
          return http.Response('[]', 200);
        }
        if (request.url.path.endsWith('/comisiones/pagar')) {
          pagos++;
          expect((jsonDecode(request.body) as Map)['ids'], ['com-1']);
          return http.Response('{}', 200);
        }
        return http.Response(
          jsonEncode({
            'items': [
              {
                'id': 'com-1',
                'beneficiarioId': 'benef-1',
                'beneficiario': 'Ana',
                'fecha': '2026-01-01T00:00:00Z',
                'descripcion': 'Tasacion',
                'porcentaje': 25,
                'montoDop': 1000,
                'pagada': false,
              },
            ],
            'pagina': 1,
            'totalElementos': 1,
            'totalPaginas': 1,
          }),
          200,
        );
      }),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ContabilidadPage(accessToken: 'token', service: service),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Comisiones'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(Checkbox));
    await tester.pump();
    await tester.tap(find.text('Registrar pago de 1 seleccionada(s)'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Ana: 1 comisión(es)'), findsOneWidget);
    expect(
      find.textContaining('no realiza la transferencia bancaria'),
      findsOneWidget,
    );
    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();
    expect(pagos, 0);
    await tester.tap(find.text('Registrar pago de 1 seleccionada(s)'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Registrar pago'));
    await tester.pumpAndSettle();
    expect(pagos, 1);
    await tester.pumpWidget(const SizedBox());
    service.close();
  });

  testWidgets('explica el registro fiscal sin enviar declaraciones', (
    tester,
  ) async {
    var presentadas = 0;
    final service = ContabilidadApiService(
      client: MockClient((request) async {
        if (request.url.path.endsWith('/resumen')) {
          return http.Response('{}', 200);
        }
        if (request.url.path.endsWith('/presentar')) {
          presentadas++;
          return http.Response('{}', 200);
        }
        if (request.url.path.endsWith('/obligaciones-fiscales')) {
          return http.Response(
            jsonEncode([
              {
                'id': 'ir3',
                'codigo': 'IR3',
                'nombre': 'Presentar IR-3',
                'tipo': 2,
                'anio': 2026,
                'mes': 12,
                'fechaVencimiento': '2026-12-10T00:00:00Z',
                'completada': false,
              },
              {
                'id': 'itbis',
                'codigo': 'ITBIS',
                'nombre': 'ITBIS',
                'tipo': 1,
                'anio': 2026,
                'mes': 12,
                'fechaVencimiento': '2026-12-21T00:00:00Z',
                'completada': false,
              },
            ]),
            200,
          );
        }
        return http.Response('[]', 200);
      }),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ContabilidadPage(accessToken: 'token', service: service),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Nómina'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Obligaciones fiscales'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Marcar presentada'));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('no envía la declaración a la DGII'),
      findsOneWidget,
    );
    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();
    expect(presentadas, 0);
    await tester.tap(find.text('Registrar pago'));
    await tester.pumpAndSettle();
    expect(find.textContaining('no realiza el pago bancario'), findsOneWidget);
    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();
    await tester.pumpWidget(const SizedBox());
    service.close();
  });

  testWidgets('permite consultar las secciones en una pantalla estrecha', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final service = ContabilidadApiService(
      client: MockClient((request) async {
        if (request.url.path.endsWith('/resumen')) {
          return http.Response('{}', 200);
        }
        if (request.url.path.endsWith('/movimientos') ||
            request.url.path.endsWith('/comisiones')) {
          return http.Response(
            '{"items":[],"pagina":1,"totalElementos":0,"totalPaginas":0}',
            200,
          );
        }
        return http.Response('[]', 200);
      }),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ContabilidadPage(accessToken: 'token', service: service),
        ),
      ),
    );
    await tester.pumpAndSettle();
    for (final seccion in ['Movimientos', 'Comisiones', 'Nómina']) {
      await tester.tap(find.text(seccion));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: seccion);
    }
    await tester.ensureVisible(find.text('Generar nómina'));
    await tester.tap(find.text('Generar nómina'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();
    await tester.pumpWidget(const SizedBox());
    service.close();
  });
}
