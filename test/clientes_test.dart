import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:toruka_erp/data/clientes/cliente_api_service.dart';
import 'package:toruka_erp/features/clientes/presentation/cliente_detalle_page.dart';
import 'package:toruka_erp/features/clientes/presentation/clientes_page.dart';

void main() {
  final service = ClienteApiService(
    client: MockClient((request) async {
      if (request.url.path.endsWith('/api/clientes')) {
        return http.Response(
          jsonEncode({
            'items': [
              {
                'id': 'c1',
                'tipoCliente': 1,
                'nombreCompleto': 'Ana Pérez',
                'tipoDocumento': 1,
                'numeroDocumento': '001',
                'activo': true,
                'cantidadInmuebles': 2,
                'cantidadDocumentos': 3,
                'creadoEnUtc': '2026-01-01T00:00:00Z',
              },
            ],
            'pagina': 1,
            'tamanoPagina': 12,
            'totalElementos': 1,
            'totalPaginas': 1,
          }),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      }
      return http.Response(
        jsonEncode({
          'id': 'c1',
          'tipoCliente': 1,
          'nombreCompleto': 'Ana Pérez',
          'tipoDocumento': 1,
          'numeroDocumento': '001',
          'activo': true,
          'creadoEnUtc': '2026-01-01T00:00:00',
          'inmuebles': [
            {
              'id': 'i1',
              'titulo': 'Casa Norte',
              'tipoInmueble': 1,
              'direccion': 'Calle 1',
              'ciudad': 'Santiago',
              'provincia': 'Santiago',
              'activo': true,
            },
          ],
          'documentos': [],
          'expedientes': [],
        }),
        200,
        headers: {'content-type': 'application/json; charset=utf-8'},
      );
    }),
  );

  Widget host(Widget child) => MaterialApp(
    home: Scaffold(body: SingleChildScrollView(child: child)),
  );

  testWidgets('lista clientes y abre el detalle al tocar', (tester) async {
    String? opened;
    await tester.pumpWidget(
      host(
        ClientesPage(
          accessToken: 't',
          service: service,
          onOpen: (id) => opened = id,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Ana Pérez'), findsOneWidget);
    expect(find.text('Buscar clientes'), findsOneWidget);
    expect(find.text('Tipo de cliente'), findsOneWidget);
    expect(find.text('Estado'), findsOneWidget);
    await tester.tap(find.text('Ver detalle'));
    expect(opened, 'c1');
  });

  testWidgets('envía documento y correo al buscar', (tester) async {
    final busquedas = <String>[];
    final searchService = ClienteApiService(
      client: MockClient((request) async {
        busquedas.add(request.url.queryParameters['busqueda'] ?? '');
        return http.Response(
          jsonEncode({
            'items': [],
            'pagina': 1,
            'tamanoPagina': 12,
            'totalElementos': 0,
            'totalPaginas': 0,
          }),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      }),
    );
    addTearDown(searchService.close);
    await tester.pumpWidget(
      host(
        ClientesPage(
          accessToken: 't',
          service: searchService,
          onOpen: (_) {},
        ),
      ),
    );
    await tester.pumpAndSettle();
    for (final query in ['001-1234567-8', 'ana@ejemplo.do']) {
      await tester.enterText(find.byType(TextField), query);
      await tester.tap(find.widgetWithText(FilledButton, 'Buscar'));
      await tester.pumpAndSettle();
    }
    expect(busquedas, ['', '001-1234567-8', 'ana@ejemplo.do']);
  });

  for (final width in [400.0, 1200.0]) {
    testWidgets('datos del cliente se organizan según ancho $width', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(Size(width, 900));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
        host(
          ClienteDetallePage(
            accessToken: 't',
            clienteId: 'c1',
            service: service,
            onBack: () {},
            onOpenExpediente: (_) {},
          ),
        ),
      );
      await tester.pumpAndSettle();
      final documento = tester.getTopLeft(find.text('DOCUMENTO'));
      final correo = tester.getTopLeft(find.text('CORREO'));
      if (width == 400) {
        expect(correo.dy, greaterThan(documento.dy));
      } else {
        expect(correo.dx, greaterThan(documento.dx));
      }
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('adapta los filtros al ancho disponible, no al de la ventana', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(1200, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      host(
        Align(
          alignment: Alignment.topLeft,
          child: SizedBox(
            width: 480,
            child: ClientesPage(
              accessToken: 't',
              service: service,
              onOpen: (_) {},
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final search = find.byType(TextField);
    final button = find.widgetWithText(FilledButton, 'Buscar');
    expect(tester.getSize(search).width, 480);
    expect(
      tester.getTopLeft(button).dy,
      greaterThan(tester.getBottomLeft(search).dy),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('detalle muestra secciones desplegables', (tester) async {
    await tester.binding.setSurfaceSize(const Size(1200, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      host(
        ClienteDetallePage(
          accessToken: 't',
          clienteId: 'c1',
          service: service,
          onBack: () {},
          onOpenExpediente: (_) {},
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('INMUEBLES'), findsOneWidget);
    expect(find.text('Casa Norte'), findsNothing);
    await tester.tap(find.text('INMUEBLES'));
    await tester.pumpAndSettle();
    expect(find.text('Casa Norte'), findsOneWidget);
  });
}
