import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:toruka_erp/core/widgets/aviso_cazador.dart';
import 'package:toruka_erp/data/notificaciones/notificaciones_api_service.dart';
import 'package:toruka_erp/data/notificaciones/notificaciones_controller.dart';
import 'package:toruka_erp/features/notificaciones/presentation/notificaciones_page.dart';

Notificacion _n(String id) => Notificacion(
  id: id,
  titulo: 'Nueva tasación asignada',
  mensaje: 'Se te asignó el expediente TOR-1.',
  tipo: 'asignacion',
  leida: false,
  creadaEnUtc: DateTime.now().toUtc(),
);

class _ServicioNotificacionesFalso extends NotificacionesApiService {
  final tokens = <String>[];

  @override
  Future<PaginaNotificaciones> listar(
    String token, {
    int pagina = 1,
    int tamanoPagina = 10,
    bool soloNoLeidas = false,
  }) async {
    tokens.add(token);
    return PaginaNotificaciones(
      items: const [],
      pagina: 1,
      totalPaginas: 0,
      totalElementos: 0,
      noLeidas: token == 'nuevo' ? 2 : 0,
    );
  }
}

void main() {
  test('renovar el token actualiza el contador con la nueva sesión', () async {
    final service = _ServicioNotificacionesFalso();
    final controller = NotificacionesController(
      accessToken: 'anterior',
      service: service,
      conTiempoReal: false,
    );
    await controller.iniciar();
    await controller.actualizarToken('nuevo');
    expect(service.tokens, ['anterior', 'nuevo']);
    expect(controller.noLeidas, 2);
    controller.dispose();
    service.close();
  });

  test('el controlador limita los avisos visibles y cuenta no leídas', () {
    final c = NotificacionesController(accessToken: 't', conTiempoReal: false);
    for (var i = 0; i < 5; i++) {
      c.recibir(_n('$i'));
    }
    expect(c.noLeidas, 5);
    expect(c.avisos.map((a) => a.id), ['2', '3', '4']);
    c.cerrarAviso(c.avisos.first);
    expect(c.avisos.length, 2);
    c.dispose();
  });

  test('tiempoRelativo describe la antigüedad', () {
    final ahora = DateTime(2026, 12, 8, 12);
    expect(tiempoRelativo(ahora.toUtc(), ahora), 'Ahora');
    expect(
      tiempoRelativo(ahora.subtract(const Duration(minutes: 5)).toUtc(), ahora),
      'Hace 5 min',
    );
    expect(
      tiempoRelativo(ahora.subtract(const Duration(hours: 3)).toUtc(), ahora),
      'Hace 3 h',
    );
  });

  testWidgets('el aviso muestra título, mensaje y se cierra solo', (
    tester,
  ) async {
    var cerrado = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: AvisoCazador(
              notificacion: _n('1'),
              duracion: const Duration(milliseconds: 200),
              onCerrar: () => cerrado = true,
            ),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Nueva tasación asignada'), findsOneWidget);
    expect(find.text('Se te asignó el expediente TOR-1.'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 400));
    expect(cerrado, isTrue);
  });
}
