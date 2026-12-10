import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:toruka_erp/data/visitas/visitas_api_service.dart';
import 'package:toruka_erp/features/visitas/presentation/evidencias_visita_page.dart';

Map<String, dynamic> _visita(String id, int estado, DateTime fecha) => {
  'id': id,
  'expedienteId': 'exp-$id',
  'expedienteCodigo': 'TOR-$id',
  'inmuebleTitulo': 'Inmueble $id',
  'inmuebleDireccion': 'Calle $id',
  'nombreTasador': 'Ana Pérez',
  'tipoVisita': 1,
  'estado': estado,
  'fechaProgramadaUtc': fecha.toUtc().toIso8601String(),
};

void main() {
  testWidgets('habilita la captura solo para visitas ya disponibles', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(900, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final ahora = DateTime.now();
    final service = VisitasApiService(
      client: MockClient((request) async {
        final estado = request.url.queryParameters['estado'];
        final items = estado == '1'
            ? [
                _visita('HOY', 1, ahora),
                _visita('FUTURA', 1, ahora.add(const Duration(days: 10))),
              ]
            : [_visita('CURSO', 2, ahora.subtract(const Duration(hours: 1)))];
        return http.Response.bytes(
          utf8.encode(
            jsonEncode({
              'items': items,
              'pagina': 1,
              'totalElementos': items.length,
              'totalPaginas': 1,
            }),
          ),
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
            child: EvidenciasVisitaPage(accessToken: 'token', service: service),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Listas para capturar · 2'), findsOneWidget);
    expect(find.text('Próximas · 1'), findsOneWidget);
    expect(find.text('Continuar captura'), findsOneWidget);
    expect(find.text('Capturar evidencias'), findsOneWidget);
    expect(find.textContaining('Disponible el'), findsOneWidget);
  });
}
