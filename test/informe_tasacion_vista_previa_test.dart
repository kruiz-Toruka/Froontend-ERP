import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:toruka_erp/domain/expedientes/expediente_detalle.dart';
import 'package:toruka_erp/domain/inmuebles/inmueble.dart';
import 'package:toruka_erp/features/expedientes/presentation/informe_tasacion_vista_previa.dart';
import 'package:toruka_erp/features/expedientes/presentation/expediente_vista_previa_tab.dart';

void main() {
  testWidgets('la revisión indica cómo habilitar la aprobación', (tester) async {
    var asignaciones = 0;
    var aprobaciones = 0;

    Widget panel(Map<String, dynamic> permisos) => MaterialApp(
      home: Scaffold(
        body: PanelRevisionExpediente(
          permisos: ExpedientePermisosDetalle.fromJson(permisos),
          busy: false,
          onCompletarComparables: () {},
          onAprobar: () => aprobaciones++,
          onDevolver: () {},
          onAsignarComparables: () => asignaciones++,
        ),
      ),
    );

    await tester.pumpWidget(panel({
      'puedeDevolverRevision': true,
      'puedeAsignarResponsableComparables': true,
    }));
    var aprobar = find.widgetWithText(FilledButton, 'Aprobar y enviar a Firma');
    expect(tester.widget<FilledButton>(aprobar).onPressed, isNull);
    await tester.tap(find.text('Asignar responsable de Comparables'));
    expect(asignaciones, 1);
    expect(find.textContaining('Cuando complete su tarea'), findsOneWidget);

    await tester.pumpWidget(panel({
      'puedeCompletarComparables': true,
      'puedeDevolverRevision': true,
      'puedeAsignarResponsableComparables': true,
    }));
    expect(find.text('Completar Comparables'), findsOneWidget);
    expect(tester.widget<FilledButton>(aprobar).onPressed, isNull);
    expect(find.text('Asignar responsable de Comparables'), findsNothing);

    await tester.pumpWidget(panel({
      'puedeAprobarRevision': true,
      'puedeDevolverRevision': true,
    }));
    aprobar = find.widgetWithText(FilledButton, 'Aprobar y enviar a Firma');
    expect(tester.widget<FilledButton>(aprobar).onPressed, isNotNull);
    await tester.tap(aprobar);
    expect(aprobaciones, 1);
  });

  testWidgets('muestra datos reales, instancias repetidas y valores pendientes',
      (tester) async {
    final expediente = ExpedienteDetalle.fromJson({
      'codigo': 'TOR-123',
      'tipoServicio': 1,
      'fechaRecepcionUtc': '2026-12-09T12:00:00Z',
      'valorTasacionDop': 1234567.89,
      'clienteDto': {
        'nombreCompleto': 'Cliente de prueba',
        'tipoDocumento': 1,
        'numeroDocumento': '001',
      },
    });
    final inmueble = InmuebleDetalle.fromJson({
      'id': 'i1',
      'titulo': 'Casa de prueba',
      'tipoInmueble': 1,
      'direccion': 'Calle principal',
      'ciudad': 'Santo Domingo',
      'provincia': 'Distrito Nacional',
      'usoActual': 'Residencial',
      'matricula': 'M-123',
      'creadoEnUtc': '2026-01-01T00:00:00Z',
      'datos': [
        {'nombre': 'Baño', 'grupo': 'Interiores', 'valor': '4 m²', 'validado': true},
        {'nombre': 'Baño', 'grupo': 'Interiores', 'valor': '6 m²', 'validado': false},
      ],
    });
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: InformeTasacionVistaPrevia(
              expediente: expediente,
              inmueble: inmueble,
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('INFORME DE TASACIÓN'), findsOneWidget);
    expect(find.text('Cliente de prueba'), findsOneWidget);
    expect(find.text('M-123'), findsOneWidget);
    expect(find.text('BAÑO'), findsNWidgets(2));
    expect(find.text('4 m²'), findsOneWidget);
    expect(find.text('6 m² · Pendiente de validar'), findsOneWidget);
    expect(find.text('RD\$ 1234567.89'), findsOneWidget);
    expect(find.textContaining('Sin firma digital'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
