import 'dart:async';
import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:toruka_erp/core/widgets/user_avatar.dart';
import 'package:toruka_erp/data/usuario/usuario_api_service.dart';

void main() {
  for (final id in <String?>[null, 'user-123']) {
    test('consulta la foto ${id ?? 'propia'} con autorización', () async {
      final service = UsuarioApiService(
        client: MockClient((request) async {
          expect(request.method, 'GET');
          expect(
            request.url.path,
            id == null
                ? '/api/usuario/perfil/foto'
                : '/api/usuario/user-123/foto',
          );
          expect(request.headers['authorization'], 'Bearer token');
          return http.Response(
            jsonEncode({'urlTemporal': 'https://example.test/foto'}),
            200,
          );
        }),
      );
      expect(
        await service.obtenerUrlFoto(accessToken: 'token', usuarioId: id),
        'https://example.test/foto',
      );
      service.close();
    });
  }

  test('404 indica foto inexistente y otros errores se propagan', () async {
    final service = UsuarioApiService(
      client: MockClient(
        (request) async => request.url.path.contains('perfil')
            ? http.Response('', 404)
            : http.Response('{"error":"Prohibido"}', 403),
      ),
    );
    expect(await service.obtenerUrlFoto(accessToken: 'token'), isNull);
    await expectLater(
      service.obtenerUrlFoto(accessToken: 'token', usuarioId: 'otro'),
      throwsA(
        isA<UsuarioApiException>().having((e) => e.statusCode, 'status', 403),
      ),
    );
    service.close();
  });

  testWidgets('renueva una URL caducada y no usa una respuesta anterior', (
    tester,
  ) async {
    final expired = Uri.https('example.test', '/old', {
      'sig': 'firma',
      'se': DateTime.now()
          .toUtc()
          .subtract(const Duration(minutes: 1))
          .toIso8601String(),
    }).toString();
    final pending = Completer<String?>();
    var renewals = 0;
    Widget avatar(String source) => MaterialApp(
      home: UserAvatar(
        initials: 'JD',
        imageSource: source,
        renovarFoto: () {
          renewals++;
          return pending.future;
        },
      ),
    );
    await tester.pumpWidget(avatar(expired));
    await tester.pump(const Duration(milliseconds: 1));
    expect(renewals, 1);
    await tester.pumpWidget(avatar(''));
    pending.complete('data:image/png;base64,iVBORw0KGgo=');
    await tester.pump();
    expect(find.text('JD'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('renueva una URL SAS antes de su vencimiento', (tester) async {
    final source = Uri.https('example.test', '/photo', {
      'sig': 'firma',
      'se': DateTime.now()
          .toUtc()
          .add(const Duration(minutes: 2))
          .toIso8601String(),
    }).toString();
    var renewals = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: UserAvatar(
          initials: 'JD',
          imageSource: source,
          renovarFoto: () async {
            renewals++;
            return null;
          },
        ),
      ),
    );
    await tester.pump(const Duration(seconds: 61));
    expect(renewals, 1);
    await tester.pumpWidget(const SizedBox());
  });
}
