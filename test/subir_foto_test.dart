import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:toruka_erp/data/usuario/usuario_api_service.dart';
import 'package:toruka_erp/features/usuarios/presentation/widgets/subir_foto.dart';

void main() {
  test('valida formato y límite exacto de 5 MB', () {
    final jpg = Uint8List(tamanoMaximoFoto)..setRange(0, 3, [0xff, 0xd8, 0xff]);
    expect(validarFoto('FOTO.JPG', jpg), 'image/jpeg');
    expect(
      validarFoto(
        'foto.png',
        Uint8List.fromList([137, 80, 78, 71, 13, 10, 26, 10]),
      ),
      'image/png',
    );
    expect(
      validarFoto(
        'foto.webp',
        Uint8List.fromList(ascii.encode('RIFF0000WEBP')),
      ),
      'image/webp',
    );
    expect(() => validarFoto('foto.jpg', Uint8List(0)), throwsFormatException);
    expect(
      () => validarFoto('foto.jpg', Uint8List(tamanoMaximoFoto + 1)),
      throwsFormatException,
    );
    expect(
      () => validarFoto('foto.png', Uint8List.fromList([0xff, 0xd8, 0xff])),
      throwsFormatException,
    );
    expect(() => validarFoto('foto.gif', jpg), throwsFormatException);
  });

  for (final id in <String?>[null, 'user-123']) {
    test('envía multipart al endpoint ${id ?? "propio"}', () async {
      final service = UsuarioApiService(
        client: MockClient((request) async {
          expect(request.method, 'POST');
          expect(
            request.url.path,
            id == null
                ? '/api/usuario/perfil/foto'
                : '/api/usuario/user-123/foto',
          );
          expect(request.headers['authorization'], 'Bearer token');
          expect(
            request.headers['content-type'],
            startsWith('multipart/form-data; boundary='),
          );
          final body = latin1.decode(request.bodyBytes);
          expect(body, contains('name="archivo"; filename="foto.jpg"'));
          expect(body, contains('content-type: image/jpeg'));
          return http.Response(
            jsonEncode({
              'blobName': 'usuarios/a/perfil/foto.jpg',
              'urlTemporal': 'https://example.test/foto',
            }),
            200,
          );
        }),
      );
      final result = await service.subirFoto(
        accessToken: 'token',
        usuarioId: id,
        nombreArchivo: 'foto.jpg',
        bytes: Uint8List.fromList([0xff, 0xd8, 0xff]),
        tipoContenido: 'image/jpeg',
      );
      expect(result.blobName, 'usuarios/a/perfil/foto.jpg');
      expect(result.urlTemporal, 'https://example.test/foto');
      service.close();
    });
  }

  test('propaga errores del backend', () async {
    final service = UsuarioApiService(
      client: MockClient(
        (_) async => http.Response('{"error":"Formato rechazado"}', 400),
      ),
    );
    await expectLater(
      service.subirFoto(
        accessToken: 'token',
        nombreArchivo: 'foto.png',
        bytes: Uint8List.fromList([1]),
        tipoContenido: 'image/png',
      ),
      throwsA(
        isA<UsuarioApiException>().having(
          (e) => e.error,
          'error',
          'Formato rechazado',
        ),
      ),
    );
    service.close();
  });
}
