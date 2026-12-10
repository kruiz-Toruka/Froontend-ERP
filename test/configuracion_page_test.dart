import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:toruka_erp/data/configuracion/configuracion_api_service.dart';
import 'package:toruka_erp/features/configuracion/presentation/configuracion_page.dart';

void main() {
  testWidgets('edita un parámetro y solo envía el que cambió', (tester) async {
    final guardados = <String, String>{};
    final client = MockClient((request) async {
      if (request.method == 'PUT') {
        guardados[request.url.pathSegments.last] =
            (jsonDecode(request.body) as Map)['valor'] as String;
        return http.Response('{}', 200);
      }
      return http.Response(
        jsonEncode([
          {
            'clave': 'empresa.nombre',
            'grupo': 'Empresa',
            'etiqueta': 'Nombre comercial',
            'descripcion': 'Nombre en informes.',
            'tipo': 'texto',
            'valor': 'Toruka',
            'porDefecto': 'Toruka',
          },
          {
            'clave': 'visitas.maxFotosPorInmueble',
            'grupo': 'Visitas',
            'etiqueta': 'Fotos máximas',
            'descripcion': 'Límite.',
            'tipo': 'entero',
            'valor': '200',
            'porDefecto': '200',
          },
        ]),
        200,
        headers: {'content-type': 'application/json; charset=utf-8'},
      );
    });
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ConfiguracionPage(
            accessToken: 't',
            service: ConfiguracionApiService(client: client),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, '150');
    await tester.pump();
    await tester.tap(find.text('Guardar cambios'));
    await tester.pumpAndSettle();
    expect(guardados, {'visitas.maxFotosPorInmueble': '150'});
  });
}
