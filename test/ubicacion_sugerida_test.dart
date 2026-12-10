import 'dart:convert';
import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:toruka_erp/core/maps/coordenadas.dart';
import 'package:toruka_erp/features/shared/presentation/expediente_location_map.dart';

void main() {
  const apiKey = String.fromEnvironment('GOOGLE_MAPS_API_KEY');
  const plugin = MethodChannel('io.jns.webview.win');
  const methods = MethodChannel('io.jns.webview.win/1');
  const events = MethodChannel('io.jns.webview.win/1/events');

  testWidgets('la sugerencia y sus ajustes solo se guardan al confirmar', (
    tester,
  ) async {
    final messenger = tester.binding.defaultBinaryMessenger;
    tester.view.physicalSize = const Size(800, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    messenger.setMockMethodCallHandler(plugin, (call) async {
      if (call.method == 'initialize') return {'textureId': 1};
      return null;
    });
    messenger.setMockMethodCallHandler(methods, (call) async => null);
    messenger.setMockMethodCallHandler(events, (call) async => null);
    addTearDown(() {
      messenger.setMockMethodCallHandler(plugin, null);
      messenger.setMockMethodCallHandler(methods, null);
      messenger.setMockMethodCallHandler(events, null);
    });

    final selected = <UbicacionSeleccionada>[];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ExpedienteLocationMap(
            coordenadas: null,
            address: 'Dirección del documento',
            suggestAddress: true,
            onSelected: selected.add,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    Future<void> post(String type, double lat) async {
      messenger.handlePlatformMessage(
        events.name,
        const StandardMethodCodec().encodeSuccessEnvelope({
          'type': 'webMessageReceived',
          'value': jsonEncode({
            'type': type,
            'lat': lat,
            'lng': -69.9,
            'address': 'Dirección aproximada',
          }),
        }),
        (_) {},
      );
      await tester.pumpAndSettle();
    }

    await post('suggestion', 18.5);
    expect(selected, isEmpty);
    expect(find.text('Confirmar ubicación'), findsOneWidget);

    await post('selection', 18.6);
    expect(selected, isEmpty);
    await tester.tap(find.text('Confirmar ubicación'));
    await tester.pump();
    expect(selected, hasLength(1));
    expect(selected.single.latitud, 18.6);
    expect(selected.single.direccion, isNull);
    expect(selected.single.direccionGoogle, 'Dirección aproximada');
    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
  }, skip: !Platform.isWindows || apiKey.isEmpty);
}
