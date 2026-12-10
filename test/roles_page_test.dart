import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:toruka_erp/data/usuario/usuario_api_service.dart';
import 'package:toruka_erp/features/dashboard/presentation/destinos_dashboard.dart';
import 'package:toruka_erp/features/roles/presentation/roles_page.dart';

void main() {
  test('Roles y permisos solo está disponible para Gerencia y Desarrollador', () {
    bool ve(String rol) => destinosParaRoles(
      (x) => x == rol,
    ).any((d) => d.routeId == 'roles');
    expect(ve('Gerencia'), isTrue);
    expect(ve('Desarrollador'), isTrue);
    expect(ve('Tasador'), isFalse);
    expect(ve('Administracion'), isFalse);
  });

  testWidgets('cuenta usuarios activos por rol', (tester) async {
    tester.view.physicalSize = const Size(1600, 2000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final client = MockClient((_) async => http.Response(
      jsonEncode([
        {'id': '1', 'nombre': 'A', 'apellido': 'B', 'activo': true, 'roles': ['Tasador']},
        {'id': '2', 'nombre': 'C', 'apellido': 'D', 'activo': true, 'roles': ['Tasador', 'Revisor']},
        {'id': '3', 'nombre': 'E', 'apellido': 'F', 'activo': false, 'roles': ['Tasador']},
      ]),
      200,
      headers: {'content-type': 'application/json; charset=utf-8'},
    ));
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: RolesPage(
            accessToken: 't',
            service: UsuarioApiService(client: client),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('2 usuarios activos'), findsOneWidget);
    expect(find.textContaining('1 usuarios activos'), findsOneWidget);
  });
}
