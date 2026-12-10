import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:toruka_erp/core/theme/app_theme.dart';
import 'package:toruka_erp/data/expedientes/documentos_api_service.dart';
import 'package:toruka_erp/data/expedientes/ia_actividad_api_service.dart';
import 'package:toruka_erp/domain/enums.dart';
import 'package:toruka_erp/domain/expedientes/documento_expediente.dart';
import 'package:toruka_erp/features/expedientes/presentation/documentos/datos_extraidos_dialog.dart';
import 'package:toruka_erp/features/expedientes/presentation/documentos/documentos_tab.dart';
import 'package:toruka_erp/features/expedientes/presentation/documentos/subir_documento_dialog.dart';
import 'package:toruka_erp/features/revision/presentation/documentos_ia_page.dart';

Map<String, dynamic> datosJson() => {
  'documentoId': 'doc-1',
  'estado': 'Transcrito',
  'textoExtraido': 'Texto',
  'sugerencias': [
    {
      'clave': 'nombre',
      'nombreVisible': 'Nombre',
      'valor': 'Original',
      'tipoDato': 'texto',
      'confianza': .9,
      'validado': false,
    },
  ],
};

class _FilePickerPrueba extends FilePicker {
  @override
  Future<FilePickerResult?> pickFiles({
    String? dialogTitle,
    String? initialDirectory,
    FileType type = FileType.any,
    List<String>? allowedExtensions,
    Function(FilePickerStatus)? onFileLoading,
    bool allowCompression = false,
    int compressionQuality = 0,
    bool allowMultiple = false,
    bool withData = false,
    bool withReadStream = false,
    bool lockParentWindow = false,
    bool readSequential = false,
  }) async {
    final file = File('assets/images/toruka_logo.png').absolute;
    return FilePickerResult([
      PlatformFile(
        name: 'logo.png',
        path: file.path,
        size: await file.length(),
      ),
    ]);
  }
}

