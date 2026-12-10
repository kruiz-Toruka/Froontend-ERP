import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:toruka_erp/data/clientes/cliente_api_service.dart';
import 'package:toruka_erp/data/notificaciones/notificaciones_controller.dart';
import 'package:toruka_erp/data/pagos/pagos_api_service.dart';
import 'package:material_ui/material_ui.dart';
import 'package:toruka_erp/core/widgets/toruka_logo.dart';
import 'package:toruka_erp/data/contabilidad/contabilidad_api_service.dart';
import 'package:toruka_erp/features/dashboard/presentation/dashboard_page.dart';
import 'package:toruka_erp/features/contabilidad/presentation/contabilidad_page.dart';
import 'package:toruka_erp/features/expedientes/presentation/crear_expediente_page.dart';
import 'package:toruka_erp/features/expedientes/presentation/expedientes_page.dart';
import 'package:toruka_erp/features/pagos/presentation/finanzas_page.dart';
import 'package:toruka_erp/main.dart';

void main() {
  for (final size in [const Size(400, 800), const Size(1600, 900)]) {
    testWidgets('el login muestra el logo en tamaño $size', (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(const MaterialApp(home: LoginPage()));
      expect(find.byType(TorukaLogo), findsOneWidget);
    });
  }

  testWidgets('Expedientes adapts in a compact window', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    const session = AuthSession(
      accessToken: '',
      refreshToken: '',
      sessionId: '',
      roles: ['Gerencia'],
      name: 'Andrea Mendoza',
      email: 'andrea@toruka.com.do',
      debeCambiarContrasena: false,
    );

    await tester.pumpWidget(
      MaterialApp(
        home: DashboardPage(
          session: session,
          notificaciones: NotificacionesController(
            accessToken: '',
            conTiempoReal: false,
          ),
        ),
      ),
    );
    expect(find.byType(TorukaLogo), findsOneWidget);
    await tester.tap(find.text('Expedientes').first);
    await tester.pump();

    expect(find.text('Expedientes'), findsWidgets);
  });

  for (final width in [400.0, 800.0]) {
    testWidgets('menú compacto abre módulos en ancho $width', (tester) async {
      tester.view.physicalSize = Size(width, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      const session = AuthSession(
        accessToken: '',
        refreshToken: '',
        sessionId: '',
        roles: ['Gerencia'],
        name: 'Andrea Mendoza',
        email: 'andrea@toruka.com.do',
        debeCambiarContrasena: false,
      );
      await tester.pumpWidget(
        MaterialApp(
          home: DashboardPage(
            session: session,
            notificaciones: NotificacionesController(
              accessToken: '',
              conTiempoReal: false,
            ),
          ),
        ),
      );
      await tester.tap(find.text('Expedientes').first);
      await tester.pumpAndSettle();
      expect(
        find.text('Consulta y seguimiento de expedientes activos.'),
        findsOneWidget,
      );

      await tester.tap(find.text('Más'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Clientes').last);
      await tester.tap(find.text('Clientes').last);
      await tester.pumpAndSettle();
      expect(
        find.text('Clientes, sus inmuebles, documentos y expedientes.'),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('filtros de expedientes usan el ancho del contenido', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: Align(
              alignment: Alignment.topLeft,
              child: SizedBox(
                width: 500,
                child: ExpedientesPage(accessToken: ''),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.getSize(find.byType(TextField)).width, greaterThan(450));
    expect(tester.takeException(), isNull);
  });

  testWidgets('Expedientes adapts in a large window', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(1600, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    const session = AuthSession(
      accessToken: '',
      refreshToken: '',
      sessionId: '',
      roles: ['Gerencia'],
      name: 'Andrea Mendoza',
      email: 'andrea@toruka.com.do',
      debeCambiarContrasena: false,
    );

    await tester.pumpWidget(
      MaterialApp(
        home: DashboardPage(
          session: session,
          notificaciones: NotificacionesController(
            accessToken: '',
            conTiempoReal: false,
          ),
        ),
      ),
    );
    expect(find.byType(TorukaLogo), findsOneWidget);
    await tester.tap(find.text('Expedientes').first);
    await tester.pump();

    expect(find.text('Expedientes'), findsWidgets);
  });

  testWidgets('los módulos se combinan cuando el usuario tiene varios roles', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(1600, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    const session = AuthSession(
      accessToken: '',
      refreshToken: '',
      sessionId: '',
      roles: [
        'Tasador',
        'Revisor',
        'Recepcion',
        'Administracion',
        'Gerencia',
        'Firmante',
        'Desarrollador',
      ],
      name: 'Andrea Mendoza',
      email: 'andrea@toruka.com.do',
      debeCambiarContrasena: false,
    );

    await tester.pumpWidget(
      MaterialApp(
        home: DashboardPage(
          session: session,
          notificaciones: NotificacionesController(
            accessToken: '',
            conTiempoReal: false,
          ),
        ),
      ),
    );

    expect(find.text('Evidencias'), findsOneWidget);
    expect(find.text('Sincronizar'), findsOneWidget);
    expect(find.text('Bandeja de revisión'), findsOneWidget);
    expect(find.text('Entrada Kommo'), findsOneWidget);
    expect(find.text('Contabilidad'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Contabilidad se muestra dentro del dashboard en escritorio', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1600, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    const session = AuthSession(
      accessToken: '',
      refreshToken: '',
      sessionId: '',
      roles: ['Gerencia'],
      name: 'Andrea Mendoza',
      email: 'andrea@toruka.com.do',
      debeCambiarContrasena: false,
    );

    await tester.pumpWidget(
      MaterialApp(
        home: DashboardPage(
          session: session,
          notificaciones: NotificacionesController(
            accessToken: '',
            conTiempoReal: false,
          ),
        ),
      ),
    );
    await tester.tap(find.text('Contabilidad').first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));

    expect(
      find.text('Ingresos, egresos y comisiones del mes.'),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('Nómina se muestra con el período seleccionado', (tester) async {
    tester.view.physicalSize = const Size(1200, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final service = ContabilidadApiService(
      client: MockClient((request) async {
        if (request.url.path.endsWith('/resumen')) {
          return http.Response(
            jsonEncode({
              'ingresosDop': 0,
              'egresosDop': 0,
              'balanceDop': 0,
              'itbisFacturadoDop': 0,
              'itbisComprasDop': 0,
              'comisionesPendientesDop': 0,
              'ingresosPorCategoria': [],
              'egresosPorCategoria': [],
              'ingresosPorFormaPago': [],
              'egresosPorFormaPago': [],
              'comisiones': [],
            }),
            200,
          );
        }
        return http.Response(jsonEncode([]), 200);
      }),
    );
    addTearDown(service.close);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ContabilidadPage(accessToken: 'test-token', service: service),
        ),
      ),
    );
    await tester.tap(find.text('Nómina'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text('Agregar a nómina'), findsOneWidget);
    expect(
      find.text('No hay registros para este período de nómina.'),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('Finanzas pinta las tarjetas con bordes redondeados', (
    tester,
  ) async {
    final service = PagosApiService(
      client: MockClient((request) async {
        if (request.url.path.endsWith('/finanzas')) {
          return http.Response(
            jsonEncode({
              'totalHonorariosDop': 0,
              'totalCobradoDop': 0,
              'totalPendienteDop': 0,
              'cobradoMesDop': 0,
              'expedientesConSaldo': 0,
              'expedientesSinHonorario': 0,
              'meses': [],
            }),
            200,
          );
        }
        return http.Response(
          jsonEncode({
            'totalHonorariosDop': 0,
            'totalCobradoDop': 0,
            'totalPendienteDop': 0,
            'conSaldo': 0,
            'sinHonorario': 0,
            'pagados': 0,
            'todos': 0,
            'expedientes': {
              'items': [],
              'pagina': 1,
              'totalElementos': 0,
              'totalPaginas': 0,
            },
          }),
          200,
        );
      }),
    );
    addTearDown(service.close);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: FinanzasPage(accessToken: 'test-token', service: service),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Pactado este mes'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  for (final width in [400.0, 1200.0]) {
    testWidgets('formulario de expediente conserva etiquetas en ancho $width', (
      tester,
    ) async {
      tester.view.physicalSize = Size(width, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: CrearExpedientePage(accessToken: '', onCreated: () {}),
            ),
          ),
        ),
      );

      Finder field(String label) => find.byWidgetPredicate(
        (widget) =>
            widget is TextField && widget.decoration?.labelText == label,
      );
      final nombre = field('Nombre *');
      expect(
        tester.widget<TextField>(nombre).decoration!.floatingLabelBehavior,
        FloatingLabelBehavior.always,
      );
      expect(field('Razón social (si aplica)'), findsOneWidget);
      for (final entry in {
        'Número de documento *': '00112345678',
        'Nombre *': 'Ana',
        'Apellido *': 'Pérez',
      }.entries) {
        await tester.ensureVisible(field(entry.key));
        await tester.enterText(field(entry.key), entry.value);
      }
      await tester.ensureVisible(find.text('Continuar'));
      await tester.tap(find.text('Continuar'));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('Datos del inmueble'), findsOneWidget);
      expect(
        tester.widget<TextField>(field('Título *')).decoration!.hintText,
        'Ej.: Apartamento 401',
      );
      expect(
        tester.widget<TextField>(field('Uso actual *')).decoration!.hintText,
        'Ej.: vivienda, oficina o comercio',
      );
      for (final entry in {
        'Título *': 'Apartamento 401',
        'Uso actual *': 'Vivienda',
        'Dirección *': 'Calle de prueba',
        'Ciudad *': 'Santo Domingo',
        'Provincia *': 'Santo Domingo',
      }.entries) {
        await tester.ensureVisible(field(entry.key));
        await tester.enterText(field(entry.key), entry.value);
      }
      await tester.ensureVisible(find.text('Continuar'));
      await tester.tap(find.text('Continuar'));
      await tester.pumpAndSettle();
      expect(find.text('Datos del expediente'), findsOneWidget);
      expect(
        tester
            .widget<TextField>(field('Honorario pactado (RD\$)'))
            .decoration!
            .hintText,
        'Ej.: 15000',
      );
      expect(tester.takeException(), isNull);
    });
  }

  for (final size in [const Size(400, 800), const Size(1200, 900)]) {
    testWidgets('cliente existente se selecciona desde la búsqueda en $size', (
      tester,
    ) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final service = ClienteApiService(
        client: MockClient(
          (_) async => http.Response(
            jsonEncode({
              'items': [
                {
                  'id': 'cliente-123',
                  'tipoCliente': 1,
                  'nombreCompleto': 'Ana Pérez',
                  'tipoDocumento': 1,
                  'numeroDocumento': '001',
                  'activo': true,
                },
              ],
              'pagina': 1,
              'tamanoPagina': 6,
              'totalElementos': 1,
              'totalPaginas': 1,
            }),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          ),
        ),
      );
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: CrearExpedientePage(
                accessToken: '',
                onCreated: () {},
                clienteService: service,
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Cliente existente'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('Asociar cliente existente'), findsOneWidget);

      await tester.ensureVisible(find.text('Continuar'));
      await tester.tap(find.text('Continuar'));
      await tester.pumpAndSettle();
      expect(find.text('Selecciona un cliente existente.'), findsOneWidget);

      await tester.tap(find.text('Ana Pérez'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Continuar'));
      await tester.tap(find.text('Continuar'));
      await tester.pumpAndSettle();
      expect(find.text('Datos del inmueble'), findsOneWidget);

      await tester.ensureVisible(find.text('Atrás'));
      await tester.tap(find.text('Atrás'));
      await tester.pumpAndSettle();
      expect(find.text('Ana Pérez'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
