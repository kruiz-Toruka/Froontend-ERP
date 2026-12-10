import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:toruka_erp/data/visitas/grabadora_nota_voz.dart';
import 'package:toruka_erp/data/visitas/visita_capturas_api_service.dart';
import 'package:toruka_erp/features/visitas/presentation/captura_visita_panel.dart';

class _FakeGrabadora implements GrabadoraNotaVoz {
  bool permiso = true;
  @override
  Future<bool> iniciar() async => permiso;
  @override
  Future<NotaGrabada?> detener() async =>
      const NotaGrabada([82, 73, 70, 70], 'nota_voz.wav', 'audio/wav');
  @override
  Future<void> cancelar() async {}
  @override
  void dispose() {}
}

void main() {
  Map<String, dynamic> captura(String estado) => {
    'id': 'c1',
    'estado': 'Transcrito',
    'textoTranscrito': 'dos habitaciones',
    'datos': [
      {
        'id': 'd1',
        'nombre': 'Habitaciones',
        'tipoDato': 'Entero',
        'valor': '2',
        'estado': estado,
      },
    ],
  };

  Future<void> abrir(
    WidgetTester tester,
    MockClient client,
    _FakeGrabadora grabadora,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: CapturaVisitaPanel(
              visitaId: 'v1',
              token: 't',
              service: VisitaCapturasApiService(client: client),
              grabadora: grabadora,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('valida un dato pendiente y recarga la lista', (tester) async {
    var estado = 'Pendiente';
    final revisiones = <Map<String, dynamic>>[];
    final client = MockClient((request) async {
      if (request.method == 'POST' && request.url.path.endsWith('/revision')) {
        revisiones.add(jsonDecode(request.body) as Map<String, dynamic>);
        estado = 'Validado';
        return http.Response('{}', 200);
      }
      if (request.url.path.endsWith('/fotos')) {
        return http.Response('{"items":[]}', 200);
      }
      if (request.url.path.endsWith('/datos-inmueble')) {
        return http.Response('{"items":[]}', 200);
      }
      return http.Response(
        jsonEncode({
          'items': [captura(estado)],
        }),
        200,
        headers: {'content-type': 'application/json; charset=utf-8'},
      );
    });
    await abrir(tester, client, _FakeGrabadora());

    expect(find.textContaining('Habitaciones: 2'), findsOneWidget);
    await tester.tap(find.text('Validar'));
    await tester.pumpAndSettle();

    expect(revisiones.single['accion'], 1);
    expect(find.text('Validar'), findsNothing);
    expect(find.text('Validado'), findsOneWidget);
  });

  testWidgets('graba, envía la nota y muestra errores del servidor', (
    tester,
  ) async {
    var subidas = 0;
    final client = MockClient((request) async {
      if (request.method == 'POST' && request.url.path.endsWith('/voz')) {
        subidas++;
        expect(request.headers['content-type'], startsWith('multipart/'));
        return http.Response(
          '{"error":"La visita debe estar en curso para registrar fotos o notas de voz."}',
          409,
        );
      }
      return http.Response('{"items":[]}', 200);
    });
    await abrir(tester, client, _FakeGrabadora());

    await tester.tap(find.text('Grabar nota'));
    await tester.pump();
    expect(find.textContaining('Detener y enviar'), findsOneWidget);
    await tester.tap(find.textContaining('Detener y enviar'));
    await tester.pumpAndSettle();

    expect(subidas, 1);
    expect(find.textContaining('debe estar en curso'), findsOneWidget);
  });

  testWidgets('avisa si no hay permiso de micrófono', (tester) async {
    final client = MockClient((_) async => http.Response('{"items":[]}', 200));
    await abrir(tester, client, _FakeGrabadora()..permiso = false);

    await tester.tap(find.text('Grabar nota'));
    await tester.pumpAndSettle();

    expect(find.textContaining('micrófono'), findsOneWidget);
  });

  testWidgets('permite capturar manualmente datos repetidos del inmueble', (
    tester,
  ) async {
    Map<String, dynamic>? guardado;
    final client = MockClient((request) async {
      if (request.method == 'POST' &&
          request.url.path.endsWith('/datos-inmueble/manual')) {
        guardado = jsonDecode(request.body) as Map<String, dynamic>;
        return http.Response('{"items":[]}', 200);
      }
      return http.Response('{"items":[]}', 200);
    });
    await abrir(tester, client, _FakeGrabadora());

    await tester.ensureVisible(find.text('Agregar manualmente'));
    await tester.tap(find.text('Agregar manualmente'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).at(0), 'Baño');
    await tester.enterText(find.byType(TextField).at(1), '90');
    await tester.enterText(find.byType(TextField).at(2), 'm²');
    await tester.enterText(find.byType(TextField).at(3), '2');
    await tester.tap(find.text('Guardar'));
    await tester.pumpAndSettle();

    expect(guardado?['nombre'], 'Baño');
    expect(guardado?['valor'], '90');
    expect(guardado?['unidad'], 'm²');
    expect(guardado?['cantidad'], 2);
  });

  test('deduce el tipo de contenido por extensión', () {
    expect(tipoContenidoPorExtension('A.JPG'), 'image/jpeg');
    expect(tipoContenidoPorExtension('nota.m4a'), 'audio/mp4');
    expect(tipoContenidoPorExtension('virus.exe'), isNull);
  });
}