void main() {
  test('valida formatos y tamaño exacto de 20 MB', () {
    final pdf = Uint8List(maximoDocumentoBytes)
      ..setRange(0, 5, ascii.encode('%PDF-'));
    expect(validarArchivoDocumento('archivo.PDF', pdf), 'application/pdf');
    expect(
      validarArchivoDocumento('foto.jpeg', Uint8List.fromList([255, 216, 255])),
      'image/jpeg',
    );
    expect(
      validarArchivoDocumento(
        'foto.png',
        Uint8List.fromList([137, 80, 78, 71, 13, 10, 26, 10]),
      ),
      'image/png',
    );
    expect(
      validarArchivoDocumento(
        'foto.tif',
        Uint8List.fromList([0x49, 0x49, 0x2a, 0]),
      ),
      'image/tiff',
    );
    expect(
      validarArchivoDocumento(
        'foto.tiff',
        Uint8List.fromList([0x4d, 0x4d, 0, 0x2a]),
      ),
      'image/tiff',
    );
    expect(
      () => validarArchivoDocumento('a.pdf', Uint8List(0)),
      throwsFormatException,
    );
    expect(
      () =>
          validarArchivoDocumento('a.pdf', Uint8List(maximoDocumentoBytes + 1)),
      throwsFormatException,
    );
    expect(
      () =>
          validarArchivoDocumento('a.pdf', Uint8List.fromList([255, 216, 255])),
      throwsFormatException,
    );
    expect(
      () => validarArchivoDocumento(
        'a.webp',
        Uint8List.fromList(ascii.encode('%PDF-')),
      ),
      throwsFormatException,
    );
  });

  test(
    'envía multipart y procesa, consulta y confirma usando el identificador',
    () async {
      final llamadas = <String>[];
      final service = DocumentosApiService(
        client: MockClient((request) async {
          llamadas.add('${request.method} ${request.url.path}');
          expect(request.headers['authorization'], 'Bearer jwt');
          if (request.method == 'POST' &&
              request.url.path.endsWith('/documentos')) {
            expect(
              request.headers['content-type'],
              startsWith('multipart/form-data; boundary='),
            );
            final body = latin1.decode(request.bodyBytes);
            expect(body, contains('name="archivo"; filename="titulo.pdf"'));
            expect(body, contains('content-type: application/pdf'));
            expect(body, contains('name="tipoDocumento"\r\n\r\n4'));
            expect(body, contains('name="ladoDocumento"\r\n\r\n3'));
            expect(body, contains('name="fechaVencimiento"\r\n\r\n2027-01-03'));
            expect(body, contains('name="requiereRevision"\r\n\r\ntrue'));
            return http.Response(
              jsonEncode({
                'id': 'doc-1',
                'nombreArchivo': 'titulo.pdf',
                'tipoDocumento': 4,
                'estado': 1,
                'tamanoBytes': 5,
                'ladoDocumento': 3,
              }),
              201,
            );
          }
          if (request.method == 'POST') return http.Response('{}', 200);
          if (request.method == 'PATCH') {
            final body = jsonDecode(request.body) as Map<String, dynamic>;
            expect((body['datos'] as List).single['valor'], 'Corregido');
            return http.Response(jsonEncode(datosJson()), 200);
          }
          return http.Response(jsonEncode(datosJson()), 200);
        }),
      );
      final doc = await service.subir(
        token: 'jwt',
        expedienteId: 'exp-1',
        tipo: TipoDocumento.titulo,
        nombre: 'titulo.pdf',
        tipoContenido: 'application/pdf',
        bytes: Uint8List.fromList(ascii.encode('%PDF-')),
        lado: LadoDocumento.documentoCompleto,
        vencimiento: DateTime(2027, 1, 3),
        requiereRevision: true,
        descripcion: 'Nota',
      );
      await service.procesar('jwt', 'exp-1', doc.id);
      final datos = await service.obtenerDatos('jwt', 'exp-1', doc.id);
      expect(datos.sugerencias.single.nombre, 'Nombre');
      await service.confirmar('jwt', 'exp-1', doc.id, [
        {'clave': 'nombre', 'valor': 'Corregido', 'validado': true},
      ]);
      expect(llamadas, [
        'POST /api/expedientes/exp-1/documentos',
        'POST /api/expedientes/exp-1/documentos/doc-1/procesar',
        'GET /api/expedientes/exp-1/documentos/doc-1/datos-extraidos',
        'PATCH /api/expedientes/exp-1/documentos/doc-1/datos-extraidos',
      ]);
      service.close();
    },
  );

  test(
    'procesamiento fallido muestra el error sin reenviar la carga',
    () async {
      var llamadas = 0;
      final service = DocumentosApiService(
        client: MockClient((_) async {
          llamadas++;
          return http.Response('{"error":"OCR no disponible"}', 500);
        }),
      );
      await expectLater(
        service.procesar('jwt', 'exp-1', 'doc-1'),
        throwsA(
          isA<DocumentoApiException>().having(
            (e) => e.message,
            'mensaje',
            'OCR no disponible',
          ),
        ),
      );
      expect(llamadas, 1);
      service.close();
    },
  );

  testWidgets('exige revisión explícita y envía la corrección confirmada', (
    tester,
  ) async {
    Map<String, dynamic>? enviado;
    final service = DocumentosApiService(
      client: MockClient((request) async {
        enviado = jsonDecode(request.body) as Map<String, dynamic>;
        return http.Response(jsonEncode(datosJson()), 200);
      }),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => showDialog<bool>(
                context: context,
                builder: (_) => DatosExtraidosDialog(
                  datos: DatosExtraidos.fromJson(datosJson()),
                  nombreArchivo: 'titulo.pdf',
                  onAbrirOriginal: () {},
                  service: service,
                  token: 'jwt',
                  expedienteId: 'exp-1',
                  puedeConfirmar: true,
                ),
              ),
              child: const Text('Abrir revisión'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Abrir revisión'));
    await tester.pumpAndSettle();
    expect(find.text('titulo.pdf'), findsOneWidget);
    expect(find.text('0 de 1 datos revisados'), findsOneWidget);
    await tester.tap(find.text('Validar datos'));
    await tester.pumpAndSettle();
    expect(
      find.text('Revisa y marca cada dato antes de confirmar.'),
      findsOneWidget,
    );
    expect(enviado, isNull);
    await tester.tap(find.byType(CheckboxListTile));
    await tester.enterText(find.byType(TextField), 'Corregido');
    await tester.pump();
    expect(
      tester.widget<CheckboxListTile>(find.byType(CheckboxListTile)).value,
      false,
    );
    await tester.tap(find.byType(CheckboxListTile));
    await tester.tap(find.text('Validar datos'));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('puede actualizar los datos del cliente'),
      findsOneWidget,
    );
    await tester.tap(find.text('Confirmar'));
    await tester.pumpAndSettle();
    final dato = (enviado!['datos'] as List).single as Map<String, dynamic>;
    expect(dato['clave'], 'nombre');
    expect(dato['valor'], 'Corregido');
    expect(dato['validado'], true);
    service.close();
  });

  testWidgets('revisión muestra archivo, progreso y abre el original', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    var abierto = false;
    final json = datosJson();
    json['estado'] = 'Validado';
    final sugerencias = json['sugerencias'] as List;
    (sugerencias.first as Map<String, dynamic>)['validado'] = true;
    sugerencias.add({
      'clave': 'apellido',
      'nombreVisible': 'Apellido',
      'valor': 'Ejemplo',
      'tipoDato': 'texto',
      'validado': true,
    });
    final service = DocumentosApiService(
      client: MockClient((_) async => http.Response('{}', 200)),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: DatosExtraidosDialog(
            datos: DatosExtraidos.fromJson(json),
            nombreArchivo: 'titulo.pdf',
            onAbrirOriginal: () => abierto = true,
            service: service,
            token: 'jwt',
            expedienteId: 'exp-1',
            puedeConfirmar: true,
          ),
        ),
      ),
    );
    expect(find.text('titulo.pdf'), findsOneWidget);
    expect(find.text('2 de 2 datos revisados'), findsOneWidget);
    expect(find.text('Validar de nuevo'), findsOneWidget);
    expect(
      tester.getTopLeft(find.byType(TextField).first).dy,
      tester.getTopLeft(find.byType(TextField).last).dy,
    );
    await tester.tap(find.text('Abrir documento original'));
    expect(abierto, isTrue);
    await tester.enterText(find.byType(TextField).first, 'Corregido');
    await tester.pump();
    expect(find.text('1 de 2 datos revisados'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    service.close();
  });

  testWidgets('actividad abre documentos y voz por rutas independientes', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    String? documento;
    String? voz;
    final service = IaActividadApiService(
      client: MockClient((request) async {
        if (request.url.path.endsWith('/resumen')) {
          return http.Response('{}', 200);
        }
        final items = request.url.path.endsWith('/extracciones')
            ? [
                {
                  'expedienteId': 'exp-doc',
                  'codigoExpediente': 'EXP-DOC',
                  'tipoDocumento': 4,
                  'nombreArchivo': 'titulo.pdf',
                  'estado': 3,
                },
              ]
            : [
                {
                  'expedienteId': 'exp-voz',
                  'codigoExpediente': 'EXP-VOZ',
                  'estado': 3,
                  'fechaCapturaUtc': '2026-01-01T00:00:00Z',
                },
              ];
        return http.Response(
          jsonEncode({'items': items, 'totalElementos': 1, 'totalPaginas': 1}),
          200,
        );
      }),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: DocumentosIaPage(
              accessToken: 'jwt',
              service: service,
              onOpen: (id) => voz = id,
              onOpenDocumento: (id) => documento = id,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('titulo.pdf'));
    expect(documento, 'exp-doc');
    expect(voz, isNull);
    await tester.tap(find.text('EXP-VOZ'));
    expect(voz, 'exp-voz');
    await tester.pumpWidget(const SizedBox());
    service.close();
  });

  testWidgets('revisión se adapta a móvil con texto ampliado', (tester) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final json = datosJson();
    (json['sugerencias'] as List).add({
      'clave': 'apellido',
      'nombreVisible': 'Apellido',
      'valor': 'Ejemplo',
      'tipoDato': 'texto',
      'validado': false,
    });
    final service = DocumentosApiService(
      client: MockClient((_) async => http.Response('{}', 200)),
    );
    await tester.pumpWidget(
      MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: const TextScaler.linear(1.3)),
          child: child!,
        ),
        home: Scaffold(
          body: DatosExtraidosDialog(
            datos: DatosExtraidos.fromJson(json),
            nombreArchivo: 'titulo.pdf',
            onAbrirOriginal: () {},
            service: service,
            token: 'jwt',
            expedienteId: 'exp-1',
            puedeConfirmar: true,
          ),
        ),
      ),
    );
    expect(tester.takeException(), isNull);
    expect(
      tester.getTopLeft(find.byType(TextField).last).dy,
      greaterThan(tester.getTopLeft(find.byType(TextField).first).dy),
    );
    await tester.pumpWidget(const SizedBox());
    service.close();
  });

  testWidgets('muestra una referencia para cada tipo en móvil oscuro', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    TC.dark = true;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
      TC.dark = false;
    });
    final service = DocumentosApiService(
      client: MockClient((_) async => http.Response('', 500)),
    );
    await tester.pumpWidget(
      MaterialApp(
        theme: buildDarkTheme(),
        home: Scaffold(
          body: SubirDocumentoDialog(
            service: service,
            token: 'jwt',
            expedienteId: 'exp-1',
          ),
        ),
      ),
    );
    for (final tipo in TipoDocumento.values) {
      await tester.tap(find.byType(DropdownButtonFormField<TipoDocumento>));
      await tester.pumpAndSettle();
      await tester.tap(find.text(tipo.label).last);
      await tester.pumpAndSettle();
      final titulo = tipo == TipoDocumento.titulo
          ? 'TÍTULO DE PROPIEDAD'
          : tipo.label.toUpperCase();
      expect(find.text(titulo), findsWidgets);
      expect(find.text('REFERENCIA VISUAL · SIN DATOS REALES'), findsOneWidget);
    }
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    service.close();
  });

  testWidgets('tras subir procesa y consulta los datos automáticamente', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    FilePicker.platform = _FilePickerPrueba();
    final llamadas = <String>[];
    var falloOcr = false;
    final doc = {
      'id': 'doc-1',
      'nombreArchivo': 'logo.png',
      'tipoDocumento': 1,
      'estado': 1,
      'tamanoBytes': 100,
    };
    final service = DocumentosApiService(
      client: MockClient((request) async {
        llamadas.add('${request.method} ${request.url.path}');
        if (request.method == 'POST' &&
            request.url.path.endsWith('/documentos')) {
          return http.Response(jsonEncode(doc), 201);
        }
        if (request.method == 'POST') {
          return falloOcr
              ? http.Response('{"error":"OCR no disponible"}', 500)
              : http.Response('{}', 200);
        }
        if (request.url.path.endsWith('/datos-extraidos')) {
          return http.Response(jsonEncode(datosJson()), 200);
        }
        return http.Response(jsonEncode([doc]), 200);
      }),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: DocumentosTab(
              service: service,
              expedienteId: 'exp-1',
              token: 'jwt',
              puedeSubir: true,
              puedeVer: true,
              onDatosConfirmados: () {},
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Agregar documento'));
    await tester.pumpAndSettle();
    await tester.runAsync(() async {
      await tester.tap(find.text('Seleccionar archivo'));
      await Future<void>.delayed(const Duration(milliseconds: 100));
    });
    await tester.pumpAndSettle();
    expect(
      find.descendant(
        of: find.byType(SubirDocumentoDialog),
        matching: find.text('logo.png'),
      ),
      findsOneWidget,
    );
    await tester.runAsync(() async {
      await tester.tap(find.text('Subir y procesar'));
      await Future<void>.delayed(const Duration(milliseconds: 100));
    });
    await tester.pumpAndSettle();
    expect(
      find.text('Revisar datos extraídos'),
      findsOneWidget,
      reason: '$llamadas',
    );
    expect(
      find.descendant(
        of: find.byType(DatosExtraidosDialog),
        matching: find.text('logo.png'),
      ),
      findsOneWidget,
    );
    final post = llamadas.indexOf('POST /api/expedientes/exp-1/documentos');
    final procesar = llamadas.indexOf(
      'POST /api/expedientes/exp-1/documentos/doc-1/procesar',
    );
    final consultar = llamadas.indexOf(
      'GET /api/expedientes/exp-1/documentos/doc-1/datos-extraidos',
    );
    expect(post, greaterThanOrEqualTo(0));
    expect(procesar, greaterThan(post));
    expect(consultar, greaterThan(procesar));
    await tester.tap(find.text('Cerrar'));
    await tester.pumpAndSettle();
    falloOcr = true;
    await tester.tap(find.text('Procesar de nuevo'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Procesar'));
    await tester.pumpAndSettle();
    expect(find.textContaining('OCR no disponible'), findsOneWidget);
    expect(find.text('logo.png'), findsOneWidget);
    expect(
      llamadas
          .where((call) => call == 'POST /api/expedientes/exp-1/documentos')
          .length,
      1,
    );
    await tester.pumpWidget(const SizedBox());
    service.close();
  });
}
