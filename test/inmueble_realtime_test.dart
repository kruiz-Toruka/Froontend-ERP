import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:toruka_erp/data/expedientes/inmueble_realtime_service.dart';

void main() {
  test('recibe solo el inmueble suscrito y se une de nuevo al reconectar', () async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    final sockets = <WebSocket>[];
    final joins = <String>[];
    final connected = StreamController<void>.broadcast();
    var updates = 0;
    var bearerReceived = false;
    server.listen((request) async {
      if (request.headers.value('authorization') == 'Bearer test-token' ||
          request.uri.queryParameters['access_token'] == 'test-token') {
        bearerReceived = true;
      }
      if (request.uri.path.endsWith('/negotiate')) {
        request.response.headers.contentType = ContentType.json;
        request.response.write(
          jsonEncode({
            'negotiateVersion': 1,
            'connectionId': 'connection',
            'connectionToken': 'connection',
            'availableTransports': [
              {
                'transport': 'WebSockets',
                'transferFormats': ['Text'],
              },
            ],
          }),
        );
        await request.response.close();
        return;
      }
      final socket = await WebSocketTransformer.upgrade(request);
      sockets.add(socket);
      socket.listen((data) {
        for (final part in (data as String).split('\x1e')) {
          if (part.isEmpty) continue;
          final message = jsonDecode(part) as Map<String, dynamic>;
          if (message['protocol'] == 'json') {
            socket.add('{}\x1e');
          } else if (message['target'] == 'UnirseExpediente') {
            joins.add((message['arguments'] as List).single as String);
            socket.add(
              '${jsonEncode({'type': 3, 'invocationId': message['invocationId']})}\x1e',
            );
          }
        }
      });
    });

    final service = InmuebleRealtimeService(
      hubUrl: 'http://127.0.0.1:${server.port}/hubs/inmuebles',
      accessToken: 'test-token',
      expedienteId: 'exp-1',
      inmuebleId: 'inm-1',
      onUpdate: () => updates++,
      onConnected: () => connected.add(null),
      onError: () {},
    );
    addTearDown(() async {
      await service.dispose();
      for (final socket in sockets) {
        await socket.close();
      }
      await server.close(force: true);
      await connected.close();
    });

    await service.start().timeout(const Duration(seconds: 10));
    expect(joins, ['exp-1']);
    expect(bearerReceived, isTrue);
    void send(Map<String, String> payload) {
      sockets.last.add(
        '${jsonEncode({
          'type': 1,
          'target': 'InmuebleActualizado',
          'arguments': [payload],
        })}\x1e',
      );
    }

    send({'expedienteId': 'exp-2', 'inmuebleId': 'inm-1'});
    send({'expedienteId': 'exp-1', 'inmuebleId': 'inm-2'});
    send({'expedienteId': 'exp-1', 'inmuebleId': 'inm-1'});
    await Future<void>.delayed(const Duration(milliseconds: 100));
    expect(updates, 2);

    final reconnected = connected.stream.first;
    await sockets.first.close();
    await reconnected.timeout(const Duration(seconds: 10));
    expect(joins, ['exp-1', 'exp-1']);
    send({'expedienteId': 'exp-1', 'inmuebleId': 'inm-1'});
    await Future<void>.delayed(const Duration(milliseconds: 100));
    expect(updates, 3);
  });
}
