import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:toruka_erp/data/visitas/visitas_api_service.dart';
import 'package:toruka_erp/domain/visitas/visita.dart';
import 'package:toruka_erp/features/visitas/presentation/agenda_visitas_page.dart';
import 'package:toruka_erp/features/visitas/presentation/detalle_visita_dialog.dart';

Map<String, dynamic> visita({String estado = '1'}) => {
  'id': 'visita-1',
  'expedienteId': 'exp-1',
  'expedienteCodigo': 'TOR-001',
  'inmuebleTitulo': 'Apartamento central',
  'inmuebleDireccion': 'Calle principal',
  'nombreTasador': 'Ana Pérez',
  'tipoVisita': 1,
  'estado': int.parse(estado),
  'fechaProgramadaUtc': '2030-12-10T14:00:00Z',
  'nombreContacto': 'Cliente',
  'telefonoContacto': '8090000000',
};

http.Response jsonResponse(Object body, [int status = 200]) =>
    http.Response.bytes(
      utf8.encode(jsonEncode(body)),
      status,
      headers: {'content-type': 'application/json; charset=utf-8'},
    );

void main() {
  for (final width in [400.0, 1200.0]) {
    testWidgets('detalle agrupa información de visita en ancho $width', (
      tester,
    ) async {
      tester.view.physicalSize = Size(width, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final service = VisitasApiService(
        client: MockClient((_) async => jsonResponse(visita())),
      );
      addTearDown(service.close);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: DetalleVisitaDialog(
              visitaId: 'visita-1',
              token: 'token',
              service: service,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Visita'), findsOneWidget);
      expect(find.text('Horario'), findsOneWidget);
      expect(find.text('Contacto y acceso'), findsOneWidget);
      expect(find.text('No registrado'), findsWidgets);
      final expediente = tester.getTopLeft(find.text('EXPEDIENTE'));
      final inmueble = tester.getTopLeft(find.text('INMUEBLE'));
      if (width == 400) {
        expect(inmueble.dy, greaterThan(expediente.dy));
      } else {
        expect(inmueble.dx, greaterThan(expediente.dx));
      }
      expect(tester.takeException(), isNull);
    });
  }

  test('envía filtros y cambios de fecha en UTC con autorización', () async {
    final requests = <http.Request>[];
    final service = VisitasApiService(
      client: MockClient((request) async {
        requests.add(request);
        if (request.method == 'GET') {
          return jsonResponse({
            'items': [],
            'pagina': 2,
            'totalElementos': 0,
            'totalPaginas': 0,
          });
        }
        return jsonResponse(visita());
      }),
    );
    addTearDown(service.close);
    final desde = DateTime(2030, 12, 1, 8);
    await service.listar(
      token: 'token',
      desde: desde,
      hasta: DateTime.utc(2030, 12, 31, 23, 59),
      estado: EstadoVisita.reprogramada,
      tasadorId: 'tas-1',
      pagina: 2,
    );
    final query = requests.single.url.queryParameters;
    expect(query['desdeUtc'], desde.toUtc().toIso8601String());
    expect(query['hastaUtc'], endsWith('Z'));
    expect(query['estado'], '4');
    expect(query['tasadorId'], 'tas-1');
    expect(query['pagina'], '2');
    expect(requests.single.headers['Authorization'], 'Bearer token');

    final fecha = DateTime(2031, 1, 2, 10).toUtc().toIso8601String();
    await service.actualizar('token', 'visita-1', {
      'fechaProgramadaUtc': fecha,
    });
    expect(jsonDecode(requests.last.body), {'fechaProgramadaUtc': fecha});
    expect(requests.last.method, 'PATCH');
  });

  testWidgets('lista, consulta y cancela solo con motivo', (tester) async {
    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    Map<String, dynamic>? patch;
    var status = '1';
    var detailReads = 0;
    final service = VisitasApiService(
      client: MockClient((request) async {
        if (request.method == 'PATCH') {
          patch = jsonDecode(request.body) as Map<String, dynamic>;
          status = '5';
          return jsonResponse(visita(estado: status));
        }
        if (request.url.path.endsWith('/visita-1')) {
          detailReads++;
          return jsonResponse(visita(estado: status));
        }
        return jsonResponse({
          'items': [visita(estado: status)],
          'pagina': 1,
          'totalElementos': 1,
          'totalPaginas': 1,
        });
      }),
    );
    addTearDown(service.close);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: AgendaVisitasPage(
              accessToken: 'token',
              puedeVerTodas: false,
              service: service,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('TOR-001'), findsOneWidget);
    expect(find.text('Tasador'), findsNothing);
    await tester.tap(find.textContaining('TOR-001'));
    await tester.pumpAndSettle();
    expect(detailReads, 1);
    await tester.ensureVisible(find.text('Cancelar visita'));
    await tester.tap(find.text('Cancelar visita'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Confirmar cancelación'));
    await tester.pumpAndSettle();
    expect(find.text('Indica el motivo de cancelación.'), findsOneWidget);
    expect(patch, isNull);
    await tester.enterText(
      find.byType(TextField).last,
      'Solicitada por cliente',
    );
    await tester.tap(find.text('Confirmar cancelación'));
    await tester.pumpAndSettle();
    expect(patch, {'estado': 5, 'motivoCancelacion': 'Solicitada por cliente'});
    await tester.tap(find.text('Cerrar'));
    await tester.pumpAndSettle();
    expect(find.text('Cancelada'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('edita contacto y reprograma enviando fecha UTC', (tester) async {
    tester.view.physicalSize = const Size(1200, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final patches = <Map<String, dynamic>>[];
    final service = VisitasApiService(
      client: MockClient((request) async {
        if (request.method == 'PATCH') {
          patches.add(jsonDecode(request.body) as Map<String, dynamic>);
        }
        return jsonResponse(visita());
      }),
    );
    addTearDown(service.close);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: DetalleVisitaDialog(
            visitaId: 'visita-1',
            token: 'token',
            service: service,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Editar contacto'));
    await tester.tap(find.text('Editar contacto'));
    await tester.pumpAndSettle();
    final acceso = tester.widget<TextField>(
      find.widgetWithText(TextField, 'Observaciones de acceso'),
    );
    expect(
      acceso.decoration!.floatingLabelBehavior,
      FloatingLabelBehavior.always,
    );
    expect(acceso.decoration!.hintText, 'Ej.: avisar en recepción');
    await tester.enterText(
      find.widgetWithText(TextField, 'Nombre del contacto'),
      'Nuevo contacto',
    );
    await tester.tap(find.text('Guardar'));
    await tester.pumpAndSettle();
    expect(patches.single, {'nombreContacto': 'Nuevo contacto'});

    await tester.ensureVisible(find.text('Reprogramar'));
    await tester.tap(find.text('Reprogramar'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK').last);
    await tester.pumpAndSettle();
    expect(patches.last.keys, ['fechaProgramadaUtc']);
    expect(patches.last['fechaProgramadaUtc'], endsWith('Z'));
    expect(tester.takeException(), isNull);
  });

  testWidgets('la fecha seleccionada conserva su etiqueta en el filtro', (
    tester,
  ) async {
    final queries = <Map<String, String>>[];
    final service = VisitasApiService(
      client: MockClient((request) async {
        queries.add(request.url.queryParameters);
        return jsonResponse({
          'items': [],
          'pagina': 1,
          'totalElementos': 0,
          'totalPaginas': 0,
        });
      }),
    );
    addTearDown(service.close);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: AgendaVisitasPage(
              accessToken: 'token',
              puedeVerTodas: false,
              service: service,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Desde'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK').last);
    await tester.pumpAndSettle();
    expect(find.textContaining('Desde: '), findsOneWidget);
    expect(queries.last['desdeUtc'], isNotNull);
    expect(tester.takeException(), isNull);
  });

  testWidgets('filtra por estado, pagina y limpia el filtro', (tester) async {
    tester.view.physicalSize = const Size(1200, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final queries = <Map<String, String>>[];
    final service = VisitasApiService(
      client: MockClient((request) async {
        queries.add(request.url.queryParameters);
        final pagina = int.parse(request.url.queryParameters['pagina']!);
        return jsonResponse({
          'items': [visita()],
          'pagina': pagina,
          'totalElementos': 11,
          'totalPaginas': 2,
        });
      }),
    );
    addTearDown(service.close);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: AgendaVisitasPage(
              accessToken: 'token',
              puedeVerTodas: false,
              service: service,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byType(DropdownButtonFormField<EstadoVisita?>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Reprogramada').last);
    await tester.pumpAndSettle();
    expect(queries.last['estado'], '4');
    await tester.tap(find.byTooltip('Página siguiente'));
    await tester.pumpAndSettle();
    expect(queries.last['pagina'], '2');
    expect(queries.last['estado'], '4');
    await tester.tap(find.text('Limpiar'));
    await tester.pumpAndSettle();
    expect(queries.last.containsKey('estado'), false);
    expect(queries.last['pagina'], '1');
  });

  test('muestra el mensaje de error del backend', () async {
    final service = VisitasApiService(
      client: MockClient(
        (_) async => jsonResponse({
          'message': 'La fecha programada debe ser futura.',
        }, 400),
      ),
    );
    addTearDown(service.close);
    await expectLater(
      service.actualizar('token', 'v', {
        'fechaProgramadaUtc': '2020-01-01T00:00:00Z',
      }),
      throwsA(
        isA<VisitasApiException>().having(
          (e) => e.message,
          'message',
          'La fecha programada debe ser futura.',
        ),
      ),
    );
  });
}
