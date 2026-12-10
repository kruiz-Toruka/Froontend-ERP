import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:toruka_erp/data/expedientes/documentos_api_service.dart';
import 'package:toruka_erp/features/expedientes/presentation/cliente_desde_cedula_panel.dart';

http.Response _json(Object body, int status) => http.Response(
  jsonEncode(body),
  status,
  headers: {'content-type': 'application/json; charset=utf-8'},
);

void main() {
  testWidgets('crea cliente desde cédula tras revisar los datos', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1000, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    Map<String, dynamic>? enviado;
    final service = DocumentosApiService(
      client: MockClient((request) async {
        final path = request.url.path;
        if (path.endsWith('/temporal')) {
          return _json({'documentoId': 'doc-1'}, 201);
        }
        if (path.endsWith('/procesar')) {
          return _json({
            'documentoId': 'doc-1',
            'estado': 'Transcrito',
            'sugerencias': [
              {
                'clave': 'nombre',
                'nombreVisible': 'Nombre',
                'valor': 'Ninosca',
                'tipoDato': 'texto',
                'confianza': 0.95,
                'validado': false,
              },
              {
                'clave': 'apellido',
                'nombreVisible': 'Apellido',
                'valor': 'Robles',
                'tipoDato': 'texto',
                'confianza': 0.95,
                'validado': false,
              },
              {
                'clave': 'numero_documento',
                'nombreVisible': 'Número de documento',
                'valor': '001-0243722-5',
                'tipoDato': 'texto',
                'confianza': 0.98,
                'validado': false,
              },
            ],
          }, 200);
        }
        enviado = jsonDecode(request.body) as Map<String, dynamic>;
        return _json({'documentoId': 'doc-1', 'clienteId': 'cli-1'}, 200);
      }),
    );

    ClienteDesdeCedula? listo;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: ClienteDesdeCedulaPanel(
              accessToken: 't',
              service: service,
              seleccionarArchivo: () async => ArchivoCedula(
                'cedula.jpg',
                Uint8List.fromList([0xff, 0xd8, 0xff, 0xe0, 0, 0]),
              ),
              onListo: (c) => listo = c,
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Seleccionar foto'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Leer cédula'));
    await tester.pumpAndSettle();
    expect(find.text('Ninosca'), findsOneWidget);

    await tester.tap(find.text('Confirmar y usar este cliente'));
    await tester.pumpAndSettle();
    expect(listo, isNull);
    expect(find.textContaining('Marca que revisaste'), findsOneWidget);

    await tester.tap(find.byType(Checkbox));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Confirmar y usar este cliente'));
    await tester.pumpAndSettle();

    expect(listo?.clienteId, 'cli-1');
    expect(listo?.nombreCompleto, 'Ninosca Robles');
    final datos = enviado!['datos'] as List;
    expect(datos.every((d) => d['validado'] == true), isTrue);
  });
}
