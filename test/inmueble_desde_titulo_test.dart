import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:toruka_erp/data/expedientes/documentos_api_service.dart';
import 'package:toruka_erp/domain/expedientes/documento_expediente.dart';
import 'package:toruka_erp/features/expedientes/presentation/cliente_desde_cedula_panel.dart';
import 'package:toruka_erp/features/expedientes/presentation/inmueble_desde_titulo_panel.dart';

http.Response jsonResponse(Object body, int status) => http.Response(
  jsonEncode(body),
  status,
  headers: {'content-type': 'application/json; charset=utf-8'},
);

void main() {
  testWidgets('revisa el título y selecciona un inmueble del resultado', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1000, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    Map<String, dynamic>? enviado;
    var subidas = 0;
    final service = DocumentosApiService(
      client: MockClient((request) async {
        expect(request.headers['Authorization'], 'Bearer token');
        if (request.url.path.endsWith('/temporal')) {
          final multipart = latin1.decode(request.bodyBytes);
          expect(multipart, contains('name="tipoDocumento"'));
          expect(multipart, contains('\r\n\r\n4\r\n'));
          subidas++;
          return jsonResponse({'documentoId': 'doc-$subidas'}, 201);
        }
        if (request.url.path.endsWith('/procesar')) {
          return jsonResponse({
            'documentoId': 'doc-$subidas',
            'estado': 'Transcrito',
            'sugerencias': [
              {
                'clave': 'matricula',
                'nombreVisible': 'Matrícula',
                'valor': '123',
                'tipoDato': 'texto',
                'confianza': 0.9,
                'validado': false,
              },
            ],
          }, 200);
        }
        enviado = jsonDecode(request.body) as Map<String, dynamic>;
        return jsonResponse({
          'resultadoInmueble': {
            'clienteId': 'cli-1',
            'requiereSeleccionCliente': false,
            'inmuebles': [
              {
                'inmuebleId': 'inm-1',
                'titulo': 'Apartamento A',
                'tipoInmueble': 'Apartamento',
                'inmuebleCreado': false,
                'inmuebleExiste': true,
                'matricula': '456',
                'areaUnidadFuncional': 93.24,
              },
              {
                'inmuebleId': 'inm-2',
                'titulo': 'Parqueo',
                'tipoInmueble': 'Parqueo',
                'inmuebleCreado': true,
                'inmuebleExiste': false,
              },
            ],
          },
        }, 200);
      }),
    );
    addTearDown(service.close);
    final inmuebles = <InmuebleExtraido>[];
    InmuebleExtraido? seleccionado;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) => SingleChildScrollView(
              child: InmuebleDesdeTituloPanel(
                accessToken: 'token',
                clienteId: 'cli-1',
                clienteNombre: 'Ana',
                service: service,
                seleccionarArchivo: () async => ArchivoCedula(
                  'titulo.jpg',
                  Uint8List.fromList([0xff, 0xd8, 0xff, 0xe0]),
                ),
                inmuebles: inmuebles,
                inmuebleSeleccionadoId: seleccionado?.id,
                onInmuebles: (items) => setState(() => inmuebles.addAll(items)),
                onSeleccionar: (item) => setState(() => seleccionado = item),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Seleccionar título'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Leer título'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '456');
    await tester.tap(find.text('Confirmar título'));
    await tester.pumpAndSettle();
    expect(enviado, isNull);
    expect(find.textContaining('Revisa los datos y confirma'), findsOneWidget);
    await tester.tap(find.byType(Checkbox).first);
    await tester.tap(find.byType(Checkbox).last);
    await tester.tap(find.text('Confirmar título'));
    await tester.pumpAndSettle();
    expect(enviado!['clienteId'], 'cli-1');
    final dato = (enviado!['datos'] as List).single as Map<String, dynamic>;
    expect(dato['valor'], '456');
    expect(dato['confianza'], 0.9);
    expect(dato['validado'], true);
    expect(find.textContaining('93.24 m²'), findsOneWidget);
    await tester.tap(find.textContaining('Parqueo · Creado'));
    await tester.pumpAndSettle();
    expect(seleccionado?.id, 'inm-2');
    expect(find.textContaining('Seleccionado'), findsOneWidget);

    await tester.tap(find.text('Seleccionar título'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Leer título'));
    await tester.pumpAndSettle();
    expect(subidas, 2);
    expect(find.text('123'), findsOneWidget);
    expect(enviado!['clienteId'], 'cli-1');
  });

  testWidgets('sin cliente existente conserva la creación manual', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: InmuebleDesdeTituloPanel(
              accessToken: 'token',
              clienteId: null,
              clienteNombre: null,
              inmuebles: const [],
              inmuebleSeleccionadoId: null,
              onInmuebles: (_) {},
              onSeleccionar: (_) {},
            ),
          ),
        ),
      ),
    );
    expect(find.textContaining('vuelve al paso anterior'), findsOneWidget);
    expect(find.text('Seleccionar título'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  test(
    'el conflicto de propietario se informa sin inventar un cliente',
    () async {
      final service = DocumentosApiService(
        client: MockClient(
          (_) async => jsonResponse({
            'error': 'PROPIETARIO_REQUIERE_CLIENTE',
            'message': 'Selecciona al propietario.',
          }, 409),
        ),
      );
      addTearDown(service.close);
      await expectLater(
        service.confirmarTituloTemporal(
          token: 'token',
          documentoId: 'doc-1',
          clienteId: 'cli-1',
          datos: [],
        ),
        throwsA(
          isA<DocumentoApiException>().having(
            (e) => e.message,
            'message',
            'Selecciona al propietario.',
          ),
        ),
      );
    },
  );
}
