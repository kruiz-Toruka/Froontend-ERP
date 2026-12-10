import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:toruka_erp/data/inmuebles/inmueble_api_service.dart';
import 'package:toruka_erp/features/inmuebles/presentation/inmueble_form_dialog.dart';
import 'package:toruka_erp/features/inmuebles/presentation/inmuebles_page.dart';

void main() {
  testWidgets('los filtros de inmuebles se identifican y adaptan al espacio', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final service = InmuebleApiService(
      client: MockClient((request) async {
        final data = request.url.path.endsWith('/provincias')
            ? <Object>[]
            : {
                'resumen': <String, Object>{},
                'inmuebles': {
                  'items': <Object>[],
                  'pagina': 1,
                  'totalElementos': 0,
                  'totalPaginas': 0,
                },
              };
        return http.Response(
          jsonEncode(data),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      }),
    );
    addTearDown(service.close);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: Align(
              alignment: Alignment.topLeft,
              child: SizedBox(
                width: 500,
                child: InmueblesPage(
                  accessToken: '',
                  puedeGestionar: true,
                  onOpen: (_) {},
                  service: service,
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.getSize(find.byType(TextField)).width, 500);
    expect(find.text('Buscar inmueble'), findsOneWidget);
    expect(find.text('Tipo de inmueble'), findsOneWidget);
    expect(find.text('Provincia'), findsOneWidget);
    expect(find.text('Estado'), findsOneWidget);
    expect(find.text('Filtrar por cliente'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  for (final width in [400.0, 1200.0]) {
    testWidgets('formulario identifica campos obligatorios en ancho $width', (
      tester,
    ) async {
      tester.view.physicalSize = Size(width, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      var requests = 0;
      final service = InmuebleApiService(
        client: MockClient((_) async {
          requests++;
          return http.Response('', 500);
        }),
      );
      addTearDown(service.close);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () => mostrarFormularioInmueble(
                  context,
                  accessToken: '',
                  service: service,
                ),
                child: const Text('Abrir'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Abrir'));
      await tester.pumpAndSettle();

      Finder field(String label) => find.byWidgetPredicate(
        (widget) => widget is TextField && widget.decoration?.labelText == label,
      );
      expect(find.text('Cliente propietario *'), findsOneWidget);
      for (final label in [
        'Título *',
        'Dirección *',
        'Ciudad *',
        'Provincia *',
        'Uso actual *',
      ]) {
        expect(field(label), findsOneWidget);
        expect(
          tester
              .widget<TextField>(field(label))
              .decoration!
              .floatingLabelBehavior,
          FloatingLabelBehavior.always,
        );
      }
      await tester.tap(find.text('Crear inmueble'));
      await tester.pumpAndSettle();
      expect(
        find.text('Selecciona el cliente dueño del inmueble.'),
        findsOneWidget,
      );
      expect(requests, 0);

      await tester.tap(find.byType(SwitchListTile));
      await tester.pumpAndSettle();
      expect(find.text('Cliente propietario *'), findsNothing);
      expect(field('Valor de referencia (DOP) *'), findsOneWidget);
      expect(field('Fecha de referencia (AAAA-MM-DD) *'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
