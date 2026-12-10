import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:toruka_erp/data/auditoria/auditoria_api_service.dart';
import 'package:toruka_erp/features/auditoria/presentation/auditoria_page.dart';

void main() {
  testWidgets('muestra el registro y su antes/después al expandirlo', (
    tester,
  ) async {
    final client = MockClient((request) async {
      if (request.url.path.endsWith('/entidades')) {
        return http.Response(jsonEncode(['Expediente']), 200);
      }
      return http.Response(
        jsonEncode({
          'items': [
            {
              'id': '1',
              'fechaUtc': '2026-12-09T15:00:00Z',
              'usuario': 'Ana Pérez',
              'accion': 'Modificar',
              'entidad': 'Expediente',
              'entidadId': 'abc',
              'resumen': 'EXP-001',
              'cambios': '{"Estado":{"antes":"Abierto","despues":"Cerrado"}}',
              'ip': '127.0.0.1',
            },
          ],
          'pagina': 1,
          'totalElementos': 1,
          'totalPaginas': 1,
        }),
        200,
        headers: {'content-type': 'application/json; charset=utf-8'},
      );
    });
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: AuditoriaPage(
            accessToken: 't',
            service: AuditoriaApiService(client: client),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('Ana Pérez'), findsOneWidget);
    await tester.tap(find.text('Expediente · EXP-001'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Abierto'), findsOneWidget);
    expect(find.textContaining('Cerrado'), findsOneWidget);
  });
}


